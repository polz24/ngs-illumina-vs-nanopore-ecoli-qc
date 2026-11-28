# Illumina vs Nanopore on _E. coli_: a first-mile NGS pipeline

QC, trimming/filtering and reference alignment of two public E. coli datasets (Illumina and Nanopore), plus a look at what the alignments reveal (error profiles and an unexpected plasmid-like read group).

**Project scope:** This is a learning project. It covers the first mile of an NGS
workflow (QC, trimming, mapping and basic error profiling) on small public
subsets, and is not a production pipeline.

Companion blog post: [From Raw Reads to Clean Alignments] (https://medium.com/@bhavsar-poli/from-raw-reads-to-clean-alignments-navigating-the-first-mile-of-an-ngs-pipeline-622c254cecfc)

## Key findings

|                          | Illumina (GA IIx, 2x100 bp)     | Nanopore (GridION)           |
| ------------------------ | ------------------------------- | ---------------------------- |
| Reads analysed           | 250,000 pairs                   | 3,000 reads                  |
| Read length              | 100 / 102 bp                    | mean 17.4 kb, median 11.6 kb |
| Reads kept after cleanup | 97.6%                           | 94.0% (2,821 of 3,000)       |
| Mapped to MG1655         | 99.91% (99.53% properly paired) | 99.96%                       |
| Alignment error rate\*   | 0.479%                          | 4.436%                       |
| Error type               | 99.85% substitutions            | 62.85% indels                |

\*Upper bounds: they include real strain differences and exclude soft-clipped bases.

- fastp raised Q30 bases from 90.85% to 93.57% at a cost of about 2.4% of reads.
- 116 Nanopore reads of 3.4–3.8 kb align ~99% to plasmid CP077071.1
  (pECQ4552_IHU08) and ~70% to a chromosomal region at ~578–580.6 kb, where
  depth is ~158x versus a 10.6x genome mean. This is exploratory: identity to
  the reference plasmid is 93–97%, and the element has not been characterised further.

## Data

| Platform  | Accession   | Notes                                                |
| --------- | ----------- | ---------------------------------------------------- |
| Illumina  | ERR022075   | Genome Analyzer IIx, paired-end, first 250,000 pairs |
| Nanopore  | SRR28350920 | GridION, first 3,000 reads                           |
| Reference | NC_000913.3 | _E. coli_ K-12 MG1655 (4,641,652 bp)                 |
| Plasmid   | CP077071.1  | pECQ4552_IHU08 (3,607 bp)                            |

**Caveat:** the full downloads were slow, so I used the _first_ reads of each file.
These are convenient subsets, not random samples, and may not represent the full runs.
Raw data is not stored in this repo; `scripts/01_download.sh` fetches it and
checks that each subset has the expected number of reads.

## Pipeline

| Step                                                   | Script              | Tools                          |
| ------------------------------------------------------ | ------------------- | ------------------------------ |
| Download and validate subsets                          | `01_download.sh`    | curl, seqkit                   |
| QC of raw reads                                        | `02_qc.sh`          | FastQC, NanoPlot, seqkit       |
| Trim / filter, re-run QC, combined report              | `03_trim_filter.sh` | fastp, seqkit, FastQC, MultiQC |
| Map to references                                      | `04_map.sh`         | minimap2, samtools             |
| Error rates, error types, depth, plasmid-read analysis | `05_stats.sh`       | samtools                       |

Key parameters: fastp `--cut_tail` (4-base window, Q20), `--n_base_limit 5`,
`--length_required 50`; Nanopore `seqkit seq -m 1000 -Q 10`; minimap2 presets
`-ax sr` (Illumina) and `-ax map-ont` (Nanopore).

## Reproduce

```bash
conda env create -f environment.yml
conda activate ngs
bash scripts/01_download.sh
bash scripts/02_qc.sh
bash scripts/03_trim_filter.sh
bash scripts/04_map.sh
bash scripts/05_stats.sh
```

Run from the project root. Tool versions are pinned in `environment.yml`.
Outputs are written to `results/`; BAM files and raw reads are not tracked in git.

## Limitations

- Subsets, not random samples (see above).
- Error rates are upper bounds and include genuine strain differences.
- No duplicate marking was performed, so flagstat's "0 duplicates" is not a finding.
- The plasmid-like read group rests on BLAST of single reads and on mapping only.
- The download step was checked against existing data; a full from-scratch
  re-download has not been re-tested.

_AI disclosure: Scripts and write-up were developed with assistance from Claude (Anthropic), including help with command and shell syntax. The datasets, analysis decisions and results are my own, and I ran and verified every step._
