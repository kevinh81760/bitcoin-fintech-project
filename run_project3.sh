#k!/bin/sh
# Get column headers for edges
head -1 data/btcusd_1-min_data_processed.csv | awk -F, '{print $12 "\t" $5}' > out/proj3/edges.tsv
# Extract left and right entities (Candlestick_Type, Volume) and sort by left entity
tail -n +2 data/btcusd_1-min_data_processed.csv | awk -F, '{print $12 "\t" $5}' | sort -k 1,1 >> out/proj3/edges.tsv
# Get left entity counts sorted and formatted to tsv
tail -n +2 out/proj3/edges.tsv | cut -f 1 | uniq -c | sort -nr | sed -E 's/^[[:space:]]*([0-9]+)[[:space:]]+/\1\t/' > out/proj3/entity_counts.tsv

# Filter left entities with count < THRESHOLD
THRESHOLD=5000
awk -F '\t' -v t=$THRESHOLD '$1 >= t {print $2}' out/proj3/entity_counts.tsv | sort > out/proj3/entity_filtered.tsv
sort -k1,1 out/proj3/edges.tsv > out/proj3/edges_sorted.tsv
join -t $'\t' -1 1 -2 1 out/proj3/entity_filtered.tsv out/proj3/edges_sorted.tsv > out/proj3/edges_threshold.tsv
rm out/proj3/entity_filtered.tsv out/proj3/edges_sorted.tsv

# Compute Cluster Size for left entities
cut -f1 out/proj3/edges_threshold.tsv | sort | uniq -c | sed -E 's/^[[:space:]]*([0-9]+)[[:space:]]+/\1\t/' > out/proj3/cluster_sizes.tsv

# Compute Top-30 nodes in cluster based off count
cat out/proj3/edges_threshold.tsv | sort -k1,2n | uniq -c | sed -E 's/^[[:space:]]*([0-9]+)[[:space:]]+([^\t]+)[[:space:]]+([^\t]+)/\2\t\3\t\1/g' | sort -k1,3nr | awk -F'\t' 'count[$1]++ < 30' > out/proj3/top30_clusters.tsv

# Sorted by the group key
sort -t $'\t' -k1,1 out/proj3/edges_threshold.tsv > out/proj3/left_outcome.tsv

# Computing the count, mean, and median
datamash -t $'\t' -g 1 count 2 mean 2 median 2 \
  < out/proj3/left_outcome.tsv \
> out/proj3/cluster_outcomes.tsv
