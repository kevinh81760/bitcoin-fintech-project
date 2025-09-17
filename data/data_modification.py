import polars as pl
import numpy as np

data_file = "btcusd_1-min_data.csv"
parquet_file = "btcusd_1-min_data.parquet"

# Read CSV (adjust infer_schema_length as needed)
df = pl.read_csv(data_file, infer_schema_length=1000)

# Ensure Volume is numeric (in case CSV parsed it as string)
df = df.with_columns(pl.col("Volume").cast(pl.Float64))

# Parse timestamp & extract years
df = df.with_columns(
    (pl.col('Timestamp') * 1000).cast(pl.Int64).cast(pl.Datetime("ms")).alias("ts")
).with_columns(pl.col('ts').dt.year().alias('year'))

# Computing Volume Category column
volume_categories = ['Very Low', 'Low', 'Regular', 'High', 'Very High']

print(f"Dataset size: {df.shape[0]:,} rows")

# SPEED OPTIMIZATION OPTIONS (choose one):

# OPTION 1: Sample-based approach (fastest, approximate)
# Downsample to hourly data for quantile calculation, then interpolate
print("Using sample-based approach for speed...")
df_hourly = df.sort("ts").group_by_dynamic("ts", every="1h").agg([
    pl.col("Volume").mean().alias("Volume_hourly"),
    pl.col("Volume").alias("Volume_orig").first()  # Keep original for final categorization
])

# Calculate rolling quantiles on hourly data
MIN_PERIODS_HOURLY = 24 * 30  # 30 days worth of hours
df_hourly = df_hourly.with_columns([
    pl.col("Volume_hourly").rolling_quantile_by(by='ts', window_size='4y', quantile=0.2, min_samples=MIN_PERIODS_HOURLY).alias('q20'),
    pl.col("Volume_hourly").rolling_quantile_by(by='ts', window_size='4y', quantile=0.4, min_samples=MIN_PERIODS_HOURLY).alias('q40'),
    pl.col("Volume_hourly").rolling_quantile_by(by='ts', window_size='4y', quantile=0.6, min_samples=MIN_PERIODS_HOURLY).alias('q60'),
    pl.col("Volume_hourly").rolling_quantile_by(by='ts', window_size='4y', quantile=0.8, min_samples=MIN_PERIODS_HOURLY).alias('q80'),
])

# Join back to original data with forward fill
df = df.sort("ts").join_asof(
    df_hourly.select(["ts", "q20", "q40", "q60", "q80"]),
    on="ts",
    strategy="forward"
)

# OPTION 2: Chunked processing (slower but more accurate)
# Uncomment this section and comment out Option 1 if you prefer accuracy over speed
"""
print("Using chunked processing approach...")
chunk_size = 100000  # Process in chunks of 100k rows
df_chunks = []

for i in range(0, df.shape[0], chunk_size):
    print(f"Processing chunk {i//chunk_size + 1}/{(df.shape[0]//chunk_size) + 1}")
    chunk = df.slice(i, chunk_size)
    
    MIN_PERIODS = 60 * 24 * 30  # 30 days worth of minutes
    chunk = chunk.with_columns([
        pl.col("Volume").rolling_quantile_by(by='ts', window_size='4y', quantile=0.2, min_samples=MIN_PERIODS).alias('q20'),
        pl.col("Volume").rolling_quantile_by(by='ts', window_size='4y', quantile=0.4, min_samples=MIN_PERIODS).alias('q40'),
        pl.col("Volume").rolling_quantile_by(by='ts', window_size='4y', quantile=0.6, min_samples=MIN_PERIODS).alias('q60'),
        pl.col("Volume").rolling_quantile_by(by='ts', window_size='4y', quantile=0.8, min_samples=MIN_PERIODS).alias('q80'),
    ])
    
    df_chunks.append(chunk)

df = pl.concat(df_chunks)
"""

# OPTION 3: Reduce window size for speed
# Uncomment and adjust if 4 years is too computationally expensive
"""
print("Using smaller window size for speed...")
MIN_PERIODS = 60 * 24 * 7  # 1 week worth of minutes
df = df.with_columns([
    pl.col("Volume").rolling_quantile_by(by='ts', window_size='1y', quantile=0.2, min_samples=MIN_PERIODS).alias('q20'),
    pl.col("Volume").rolling_quantile_by(by='ts', window_size='1y', quantile=0.4, min_samples=MIN_PERIODS).alias('q40'),
    pl.col("Volume").rolling_quantile_by(by='ts', window_size='1y', quantile=0.6, min_samples=MIN_PERIODS).alias('q60'),
    pl.col("Volume").rolling_quantile_by(by='ts', window_size='1y', quantile=0.8, min_samples=MIN_PERIODS).alias('q80'),
])
"""

# Assign categories to rolling values
print("Assigning volume categories...")
df = df.with_columns(
    pl.when(pl.any_horizontal(pl.col(["q20","q40","q60","q80"]).is_null()))
      .then(pl.lit(None))  # not enough history yet -> leave null
      .when(pl.col("Volume") <= pl.col("q20")).then(pl.lit(volume_categories[0]))
      .when(pl.col("Volume") <= pl.col("q40")).then(pl.lit(volume_categories[1]))
      .when(pl.col("Volume") <= pl.col("q60")).then(pl.lit(volume_categories[2]))
      .when(pl.col("Volume") <= pl.col("q80")).then(pl.lit(volume_categories[3]))
      .otherwise(pl.lit(volume_categories[4]))
      .alias("Volume_Category_4y")
)

df = df.with_columns(pl.col("Volume_Category_4y").cast(pl.Categorical))

# Optional: Drop intermediate quantile columns to clean up the dataframe
df = df.drop(["q20", "q40", "q60", "q80"])

print("Writing to parquet...")
df.write_parquet(parquet_file)
print("Complete!")



