
#!/usr/bin/env bash
#
# 01_download.sh
# Download read subsets and reference genome sequences.
#
# Run from the project root with the ngs conda environment active:
#   bash scripts/01_download.sh
#
# Sampling strategy:
#   Illumina: first 250,000 read pairs (R1 and R2).
#   Nanopore: first 3,000 reads.
#
# Note:
#   Only the first reads are retained, not a random sample.
#   Each FASTQ record contains four lines.
#

set -euo pipefail

# --------------------------------------------------
# 1. Create project directories
# --------------------------------------------------

mkdir -p data/illumina data/nanopore data/reference


# --------------------------------------------------
# 2. Download and extract FASTQ subsets
# --------------------------------------------------

# fetch_subset URL N_LINES OUTFILE
#
# Downloads a compressed FASTQ file, retains the first
# N_LINES, recompresses it, and validates the result.

fetch_subset() {

    local url=$1
    local lines=$2
    local out=$3
    local tmp="${out}.tmp"

    # Skip an existing non-empty output file.
    if [ -s "$out" ]; then
        echo "Skipping existing file: $out"
        return 0
    fi

    echo "Downloading: $out"

    rm -f "$tmp"

    # Stream the remote FASTQ file and retain the first N_LINES.
    # head closes the pipe early, so curl may report error 23.
    # Validation below determines whether the subset is complete.
    curl -sSL "$url" | gunzip -c | head -n "$lines" | gzip > "$tmp" || true

    # Check the resulting number of lines.
    local got
    if ! got=$(gunzip -c "$tmp" 2>/dev/null | wc -l | tr -d ' '); then
        got=0
    fi
    

    # FASTQ requires exactly four lines per record.
    if [ "$got" -ne "$lines" ] || [ $((got % 4)) -ne 0 ]; then
        rm -f "$tmp"
        echo "ERROR: $out contains $got lines; expected $lines." >&2
        exit 1
    fi

    # Validate FASTQ format using SeqKit.
    if ! seqkit stats "$tmp" >/dev/null 2>&1; then
        rm -f "$tmp"
        echo "ERROR: FASTQ validation failed: $out" >&2
        exit 1
    fi

    # Move the validated temporary file into its final location.
    mv "$tmp" "$out"

    echo "Validated: $out"
}


# --------------------------------------------------
# 3. Illumina reads
# ENA run ERR022075
# Genome Analyzer IIx, paired-end 2 x 100 bp
# --------------------------------------------------

ILL="https://ftp.sra.ebi.ac.uk/vol1/fastq/ERR022/ERR022075"

for n in 1 2; do

    fetch_subset \
        "$ILL/ERR022075_$n.fastq.gz" \
        1000000 \
        "data/illumina/sub_$n.fq.gz"

done


# --------------------------------------------------
# 4. Nanopore reads
# ENA run SRR28350920
# --------------------------------------------------

fetch_subset \
    "https://ftp.sra.ebi.ac.uk/vol1/fastq/SRR283/020/SRR28350920/SRR28350920_1.fastq.gz" \
    12000 \
    "data/nanopore/sub.fq.gz"


# --------------------------------------------------
# 5. Download reference sequences from NCBI
# --------------------------------------------------

EFETCH="https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=nuccore&rettype=fasta&retmode=text"

# fetch_reference ACCESSION OUTFILE
fetch_reference() {

    local accession=$1
    local out=$2
    local tmp="${out}.tmp"

    # Skip an existing non-empty reference.
    if [ -s "$out" ]; then
        echo "Skipping existing reference: $out"
        return 0
    fi

    echo "Downloading reference: $accession"

    rm -f "$tmp"

    curl -fsSL "$EFETCH&id=$accession" -o "$tmp"

    # Check that the downloaded file contains a FASTA header.
    if ! grep -q '^>' "$tmp"; then
        rm -f "$tmp"
        echo "ERROR: Invalid FASTA reference: $accession" >&2
        exit 1
    fi

    mv "$tmp" "$out"

    echo "Validated reference: $out"
}


fetch_reference NC_000913.3 data/reference/MG1655.fasta

fetch_reference CP077071.1 data/reference/pECQ4552_IHU08.fasta


# --------------------------------------------------
# 6. Final summary
# --------------------------------------------------

echo
echo "Download and validation complete."
echo "Checking downloaded files..."

seqkit stats \
    data/illumina/sub_*.fq.gz \
    data/nanopore/sub.fq.gz \
    data/reference/*.fasta

echo
echo "All steps completed successfully."
