#!/bin/bash
#SBATCH --gres=lscratch:50
#SBATCH --cpus-per-task=2
#SBATCH --mem=8g

#$1: tsv file, $2: vcf.gz file, $3: hg19 or hg38
#the first line was skipped

set -euo pipefail

# $1: input TSV
# $2: output VCF.gz
# $3: hg19 or hg38

module load samtools

input_tsv=$1
output_vcf=$2
genome_build=$3

{
    cat "$HOME/git/variant_prioritization/dev/vcf.header.${genome_build}"

    sed 's/\r$//' "$input_tsv" |
        tail -n +2 |
        LC_ALL=C sort -s -t $'\t' -k1,1V -k2,2n |
        awk -F'\t' 'BEGIN {OFS="\t"} {
            print $1,$2,$3,$4,$5,"30","PASS",".","GT:GQ:DP","0/1:50:100"
        }'
} | bgzip -c > "$output_vcf"

tabix -p vcf -f "$output_vcf"

