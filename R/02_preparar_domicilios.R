# ETAPA 2. Harmoniza as rubricas de renda, deflaciona, agrega por domicílio e
# calcula a renda domiciliar per capita de cada fonte (Seção 3.1, Equação 3.1).

# --- Harmonização das rubricas -----------------------------------------------
# O questionário mudou no 4º trimestre de 2015: treze rubricas (V500111...V501311)
# viraram oito (V5001A2...V5008A2).
#
#   "monografia": usa só a rubrica homônima até 2015. Ficam de fora a previdência
#                 do setor público (V500211), as doações (V500711) e parte dos
#                 outros rendimentos; no 4º tri/2015 toda renda fora do trabalho
#                 fica ausente. É o que o script original fazia.
#   "corrigida":  soma as rubricas equivalentes e, no 4º tri/2015, lê as novas.
harmonizar_rendas <- function(d, ano, modo = c("monografia", "corrigida")) {
  modo <- match.arg(modo)
  novas <- function(d) data.frame(
    bpc = d$V5001A2, bf = d$V5002A2, ops = d$V5003A2, aposentadorias = d$V5004A2,
    seguro_desemprego = d$V5005A2, pensoes_doacoes = d$V5006A2,
    aluguel = d$V5007A2, outros = d$V5008A2)
  antigas <- function(d) data.frame(
    bpc = d$V500911, bf = d$V501011, ops = d$V501111,
    aposentadorias = if (modo == "monografia") d$V500111 else soma_na(d$V500111, d$V500211),
    seguro_desemprego = d$V500811,
    pensoes_doacoes = if (modo == "monografia") d$V500511 else soma_na(d$V500511, d$V500711),
    aluguel = d$V500611,
    outros = if (modo == "monografia") d$V501211
             else soma_na(d$V500311, d$V500411, d$V501211, d$V501311))

  if (ano >= 2016) {
    r <- novas(d)
  } else {
    r <- antigas(d)
    if (ano == 2015 && modo == "corrigida") {
      t4 <- as.integer(d$Trimestre) == 4L
      r[t4, ] <- novas(d)[t4, names(r)]
    }
  }
  r$trabalho <- d$VD4020
  r[FONTES]
}

# --- Deflator oficial ----------------------------------------------------------
ler_deflator <- function(arquivo) {
  f <- as.data.frame(suppressMessages(readxl::read_excel(arquivo)))
  nomes <- tolower(names(f))
  pega <- function(...) f[[which(nomes %in% c(...))[1]]]
  data.frame(Ano = as.integer(pega("ano")), Trimestre = as.integer(substr(pega("trim", "trimestre"), 1, 2)),
             UF = as.integer(pega("uf")), CO2e = as.numeric(pega("co2e")))
}

# --- Pessoas com rendas reais --------------------------------------------------
preparar_pessoas <- function(d, ano, deflator, config) {
  d <- as.data.frame(d)
  if (config$excluir_nao_moradores)
    d <- d[!as.integer(d$VD2002) %in% 15:17, ]

  rendas <- harmonizar_rendas(d, ano, config$harmonizacao)
  chave <- function(x) paste(as.integer(x$Ano), as.integer(x$Trimestre), as.integer(x$UF))
  fator <- deflator$CO2e[match(chave(d), chave(deflator))]
  if (anyNA(fator)) stop("Deflator ausente para alguma combinação de trimestre e UF em ", ano)

  p <- data.frame(
    Ano = as.integer(d$Ano), UF = as.integer(d$UF), ID_DOMICILIO = d$ID_DOMICILIO,
    rural = as.integer(d$V1022) == 2L, peso = as.numeric(d[[config$peso]]),
    moradores = as.numeric(d$VD2003), idade = as.numeric(d$V2009),
    na_forca = as.integer(d$VD4001) %in% 1L, analfabeto = as.integer(d$V3001) %in% 2L,
    ef_completo = as.integer(d$VD3004) %in% 3L)
  cbind(p, setNames(rendas * fator, paste0("renda_", FONTES)))
}

# --- Domicílios ----------------------------------------------------------------
# Uma linha por domicílio. A renda de cada fonte é a soma dos moradores dividida
# por VD2003, que já exclui pensionistas e empregados domésticos da contagem.
agregar_domicilios <- function(p) {
  cols <- paste0("renda_", FONTES)
  somas <- rowsum(as.matrix(p[cols]), p$ID_DOMICILIO, na.rm = TRUE)
  prim <- p[match(rownames(somas), p$ID_DOMICILIO), ]
  moradores <- as.numeric(tapply(p$moradores, p$ID_DOMICILIO, max, na.rm = TRUE)[rownames(somas)])
  dom <- data.frame(prim[c("Ano", "UF", "ID_DOMICILIO", "rural", "peso")],
                    regiao = regiao_da_uf(prim$UF), moradores = moradores,
                    n_pessoas = as.numeric(table(p$ID_DOMICILIO)[rownames(somas)]), row.names = NULL)
  dom <- cbind(dom, setNames(as.data.frame(somas / moradores, row.names = FALSE), paste0("pc_", FONTES)))
  dom <- dom[is.finite(dom$moradores) & dom$moradores > 0, ]
  dom$pc_total <- rowSums(dom[paste0("pc_", FONTES)])
  # Peso para distribuições de pessoas: cada morador recebe a renda per capita do
  # domicílio. Uma linha com peso n*w dá o mesmo resultado que n linhas com peso w.
  dom$peso_pessoas <- dom$peso * dom$n_pessoas
  dom
}
