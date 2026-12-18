#!/usr/bin/env Rscript
# Refaz tabelas e figuras nacionais a partir dos números publicados, sem microdados.
# Cobre as Tabelas 4.1, 4.2, A.2 e A.3 e as Figuras 4.1b, 4.3, 4.6, 4.7 e 4.8.
#
#   Rscript replot.R
args_todos <- commandArgs(trailingOnly = FALSE)
.arq <- sub("^--file=", "", grep("^--file=", args_todos, value = TRUE))
repo <- if (length(.arq)) dirname(normalizePath(.arq[1])) else getwd()
source(file.path(repo, "R", "carregar.R"), encoding = "UTF-8")
exigir_pacotes("ggplot2")

pub <- function(x) utils::read.csv(file.path(config$dir_publicado, "tabelas", x), encoding = "UTF-8")
dec_br <- pub("decomposicao_gini_brasil.csv")
foc_br <- pub("focalizacao_brasil.csv")
saida <- file.path(config$dir_saida, "publicado")
tabelas_nacionais(dec_br, foc_br, file.path(saida, "tabelas"))
figuras_nacionais(dec_br, foc_br, file.path(saida, "figuras"), config)
gravar_csv(variacao_gini(dec_br), file.path(saida, "tabelas", "variacao_gini_brasil.csv"))
aviso_log("Concluído. Resultados em ", saida)
