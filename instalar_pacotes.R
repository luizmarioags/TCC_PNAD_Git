#!/usr/bin/env Rscript
# Instala as dependências. Rode uma única vez; nenhum outro script instala nada.
obrigatorios <- c("readr", "arrow", "readxl", "plm", "lmtest", "sensemakr", "ggplot2")
opcionais <- c("sf", "geobr",                    # mapas
               "performance", "see", "qqplotr", "patchwork",  # Figura 4.13
               "survey", "convey")               # conferência do Gini nos testes
options(repos = c(CRAN = "https://cloud.r-project.org"), timeout = 600)
faltam <- function(p) p[!vapply(p, requireNamespace, logical(1), quietly = TRUE)]
novos <- faltam(c(obrigatorios, opcionais))
if (length(novos)) install.packages(novos)
if (length(faltam(obrigatorios))) stop("Falha ao instalar: ", paste(faltam(obrigatorios), collapse = ", "))
if (length(faltam(opcionais))) message("Opcionais ausentes: ", paste(faltam(opcionais), collapse = ", "))
message("Dependências obrigatórias instaladas.")
