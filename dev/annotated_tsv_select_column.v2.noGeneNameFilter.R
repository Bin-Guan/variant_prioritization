library(tidyverse)
library(readxl)

args <- commandArgs(trailingOnly=TRUE)
#setwd("W:/annotation/splicing")
#args <- c("noncanonical.hg38.anno3_6.tsv.temp.tsv", "test.tsv", "test.xlsx", "test.gene.hgmd.clinvar__chr1.ps.tsv")

Input_file <- args[1]
output_tsv_file <- args[2]
output_excel_file <- args[3]

#psOutput_file <- args[4]



OGLanno <- read_tsv(Input_file, col_names = TRUE, na = c("NA", "", "None", "NONE", ".", "FALSE", "False"), col_types = cols(.default = col_character())) %>%
  type_convert() %>% 
  separate_rows(CSQ, sep = "\\,") %>%
  separate(CSQ, c('allele','consequence','codons','amino_acids','gene','symbol','mane','mane_select','mane_plus_clinical',
                  'feature','exon','intron','hgvsc','hgvsp','max_af','max_af_pops','protein_position','biotype','canonical',
                  'domains','existing_variation','clin_sig','pick','pubmed','phenotypes','sift','polyphen','cadd_raw','cadd_phred',
                  'genesplicer','spliceregion','maxentscan_alt','maxentscan_diff','maxentscan_ref','existing_inframe_oorfs','existing_outofframe_oorfs','existing_uorfs','five_prime_utr_variant_annotation','five_prime_utr_variant_consequence',
                  'motif_name','motif_pos','high_inf_pos','motif_score_change','am_class','am_pathogenicity','refseq_match','bam_edit','source'),
           sep = "\\|", remove = TRUE, convert = TRUE) %>% 
  #gno2x_af_all,gno3_af_all,maxaf_annovar,gno2x_af_popmax,gno3_popmax,gno_gx_ratio,gno2x_an_all,gno3_an_all,gno2x_filter,gno3_filter AND max_af above from VEP.
  mutate(temp_genesplicer = case_when(grepl("High", genesplicer) ~ 3,
                                      grepl("Medium", genesplicer) ~ 1,
                                      TRUE ~ 0)) %>% 
  mutate(temp_maxentscan_diff =  case_when(abs(maxentscan_diff) > 6 ~ 6,
                                           abs(maxentscan_diff) > 3 ~ 3,
                                           TRUE ~ 0)) %>%
  replace_na(list(max_af=0)) %>%
  mutate(CSQ_score = ifelse(grepl("deleterious", sift), 0.5, 0) +
           ifelse(grepl("damaging", polyphen), 0.5, 0) +
           ifelse(is.na(cadd_phred), 0, ifelse(cadd_phred > 15, 0.5, 0) ) +
           temp_genesplicer + temp_maxentscan_diff  +
           ifelse(is.na(five_prime_utr_variant_consequence) | max_af > 0.001, 0, 1) +
           ifelse(is.na(am_class), 0, ifelse(am_class == "likely_pathogenic", 0.5, 0)) ) %>% 
  group_by(ID) %>% slice(which.max(CSQ_score)) %>% ungroup() %>%
  select(-temp_genesplicer, -temp_maxentscan_diff, -CSQ_score ) |> 
  mutate(temp_pangolin = pangolin) |> 
  separate_rows(temp_pangolin, sep = "ENSG") %>%
  separate(temp_pangolin, c("temp_pangolin_gene", "temp_pangolin_increase", "temp_pangolin_decrease","temp_warning"), sep = "\\|", remove = FALSE) %>% 
  separate(temp_pangolin_increase, c("temp_pangolin_incr_pos", "temp_pangolin_incr_score"), sep = ":", remove = TRUE, convert = TRUE) %>% 
  separate(temp_pangolin_decrease, c("temp_pangolin_decr_pos", "temp_pangolin_decr_score"), sep = ":", remove = TRUE, convert = TRUE) %>%
  mutate(pangolin_max = pmax(abs(temp_pangolin_incr_score), abs(temp_pangolin_decr_score), na.rm = TRUE)) %>%
  replace_na(list(pangolin_max = 0)) %>% 
  group_by(ID) %>%
  slice(which.max(pangolin_max)) %>% 
  ungroup(ID) %>% 
  separate(spliceai2, c("spliceai2_s4", "spliceai2_dist", "spliceai2_jnx_gain", "spliceai2_jnx_loss"), sep = "\\, ", remove = FALSE) %>%
  separate(spliceai2_jnx_gain, c("jnx_gain_score", "jnx_gain_d1", "jnx_gain_d2"), sep = "\\|", convert = TRUE) |> 
  separate(spliceai2_jnx_loss, c("jnx_loss_score", "jnx_loss_d1", "jnx_loss_d2"), sep = "\\|", convert = TRUE) |> 
  mutate(spliceai2_score_all = pmax(spliceai2_score, jnx_gain_score, jnx_loss_score)) |>
  select(-starts_with("temp_")) 

openxlsx::write.xlsx(list("OGLanno" = OGLanno), file = output_excel_file, firstRow = TRUE, firstCol = TRUE)
write_tsv(OGLanno, file.path('.', output_tsv_file), na="")

