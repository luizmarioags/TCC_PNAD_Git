#!/usr/bin/env Rscript
# Extrai para dados/txt/ os ZIPs do IBGE salvos em dados/zip_files/ e confere se cada
# TXT saiu inteiro. Onde baixar: dados/README.md.
#
#   Rscript extrair_microdados.R             # 2012 a 2024
#   Rscript extrair_microdados.R 2015        # só os anos informados
#
# Pastas Visita_1 (2012 a 2019 e 2022 a 2024) e Visita_5 (2020 e 2021) do IBGE: os ZIPs
# das duas vão para a mesma pasta, porque a visita está no nome do arquivo.
args_todos <- commandArgs(trailingOnly = FALSE)
.arq <- sub("^--file=", "", grep("^--file=", args_todos, value = TRUE))
repo <- if (length(.arq)) dirname(normalizePath(.arq[1])) else getwd()
source(file.path(repo, "R", "carregar.R"), encoding = "UTF-8")

anos <- as.integer(commandArgs(trailingOnly = TRUE))
if (!length(anos)) anos <- config$anos
if (anyNA(anos) || !all(anos %in% config$anos)) stop("Informe anos entre ", min(config$anos), " e ", max(config$anos), ".")
sem_zip <- Filter(function(a) is.null(extrair_ano(a, config)), anos)
for (a in sem_zip)
  aviso_log("Falta o ZIP de ", a, ": baixe PNADC_", a, "_visita", config$visitas[[as.character(a)]],
            "_<data>.zip da pasta Visita_", config$visitas[[as.character(a)]], "/Dados")
if (length(sem_zip) < length(anos)) aviso_log("Extração concluída. Agora: Rscript construir_bases.R ",
                                              paste(setdiff(anos, sem_zip), collapse = " "))
