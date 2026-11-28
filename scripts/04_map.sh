#!/usr/bin/env bash
# 04_map.sh - map reads to the references with minimap2.
# Run from the project root:  bash scripts/04_map.sh
set -eu

mkdir -p results/mapping

# Illumina pairs -> MG1655 chromosome
minimap2 -ax sr data/reference/MG1655.fasta data/illumina/trim_1.fq.gz data/illumina/trim_2.fq.gz \
  | samtools sort -o results/mapping/illumina.bam

# Nanopore -> MG1655 chromosome
minimap2 -ax map-ont data/reference/MG1655.fasta data/nanopore/filt.fq.gz \
  | samtools sort -o results/mapping/nanopore.bam

# Nanopore -> plasmid CP077071.1 (pECQ4552_IHU08)
minimap2 -ax map-ont data/reference/pECQ4552_IHU08.fasta data/nanopore/filt.fq.gz \
  | samtools sort -o results/mapping/nanopore_plasmid.bam

for b in illumina nanopore nanopore_plasmid; do
  samtools index results/mapping/$b.bam
  samtools flagstat results/mapping/$b.bam | tee results/mapping/$b.flagstat.txt
done
