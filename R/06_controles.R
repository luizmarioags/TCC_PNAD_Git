# ETAPA 6. Variáveis de controle e renda do modelo em painel (Seção 3.4), por UF
# e para o Brasil. Os controles são proporções de pessoas, ponderadas pelo peso.

controles_um <- function(p, dom) {
  w <- p$peso
  adulto <- p$idade %in% 25:64
  razao <- function(num, den) sum(w[num]) / sum(w[den])
  transf <- rowSums(dom[paste0("pc_", c("bf", "bpc", "ops", "seguro_desemprego", "pensoes_doacoes"))])
  data.frame(
    Prop_PEA_PIA = razao(p$na_forca, p$idade %in% 15:64),
    Prop_Jovens = razao(p$idade %in% 15:24, rep(TRUE, nrow(p))),
    Prop_Adultos = razao(adulto, rep(TRUE, nrow(p))),
    Prop_Adulto_EF_Comp = razao(adulto & p$ef_completo, adulto),
    Prop_Adulto_Analfabeto = razao(adulto & p$analfabeto, adulto),
    Renda_PC_Transferencias = media_pond(transf, dom$peso_pessoas),
    Renda_PC_Total_Sem_Apos = media_pond(dom$pc_total - dom$pc_aposentadorias, dom$peso_pessoas))
}

controles_dominios <- function(p, dom) {
  linhas <- lapply(UFS, function(u) {
    if (!any(dom$UF == u)) return(NULL)
    cbind(UF = as.character(u), controles_um(p[p$UF == u, ], dom[dom$UF == u, ]))
  })
  r <- do.call(rbind, c(list(cbind(UF = "BR", controles_um(p, dom))), linhas))
  cbind(Ano = dom$Ano[1], r)
}
