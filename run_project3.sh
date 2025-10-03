#k!/bin/sh
# Get column headers for edges
head -1 data/btcusd_1-min_data_processed.csv | awk -F, '{print $12 "\t" $5}' > out/edges.tsv
# Extract left and right entities (Candlestick_Type, Volume) and sort by left entity
tail -n +2 data/btcusd_1-min_data_processed.csv | awk -F, '{print $12 "\t" $5}' | sort -k 1,1 >> out/edges.tsv
# Get left entity counts sorted and formatted to tsv
tail -n +2 out/edges.tsv | cut -f 1 | uniq -c | sort -nr | sed -E 's/^\s*([0-9]+)\s+/\1\t/' > out/entity_counts.tsv

# Filter left entities with count < THRESHOLD
THRESHOLD=25000
awk -F '\t' -v t=$THRESHOLD '$1 >= t {print $2}' out/entity_counts.tsv | sort > out/entity_filtered.tsv
sort -k1,1 out/edges.tsv > out/edges_sorted.tsv
join -t $'\t' -1 1 -2 1 out/entity_filtered.tsv out/edges_sorted.tsv > out/edges_threshold.tsv
rm out/entity_filtered.tsv out/edges_sorted.tsv

# Compute Cluster Size for left entities
sort out/edges_threshold.tsv | uniq | cut -f1 | uniq -c | sed -E 's/^\s*([0-9]+)\s+/\1\t/' > out/cluster_sizes.tsv

# Top 30 Clusters
#v2 sed -E 's/[[:space:]]+/\n/g' out/edge_threshold.tsv | sort | uniq -c | sort -nr | head -n 30 > out/top30_clusters.txt
cut -f2 out/edges_threshold.tsv | sort | uniq -c | sort -nr | head -n 30 > out/top30_clusters.txt
