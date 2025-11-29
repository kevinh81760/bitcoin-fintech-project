# -*- coding: utf-8 -*-
"""btcusd-pipeline (fix look-ahead + cache/reuse lags)"""

# --- IMPORTS ---
# NOTE: Remove Colab shell lines (e.g., !sudo ...) when running on Dataproc Serverless.
import sys
from pyspark.sql import SparkSession, Window
from pyspark.sql import functions as F
from pyspark.sql.types import TimestampType  # needed for Timestamp cast

# --- Spark Initialization ---
spark = (
    SparkSession.builder
    .appName("btc_daily_pipeline_lags_cached")
    .getOrCreate()
)

# --- Config ---
DATA_PATH = "gs://proj-6-final/data/btc_data.csv"
OUT_PATH  = "gs://proj-6-final/output/"

# --- Read ---
df = (spark.read
      .option("header", True)
      .option("inferSchema", True)
      .csv(DATA_PATH))

# Parse Unix seconds -> timestamp (UTC) -> date
# If your Timestamp is millis, change the cast to divide by 1000.0 first.
df = df.withColumn(
    "Timestamp",
    F.from_unixtime(F.col("Timestamp").cast("double")).cast(TimestampType())
)
df = df.withColumn("Date", F.to_date(F.col("Timestamp")))

# --- Daily Aggregation ---
typical_price = (F.col("High") + F.col("Low") + F.col("Close")) / F.lit(3.0)
daily = (
    df.groupBy("Date")
      .agg(
          F.avg("Open").alias("Open"),
          F.avg("High").alias("High"),
          F.avg("Low").alias("Low"),
          F.avg("Close").alias("Close"),
          F.sum("Volume").alias("Volume"),
          (F.sum(typical_price * F.col("Volume")) / F.sum("Volume")).alias("VWAP")
      )
      .orderBy("Date")
)

# -------------------------------
# Window specs (global series)
# -------------------------------
w14   = Window.orderBy('Date').rowsBetween(-13, 0)
w_lag = Window.orderBy('Date')

# ---------------------------------------
# OPTIMIZATION: compute & cache lags once
# ---------------------------------------
daily_lagged = (
    daily
    .withColumn("lagClose", F.lag("Close", 1).over(w_lag))  # previous day (no look-ahead)
    .withColumn("lagHigh",  F.lag("High",  1).over(w_lag))
    .withColumn("lagLow",   F.lag("Low",   1).over(w_lag))
    .cache()
)
_ = daily_lagged.count()  # materialize cache

# --- Technical Indicators (14 Period) ---

# True Range (TR): max(High-Low, |High - lagClose|, |Low - lagClose|)
tr = F.greatest(
    F.col("High") - F.col("Low"),
    F.abs(F.col("High") - F.col("lagClose")),
    F.abs(F.col("Low")  - F.col("lagClose"))
)
daily_lagged = daily_lagged.withColumn("TR", tr)

# ATR(14)
daily_lagged = daily_lagged.withColumn("ATR", F.avg("TR").over(w14))

# +DM / -DM using precomputed lags
upMove   = F.col("High") - F.col("lagHigh")
downMove = F.col("lagLow") - F.col("Low")
plusDM   = F.when((upMove > downMove) & (upMove > 0), upMove).otherwise(F.lit(0.0))
minusDM  = F.when((downMove > upMove) & (downMove > 0), downMove).otherwise(F.lit(0.0))

plusDI_val  = F.avg(plusDM).over(w14)
minusDI_val = F.avg(minusDM).over(w14)

plusDI  = F.when(F.col("ATR") != 0, (plusDI_val / F.col("ATR")) * 100.0).otherwise(F.lit(0.0))
minusDI = F.when(F.col("ATR") != 0, (minusDI_val / F.col("ATR")) * 100.0).otherwise(F.lit(0.0))

sum_DI = plusDI + minusDI
dx = F.when(sum_DI != 0, (F.abs(plusDI - minusDI) * 100.0) / sum_DI).otherwise(F.lit(0.0))
daily_lagged = daily_lagged.withColumn("ADX", F.avg(dx).over(w14))

# RSI(14) using avg gains/losses over 14 and cached lagClose
chg    = F.col("Close") - F.col("lagClose")
gain   = F.when(chg > 0, chg).otherwise(F.lit(0.0))
loss   = F.when(chg < 0, -chg).otherwise(F.lit(0.0))
avgGain = F.avg(gain).over(w14)
avgLoss = F.avg(loss).over(w14)

rsi = (
    F.when(avgLoss == 0,
           F.when(avgGain == 0, F.lit(50.0))
            .otherwise(F.lit(100.0)))
     .otherwise(
        F.when(avgGain == 0, F.lit(0.0))
         .otherwise(100.0 - (100.0 / (1.0 + (avgGain / avgLoss))))
     )
)
daily_lagged = daily_lagged.withColumn("RSI", rsi)

# --- Log Return On Close --- (previous day)
daily_lagged = daily_lagged.withColumn("LogReturn", F.log(F.col("Close") / F.col("lagClose")))

# --- Select + Clean ---
feat = daily_lagged.select("Date", "Open", "High", "Low", "Close", "VWAP", "ATR", "ADX", "RSI", "LogReturn")
feat = feat.dropna()

# --- Partition into 30-day Buckets ---
min_date = feat.agg(F.min("Date").alias("min_date")).collect()[0]["min_date"]
final = feat.withColumn(
    "partition_30_id",
    F.floor(F.datediff(F.col("Date"), F.lit(min_date)) / F.lit(30)).cast("int")
)

# --- Write to Output ---
(final
 .repartition("partition_30_id")
 .write
 .mode("overwrite")
 .partitionBy("partition_30_id")
 .parquet(OUT_PATH)
)

spark.stop()
