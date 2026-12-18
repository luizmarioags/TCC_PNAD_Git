#!/usr/bin/env Rscript
# ETAPAS 2 a 11. Dos Parquets às tabelas, figuras e mapas.
#
#   Rscript run.R                             # regras que geraram a monografia
#   Rscript run.R --especificacao=corrigida   # regras corrigidas
#   Rscript run.R 2012 2013                   # só alguns anos (sem o painel)
args_todos <- commandArgs(trailingOnly = FALSE)
.arq <- sub("^--file=", "", grep("^--file=", args_todos, value = TRUE))
repo <- if (length(.arq)) dirname(normalizePath(.arq[1])) else getwd()
source(file.path(repo, "R", "carregar.R"), encoding = "UTF-8")

args <- commandArgs(trailingOnly = TRUE)
opcao <- sub("^--especificacao=", "", grep("^--especificacao=", args, value = TRUE))
config <- aplicar_especificacao(config, if (length(opcao)) opcao[1] else config$especificacao)
anos <- as.integer(grep("^[0-9]+$", args, value = TRUE))
if (length(anos)) {
  if (!all(anos %in% config$anos)) stop("Informe anos entre 2012 e 2024.")
  config$anos <- sort(unique(anos))
}
exigir_pacotes(c("arrow", "readxl", "plm", "lmtest", "sensemakr", "ggplot2"))
if (config$testar_antes) source(file.path(repo, "tests", "testes_unitarios.R"), local = new.env(), encoding = "UTF-8")

saida <- file.path(config$dir_saida, config$especificacao)
executar(config, saida)
aviso_log("Concluído. Resultados em ", saida)
