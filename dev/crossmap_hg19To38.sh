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

module load crossmap

input_vcf=$1
output_vcf=$2 #without gz in name

crossmap vcf --chromid l /data/OGL/resources/ucsc/hg19ToHg38.over.chain.gz \
  $input_vcf /data/OGL/resources/genomes/NCBI/GRCh38Decoy/genome.fa $output_vcf
bgzip $output_vcf
tabix -p vcf -f "$output_vcf".gz

