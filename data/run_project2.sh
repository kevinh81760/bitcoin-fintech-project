cat raw/btcusd_1-min_data_processed.csv | head -n 1 > samples/sample.csv tail -n +2 raw/btcusd_1-min_data_processed.csv | shuf -n 1000 >> samples/sample.csv cut -d ',' -f5 sample.csv | sort | uniq -c | 
sort -nr > freq_volume.txt cut -d ',' -f6 sample.csv | sort | uniq -c | sort -nr > freq_year.txt cut -d ',' -f1 sample.csv | sort | uniq -c | sort -nr | head -n 1 > top_open.txt echo "This is the top 
Open entity" >> top_open.txt tail -n +2 data/samples/sample.csv | head -n 10 | cut -d ',' -f2,8,12 | sort -u > out/skinny_table.txt
grep -iv 'error' data/samples/sample.csv | tee out/skinny_table.txt
echo "This is the result!" > out/results.txt
echo "This is the error!" 2> out/error.txt

