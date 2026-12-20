#!/usr/bin/env Rscript
# Roda o pacote de ponta a ponta com microdados FICTÍCIOS, em pasta temporária:
# TXT -> Parquet -> tabelas, figuras e painel, nas duas especificações.
#   Rscript tests/teste_integracao.R
.arq <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
repo <- normalizePath(file.path(dirname(.arq[1]), ".."))
source(file.path(repo, "R", "carregar.R"), encoding = "UTF-8")
set.seed(2025)
tmp <- file.path(tempdir(), "vendaval")
config$dir_txt <- file.path(tmp, "txt"); config$dir_parquet <- file.path(tmp, "parquet")
config$formatos <- "png"; config$dpi <- 72L

# Malha fictícia: um quadrado por UF, para testar os mapas sem internet.
if (requireNamespace("sf", quietly = TRUE)) {
  q <- function(i) { x <- i %% 6; y <- i %/% 6
    sf::st_polygon(list(rbind(c(x, y), c(x + .9, y), c(x + .9, y + .9), c(x, y + .9), c(x, y)))) }
  dir.create(tmp, showWarnings = FALSE)
  config$malha <- file.path(tmp, "malha.rds")
  saveRDS(sf::st_sf(code_state = UFS, geometry = sf::st_sfc(lapply(seq_along(UFS), q))), config$malha)
} else config$fazer_mapas <- FALSE

source(file.path(repo, "tests", "dados_sinteticos.R"), encoding = "UTF-8")
for (a in config$anos) {
  gerar_txt_sintetico(a, config)
  importar_ano(a, config)
}

r <- list()
for (e in names(ESPECIFICACOES)) r[[e]] <- executar(aplicar_especificacao(config, e), file.path(tmp, e))
destino <- Sys.getenv("VENDAVAL_TESTE_SAIDA")
if (nzchar(destino)) file.copy(tmp, destino, recursive = TRUE)

n <- function(x) nrow(x$painel)
br <- function(x, ano, fonte) x$dec$Share[x$dec$nivel == "Brasil" & x$dec$Ano == ano & x$dec$Fonte == fonte]
stopifnot(
  "painel da monografia tem 28 x 12 = 336" = n(r$monografia) == 336,
  "painel corrigido tem 27 x 12 = 324" = n(r$corrigida) == 324,
  "regra da monografia reduz a participação do BF em 2015" =
    br(r$monografia, 2015, "bf") < 0.9 * br(r$corrigida, 2015, "bf"),
  "as duas regras dão o mesmo BF em 2014" =
    abs(br(r$monografia, 2014, "bf") / br(r$corrigida, 2014, "bf") - 1) < 0.1,
  "cada especificação usa a sua regra de pobreza" =
    isTRUE(all.equal(r$monografia$foc$IF, r$monografia$foc_regras$IF[r$monografia$foc_regras$regra == "script_original"])) &&
    isTRUE(all.equal(r$corrigida$foc$IF, r$corrigida$foc_regras$IF[r$corrigida$foc_regras$regra == "texto"])),
  "G = soma das contribuições em todos os domínios" =
    max(abs(tapply(r$corrigida$dec$Contribuicao, interaction(r$corrigida$dec$Ano, r$corrigida$dec$nivel, r$corrigida$dec$regiao, r$corrigida$dec$UF, drop = TRUE), sum) -
            tapply(r$corrigida$dec$Gini_Total, interaction(r$corrigida$dec$Ano, r$corrigida$dec$nivel, r$corrigida$dec$regiao, r$corrigida$dec$UF, drop = TRUE), mean))) < 1e-10)
cat("Integração concluída: as duas especificações rodaram de ponta a ponta.\n")
