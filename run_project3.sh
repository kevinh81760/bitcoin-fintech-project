#!/bin/sh
# Get column headers for edges
head -1 data/btcusd_1-min_data_processed.csv | awk -F, '{print $12 "\t" $5}' > edges.tsv
# Extract left and right entities (Candlestick_Type, Volume) and sort by left entity
tail -n +2 data/btcusd_1-min_data_processed.csv | awk -F, '{print $12 "\t" $5}' | sort -k 1,1 >> edges.tsv
# Get left entity counts sorted and formatted to tsv
tail -n +2 edges.tsv | cut -f 1 | uniq -c | sort -nr | sed -E 's/^\s*([0-9]+)\s+/\1\t/' > entity_counts.tsv

# Filter left entities with count < THRESHOLD
THRESHOLD=25000
awk -F '\t' -v t=$THRESHOLD '$1 >= t {print $2}' entity_counts.tsv | sort > entity_filtered.tsv
sort -k1,1 edges.tsv > edges_sorted.tsv
join -t $'\t' -1 1 -2 1 entity_filtered.tsv edges_sorted.tsv > edge_threshold.tsv
rm entity_filtered.tsv edges_sorted.tsv

# Compute Cluster Size for left entities
sort edge_threshold.tsv | uniq | cut -f1 | uniq -c | sed -E 's/^\s*([0-9]+)\s+/\1\t/' > cluster_sizes.tsv

