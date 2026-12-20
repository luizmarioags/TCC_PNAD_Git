#!/usr/bin/env Rscript
# Qual regra de linha de pobreza reproduz a Tabela 4.2? Calcula PI e NPI do Brasil
# sob 16 regras e ordena pela distância aos números publicados. Exige os Parquets.
#
#   Rscript conferir_focalizacao.R
#
# Saída: outputs/conferencia_focalizacao.csv (a primeira linha é a mais próxima).
args_todos <- commandArgs(trailingOnly = FALSE)
.arq <- sub("^--file=", "", grep("^--file=", args_todos, value = TRUE))
repo <- if (length(.arq)) dirname(normalizePath(.arq[1])) else getwd()
source(file.path(repo, "R", "carregar.R"), encoding = "UTF-8")
exigir_pacotes(c("arrow", "readxl"))

config <- aplicar_especificacao(config, "monografia")
deflator <- ler_deflator(config$deflator)
dom <- do.call(rbind, lapply(config$anos, function(a) { r <- ler_domicilios(a, deflator, config)$dom; gc(); r }))
pub <- utils::read.csv(file.path(config$dir_publicado, "tabelas", "focalizacao_brasil.csv"), encoding = "UTF-8")
r <- comparar_regras_focalizacao(dom, pub, config)
gravar_csv(r, file.path(config$dir_saida, "conferencia_focalizacao.csv"))
print(utils::head(r, 6), row.names = FALSE, digits = 4)
aviso_log("Tabela completa em ", file.path(config$dir_saida, "conferencia_focalizacao.csv"))
