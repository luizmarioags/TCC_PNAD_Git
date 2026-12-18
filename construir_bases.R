#!/usr/bin/env Rscript
# ETAPA 1. Microdados do IBGE (ZIP ou TXT) -> um Parquet por ano.
#
#   Rscript construir_bases.R             # 2012 a 2024
#   Rscript construir_bases.R 2022 2023   # só os anos informados
args_todos <- commandArgs(trailingOnly = FALSE)
.arq <- sub("^--file=", "", grep("^--file=", args_todos, value = TRUE))
repo <- if (length(.arq)) dirname(normalizePath(.arq[1])) else getwd()
source(file.path(repo, "R", "carregar.R"), encoding = "UTF-8")
exigir_pacotes(c("readr", "arrow"))

anos <- as.integer(commandArgs(trailingOnly = TRUE))
if (!length(anos)) anos <- config$anos
if (anyNA(anos) || !all(anos %in% config$anos)) stop("Informe anos entre 2012 e 2024.")
for (a in anos) { importar_ano(a, config); invisible(gc()) }
