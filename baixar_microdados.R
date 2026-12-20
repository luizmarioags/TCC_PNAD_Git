#!/usr/bin/env Rscript
# Baixa os ZIPs oficiais da PNAD Contínua anual para dados/zip_files/ (opcional; o
# caminho recomendado é baixar à mão pelo site, como explica dados/README.md).
#
#   Rscript baixar_microdados.R             # 2012 a 2024, menos 2015
#   Rscript baixar_microdados.R 2022 2023   # só os anos informados
#
# O IBGE republica os arquivos com outra data no nome. Se um download falhar,
# confira o nome atual no site e baixe à mão para a mesma pasta.
args_todos <- commandArgs(trailingOnly = FALSE)
.arq <- sub("^--file=", "", grep("^--file=", args_todos, value = TRUE))
repo <- if (length(.arq)) dirname(normalizePath(.arq[1])) else getwd()
source(file.path(repo, "R", "carregar.R"), encoding = "UTF-8")

BASE <- "https://ftp.ibge.gov.br/Trabalho_e_Rendimento/Pesquisa_Nacional_por_Amostra_de_Domicilios_continua/Anual/Microdados/Visita"
REVISAO <- setNames(rep("20250822", 13), 2012:2024)
REVISAO[["2015"]] <- "20251210"
REVISAO[["2024"]] <- "20251119"

anos <- as.integer(commandArgs(trailingOnly = TRUE))
if (!length(anos)) {
  anos <- setdiff(config$anos, 2015)
  aviso_log("2015 fica de fora: o arquivo baixado por aqui veio incompleto. Baixe à mão (dados/README.md).")
}
if (anyNA(anos) || !all(anos %in% config$anos)) stop("Informe anos entre 2012 e 2024.")
options(timeout = 3600)
falhas <- c()
for (a in anos) {
  v <- config$visitas[[as.character(a)]]
  nome <- sprintf("PNADC_%d_visita%d_%s.zip", a, v, REVISAO[[as.character(a)]])
  destino <- file.path(config$dir_zip, nome)
  if (file.exists(destino)) { aviso_log(nome, " já existe"); next }
  parcial <- paste0(destino, ".partial")
  url <- sprintf("%s/Visita_%d/Dados/%s", BASE, v, nome)
  certo <- tryCatch(utils::download.file(url, parcial, mode = "wb") == 0, error = function(e) FALSE)
  if (certo) file.rename(parcial, destino) else { unlink(parcial); falhas <- c(falhas, a) }
}
if (length(falhas)) warning("Baixe à mão em ", BASE, ": ", paste(falhas, collapse = ", "))
