#!/usr/bin/env bash
# 05_stats.sh - error rates, error types, depth, and the 3.4-3.8 kb read group.
# Run from the project root:  bash scripts/05_stats.sh
# Error rates are UPPER BOUNDS: they count real strain differences too, include
# indels (NM tag), and exclude soft-clipped bases.
set -eu

OUT=results/mapping
mkdir -p "$OUT"

# 1) Error rate per platform (samtools stats)
for f in illumina nanopore; do
  echo "== $f =="
  samtools stats -F 2304 $OUT/$f.bam | grep -E "^SN" | grep -E "reads mapped:|bases mapped \(cigar\)|mismatches|error rate"
done | tee $OUT/error_rates.txt

# 2) Error types: mismatches vs insertions vs deletions (CIGAR + NM tag)
for f in illumina nanopore; do
  echo "== $f =="
  samtools view -F 2304 $OUT/$f.bam | awk '{
    nm=0; for (i=12;i<=NF;i++) if ($i ~ /^NM:i:/) nm=substr($i,6)+0;
    cig=$6;
    while (match(cig,/^[0-9]+[MIDNSHP=X]/)) {
      n=substr(cig,1,RLENGTH-1)+0; op=substr(cig,RLENGTH,1);
      if (op=="I") ins+=n; else if (op=="D") del+=n;
      else if (op=="M"||op=="="||op=="X") al+=n;
      cig=substr(cig,RLENGTH+1)
    }
    NMs+=nm
  } END { printf "aligned (M) bases %d; insertions %d; deletions %d; mismatches (NM-I-D) %d\n", al, ins, del, NMs-ins-del }'
done | tee $OUT/error_types.txt

# 3) Mean depth: whole genome vs the 578,107-580,627 region (Nanopore)
samtools depth -a $OUT/nanopore.bam | awk '{s+=$3; n++; if ($2>=578107 && $2<=580627) {r+=$3; m++}}
  END {print "genome mean depth", s/n; print "region 578107-580627 mean depth", r/m}' | tee $OUT/depth.txt

# 4) Reads of 3.4-3.8 kb: where they map on the chromosome (1 kb bins, top 15)
samtools view -F 2308 $OUT/nanopore.bam \
  | awk 'length($10)>=3400 && length($10)<=3800 {print int($4/1000) " kb", ($5>=30 ? "mapq30+" : "mapq<30")}' \
  | sort | uniq -c | sort -rn | head -n 15 | tee $OUT/window_reads_chromosome_bins.txt

# 5) Same reads vs the plasmid, grouped by read length, with mean aligned span
samtools view -F 2308 $OUT/nanopore_plasmid.bam | awk '{
  L=length($10); b=(L>=3400&&L<=3800)?"3.4-3.8kb":(L<3400?"<3.4kb":">3.8kb");
  cig=$6; span=0;
  while (match(cig,/^[0-9]+[MIDNSHP=X]/)) {
    n=substr(cig,1,RLENGTH-1)+0; op=substr(cig,RLENGTH,1);
    if (op ~ /[MDN=X]/) span+=n; cig=substr(cig,RLENGTH+1)
  }
  c[b]++; s[b]+=span
} END { for (k in c) print k, c[k], "mean aligned span " s[k]/c[k] }' | sort | tee $OUT/plasmid_reads_by_length.txt

# 6) Are the chromosome-cluster reads the same reads as the plasmid-aligned window reads?
samtools view -F 2308 $OUT/nanopore.bam | awk 'length($10)>=3400 && length($10)<=3800 && int($4/1000)==578 {print $1}' | sort > $OUT/chrom_cluster_ids.txt
samtools view -F 2308 $OUT/nanopore_plasmid.bam | awk 'length($10)>=3400 && length($10)<=3800 {print $1}' | sort > $OUT/plasmid_window_ids.txt
echo "reads in both lists: $(comm -12 $OUT/chrom_cluster_ids.txt $OUT/plasmid_window_ids.txt | wc -l)" | tee $OUT/overlap.txt
