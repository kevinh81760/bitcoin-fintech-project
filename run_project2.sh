head -n 1 data/btcusd_1-min_data_processed.csv > data/samples/1k_sample.csv 
tail -n +2 data/btcusd_1-min_data_processed.csv | shuf -n 1000 >> data/samples/1k_sample.csv 
cut -d ',' -f5 data/samples/1k_sample.csv | sort | uniq -c | sort -nr > out/freq_volume.txt 
cut -d ',' -f6 data/samples/1k_sample.csv | sort | uniq -c | sort -nr > out/freq_year.txt 
cut -d ',' -f1 data/samples/1k_sample.csv | sort | uniq -c | sort -nr | head -n 1 > out/top_open.txt 
echo "This is the top Open entity" >> out/top_open.txt 
tail -n +2 data/samples/1k_sample.csv | head -n 10 | cut -d ',' -f2,8,12 | sort -u > out/skinny_table.txt
grep -iv 'Bullish' data/samples/1k_sample.csv | tee out/find_bullish.txt
echo "This is the result!" > out/results.txt
echo "This is the error!" 2> out/error.txt


