#!/usr/bin/env bash
# 03_trim_filter.sh - trim Illumina pairs, filter Nanopore reads, re-run QC.
# Run from the project root:  bash scripts/03_trim_filter.sh
# Thresholds are the analyst's choices, not fixed rules.
set -eu

mkdir -p results/fastp results/fastqc_trimmed results/multiqc

# Illumina: trim 3' tails below Q20 (4-base window), drop pairs with >5 Ns
# or reads shorter than 50 bp. Pairs stay in sync.
fastp -i data/illumina/sub_1.fq.gz -I data/illumina/sub_2.fq.gz \
  -o data/illumina/trim_1.fq.gz -O data/illumina/trim_2.fq.gz \
  --cut_tail --cut_tail_window_size 4 --cut_tail_mean_quality 20 \
  --n_base_limit 5 --length_required 50 \
  --html results/fastp/fastp.html --json results/fastp/fastp.json

# Nanopore: keep reads >= 1,000 bp with mean quality >= Q10
seqkit seq -m 1000 -Q 10 data/nanopore/sub.fq.gz -o data/nanopore/filt.fq.gz

# QC of the trimmed Illumina reads and a combined report
fastqc --outdir results/fastqc_trimmed data/illumina/trim_1.fq.gz data/illumina/trim_2.fq.gz
multiqc results/fastqc results/fastqc_trimmed results/fastp -o results/multiqc

seqkit stats -a data/nanopore/sub.fq.gz data/nanopore/filt.fq.gz | tee results/seqkit_stats_nanopore_filter.txt
