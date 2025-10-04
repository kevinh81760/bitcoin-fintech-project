#!/bin/sh
# Get column headers for edges
head -1 data/btcusd_1-min_data_processed.csv | awk -F, '{print $12 "\t" $5}' > edges.tsv
# Extract left and right entities (Candlestick_Type, Volume) and sort by left entity
tail -n +2 data/btcusd_1-min_data_processed.csv | awk -F, '{print $12 "\t" $5}' | sort -k 1,1 >> edges.tsv
# Get left entity counts sorted and formatted to tsv
tail -n +2 edges.tsv | cut -f 1 | uniq -c | sort -nr | sed -E 's/^[[:space:]]*([0-9]+)[[:space:]]+/\1\t/' > entity_counts.tsv

# Filter left entities with count < THRESHOLD
THRESHOLD=5000
awk -F '\t' -v t=$THRESHOLD '$1 >= t {print $2}' entity_counts.tsv | sort > entity_filtered.tsv
sort -k1,1 edges.tsv > edges_sorted.tsv
join -t $'\t' -1 1 -2 1 entity_filtered.tsv edges_sorted.tsv > edge_threshold.tsv
rm entity_filtered.tsv edges_sorted.tsv

# Compute Cluster Size for left entities
cut -f1 edge_threshold.tsv | sort | uniq -c | sed -E 's/^[[:space:]]*([0-9]+)[[:space:]]+/\1\t/' > cluster_sizes.tsv

# Compute Top-30 nodes in cluster based off count
cat edge_threshold.tsv | sort -k1,2n | uniq -c | sed -E 's/^[[:space:]]*([0-9]+)[[:space:]]+([[:alnum:]]+[[:space:]]?[[:alnum:]]*)[[:space:]]+([[:alnum:]]+)/\1\t\2\t\3/g' | sort -k2,2 -k1,1nr | awk -F'\t' 'count[$2]++ < 30' > top30_clusters.tsv

