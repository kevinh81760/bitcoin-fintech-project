mkdir -p out/proj4/

# Step 1 - Removed leading/trailing whitespace and replaced 'None' with 'N/A'

head -n 1001 data/btcusd_1-min_data_processed.csv > out/proj4/1k_data_sample_before.csv

sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/None/N\/A/g' out/proj4/1k_data_sample_before.csv > out/proj4/1k_data_sample_after.csv 

# Step 2 - Frequency + Top-N + Skinny Table
awk -F',' 'BEGIN { print "Count,Volume_Category" } NR > 1 { cnt[$11]++ } END { for (i in cnt) printf "%d,%s\n", cnt[i], i }' data/btcusd_1-min_data_processed.csv > out/proj4/volume_category_frequency.csv

awk -F',' 'BEGIN { print "Count,Candlestick_Type" } NR > 1 { cnt[$12]++ } END { for (i in cnt) printf "%d,%s\n", cnt[i], i }' data/btcusd_1-min_data_processed.csv > out/proj4/candlestick_type_frequency.csv

sort -nr -k1,1 data/btcusd_1-min_data_processed.csv | awk -F',' 'BEGIN { print "Open,Candlestick_Type" } NR > 1 && NR <= 100 && $12 == "Bullish" { printf "%.2f,%s\n", $1, $12 }' > out/proj4/topN_bullish_open.csv

awk -F',' 'BEGIN { print "Open\tMonth\tDay" } NR > 1000000 && NR <= 1000030 { printf "%.2f\t%d\t%d\n", $1, $7, $8 }' data/btcusd_1-min_data_processed.csv > out/proj4/skinny_table.tsv 
