mkdir -p out/proj4/

# Step 1 - Removed leading/trailing whitespace and replaced 'None' with 'N/A'

head -n 1001 data/btcusd_1-min_data_processed.csv > out/proj4/1k_data_sample_before.csv

sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/None/N\/A/g' out/proj4/1k_data_sample_before.csv > out/proj4/1k_data_sample_after.csv 

# Step 2 - Frequency + Top-N + Skinny Table
awk -F',' 'BEGIN { print "Count,Volume_Category" } NR > 1 { cnt[$11]++ } END { for (i in cnt) printf "%d,%s\n", cnt[i], i }' data/btcusd_1-min_data_processed.csv > out/proj4/volume_category_frequency.csv

awk -F',' 'BEGIN { print "Count,Candlestick_Type" } NR > 1 { cnt[$12]++ } END { for (i in cnt) printf "%d,%s\n", cnt[i], i }' data/btcusd_1-min_data_processed.csv > out/proj4/candlestick_type_frequency.csv

sort -nr -k1,1 data/btcusd_1-min_data_processed.csv | awk -F',' 'BEGIN { print "Open,Candlestick_Type" } NR > 1 && NR <= 100 && $12 == "Bullish" { printf "%.2f,%s\n", $1, $12 }' > out/proj4/topN_bullish_open.csv

awk -F',' 'BEGIN { print "Open\tMonth\tDay" } NR > 1000000 && NR <= 1000030 { printf "%.2f\t%d\t%d\n", $1, $7, $8 }' data/btcusd_1-min_data_processed.csv > out/proj4/skinny_table.tsv 

# Step 3 - Quality filters - enforce business rules first
#awk -F, '
#BEGIN{ OFS="\t" }
#NR==1 {
#  print "Open","High","Low","Close","Volume","Year","Month","Day","Time","TimeOfDay","Volume_Category","Candlestick_Type"; next
#}
#($1>0 && $2>0 && $3>0 && $4>0 && $2>=$3 && $5>=0 &&
# $6>=2009 && $6<=2035 && $7>=1 && $7<=12 && $8>=1 && $8<=31 &&
# $9!="" && $10!=""
#){
#  print $1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12
#}
#' btcusd_1-min_data_processed.csv > out/btc_filtered.tsv
# Making the out file smaller by adjusting the amount rows.
awk -F, '
BEGIN{ OFS="\t" }
NR==1 {
  print "Open","High","Low","Close","Volume","Year","Month","Day","Time","TimeOfDay","Volume_Category","Candlestick_Type"
  next
}
($1>0 && $2>0 && $3>0 && $4>0 && $2>=$3 && $5>=0 &&
 $6>=2009 && $6<=2035 && $7>=1 && $7<=12 && $8>=1 && $8<=31 &&
 $9!="" && $10!="" && NR<=400000) {
  print $1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12
}
' data/btcusd_1-min_data_processed.csv > out/btc_filtered_small.tsv

# Step 4 - Ratios, buckets, and per-entity summaries 
# Ratios + Buckets
#awk -F, '
#BEGIN{
#  OFS="\t";
#  print "Year","Month","Day","Time","Open","Close","Ret","RetPct","Bucket"
#}
#NR>1 && $1>0 && $4>0 {
#  ret  = $4 - $1
#  rpct = ($1==0 ? 0 : ret/$1)
#  bucket = ($1==0 ? "ZERO" :
#            (rpct>=0.02 ? "HI" :
#             (rpct>=0.005 ? "MID" :
#              (rpct>0 ? "LO" : "ZERO"))))
#  print $6,$7,$8,$9,$1,$4,ret,rpct,bucket
#}
#' btcusd_1-min_data_processed.csv > out/btc_ratios.tsv
# Making the out file smaller by adjusting the amount of rows.
awk -F, '
BEGIN {
  OFS = "\t";
  print "Year","Month","Day","Time","Open","Close","Ret","RetPct","Bucket"
}
NR>1 && NR<=200000 && $1>0 && $4>0 {
  ret  = $4 - $1
  rpct = ($1==0 ? 0 : ret/$1)
  bucket = ($1==0 ? "ZERO" :
            (rpct>=0.02 ? "HI" :
             (rpct>=0.005 ? "MID" :
              (rpct>0 ? "LO" : "ZERO"))))
  print $6,$7,$8,$9,$1,$4,ret,rpct,bucket
}
' data/btcusd_1-min_data_processed.csv > out/btc_ratios_small.tsv

# Bucketization counts
awk -F"\t" '
NR==1{next}
{ cnt[$9]++ }
END{
  printf "Bucket\tCount\n"
  for (b in cnt) printf "%s\t%d\n", b, cnt[b]
}
' out/btc_ratios.tsv > out/btc_bucket_counts.tsv

# Per-entrity summary
awk -F, '
BEGIN{ OFS="\t" }
NR>1 && $1>0 && $4>0 {
  key = $12
  ret = ($1==0 ? 0 : ($4-$1)/$1)

  c[key]++
  sret[key] += ret
  if (!(key in minc) || $4 < minc[key]) minc[key] = $4
  if (!(key in maxc) || $4 > maxc[key]) maxc[key] = $4
  svol[key] += $5
}
END{
  printf "Candlestick_Type\tcount\tavg_ret\tmin_close\tmax_close\tavg_volume\n"
  for (k in c)
    printf "%s\t%d\t%.6f\t%.2f\t%.2f\t%.2f\n", k, c[k], sret[k]/c[k], minc[k], maxc[k], svol[k]/c[k]
}
' data/btcusd_1-min_data_processed.csv > out/btc_summary.tsv

# STEP 5: Temporal Structure
# Capture the average and total volume per month
# Return a tsv of months sorted, with their respective data
{ echo -e "month\ttotal_vol\tavg_vol"; awk -F, '
BEGIN{ OFS="\t" }
NR>1 {
  month=$7
  vol=$5
  cnt[month]++
  total_vol[month]+=vol
}
END {
  for (month in cnt) print month, cnt[month], total_vol[month]/cnt[month]}' data/btcusd_1-min_data_processed.csv | sort -k1,1n; } > out/temporal_vol_structure.tsv

# STEP 6: Signal Discovery
# Calculate Typical Price (H+L+C/3), compute distribution profile & zscores for each quantile range.
# Typical price split to 8 quantile ranges
awk -F, '
NR>1 {
  h=$2
  l=$3
  c=$4
  hlc = h + l + c
  tp = hlc / 3
  print tp
}' data/btcusd_1-min_data_processed.csv > typical_price.tsv

awk -F',' '
function find_bin(x, bp,    i) {
  for (i = 1; i <= 7; i++) if (x <= bp[i]) return i
  return 8
}
BEGIN {
  OFS = "\t"
  n = 0
}
NR > 1 {
  tp = $1 + 0
  data[++n] = tp
  sum  += tp
  sumsq += tp * tp
}
END {
  asort(data, sorted_data)
  mean = sum / n
  if (n > 1) {
  var = (sumsq - n * mean * mean) / (n - 1)
  if (var < 0) var = 0
  std = sqrt(var)
  } else {
  std = 0
  }
  for (i = 1; i <= 7; i++) {
    idx = int((i * n + 7) / 8)
    if (idx < 1) idx = 1
    if (idx > n) idx = n
    breakpoint[i] = sorted_data[idx]
  }
  for (i = 1; i <= 8; i++) {
    cnt[i] = 0
    s[i] = ss[i] = zsum[i] = 0
    bmin[i] = ""; bmax[i] = ""
  }
  for (i = 1; i <= n; i++) {
    x = sorted_data[i]
    bin = find_bin(x, breakpoint)
    cnt[bin]++
    s[bin]  += x
    ss[bin] += x * x
    if (bmin[bin] == "" || x < bmin[bin]) bmin[bin] = x
    if (bmax[bin] == "" || x > bmax[bin]) bmax[bin] = x
    zsum[bin] += (std > 0 ? (x - mean) / std : 0)
  }
  print "bin", "count", "mean", "std", "min", "max", "avg_zscore"
  for (i = 1; i <= 8; i++) {
    if (cnt[i] > 1) {
      m = s[i] / cnt[i]
      v = (ss[i] - cnt[i] * m * m) / (cnt[i] - 1) 
    }
    if (v < 0) {
      v = 0
      vstd = sqrt(v)
    }
    else if (cnt[i] == 1) {
      m = s[i]
      vstd = 0
    }
    else {
      m = ""
      vstd = ""
    }
    az = (cnt[i] ? zsum[i] / cnt[i] : "")
    print i, cnt[i], m, vstd, bmin[i], bmax[i], az 
  }
}' typical_price.tsv > out/proj4/tp_signal.tsv

rm typical_price.tsv
