#!/usr/bin/env bash
# 02_qc.sh - quality control of the untrimmed reads.
# Run from the project root:  bash scripts/02_qc.sh
set -eu

mkdir -p results/fastqc results/nanoplot

# Illumina (in FastQC 0.13.0 the output option is --outdir; -o is not accepted)
fastqc --outdir results/fastqc data/illumina/sub_1.fq.gz data/illumina/sub_2.fq.gz

# Nanopore (log-scaled read lengths)
NanoPlot --fastq data/nanopore/sub.fq.gz -o results/nanoplot --loglength

# Summary tables
seqkit stats -a data/illumina/sub_*.fq.gz data/nanopore/sub.fq.gz | tee results/seqkit_stats_raw.txt
