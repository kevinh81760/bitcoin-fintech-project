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
' btcusd_1-min_data_processed.csv > out/btc_filtered_small.tsv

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
' btcusd_1-min_data_processed.csv > out/btc_ratios_small.tsv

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
' btcusd_1-min_data_processed.csv > out/btc_summary.tsv


