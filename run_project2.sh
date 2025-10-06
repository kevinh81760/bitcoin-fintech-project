head -n 1 data/btcusd_1-min_data_processed.csv > data/samples/1k_sample.csv 
tail -n +2 data/btcusd_1-min_data_processed.csv | shuf -n 1000 >> data/samples/1k_sample.csv 
cut -d ',' -f5 data/samples/1k_sample.csv | sort | uniq -c | sort -nr > out/proj2/freq_volume.txt 
cut -d ',' -f6 data/samples/1k_sample.csv | sort | uniq -c | sort -nr > out/proj2/freq_year.txt 
cut -d ',' -f1 data/samples/1k_sample.csv | sort | uniq -c | sort -nr | head -n 1 > out/proj2/top_open.txt 
echo "This is the top Open entity" >> out/proj2/top_open.txt 
tail -n +2 data/samples/1k_sample.csv | head -n 10 | cut -d ',' -f2,8,12 | sort -u > out/proj2/skinny_table.txt
grep -iv 'Bullish' data/samples/1k_sample.csv | tee out/proj2/find_bullish.txt
echo "This is the result!" > out/proj2/results.txt
echo "This is the error!" 2> out/proj2/error.txt


