# ETAPA 3. Índice de Gini e decomposição por fontes (Equações 3.2 e 3.3, Apêndice A):
#   G = soma de phi_h * C_h,   pi_h = G - C_h
# A distribuição é de pessoas, ordenadas pela renda domiciliar per capita.

# Coeficiente de concentração de uma fonte, com a população ordenada pela renda
# total. Aplicado à própria renda total, devolve o índice de Gini.
coef_concentracao <- function(fonte, total, peso) {
  ok <- stats::complete.cases(fonte, total, peso)
  fonte <- fonte[ok]; total <- total[ok]; peso <- peso[ok]
  massa <- sum(fonte * peso)
  if (!length(fonte) || massa == 0) return(NA_real_)
  o <- order(total)
  p <- cumsum(peso[o]) / sum(peso)
  sum((p + c(0, p[-length(p)])) * fonte[o] * peso[o]) / massa - 1
}

gini <- function(x, peso) coef_concentracao(x, x, peso)

decompor_gini <- function(dom) {
  g <- gini(dom$pc_total, dom$peso_pessoas)
  massa <- sum(dom$pc_total * dom$peso_pessoas)
  linhas <- lapply(FONTES, function(h) {
    x <- dom[[paste0("pc_", h)]]
    phi <- sum(x * dom$peso_pessoas) / massa
    ch <- coef_concentracao(x, dom$pc_total, dom$peso_pessoas)
    data.frame(Fonte = h, Share = phi, Coef_Concentracao = ch,
               Contribuicao = if (phi == 0) 0 else phi * ch)
  })
  r <- do.call(rbind, linhas)
  r$Gini_Total <- g
  r$Contribuicao_Rel <- 100 * r$Contribuicao / g
  r$Progressividade <- g - r$Coef_Concentracao
  r
}

# Brasil, cinco regiões e 27 UFs de um ano.
decompor_dominios <- function(dom) {
  dominios <- c(list(list(nivel = "Brasil", regiao = "Brasil", UF = "BR", i = rep(TRUE, nrow(dom)))),
    lapply(unname(REGIOES), function(r) list(nivel = "Região", regiao = r, UF = NA, i = dom$regiao == r)),
    lapply(UFS, function(u) list(nivel = "UF", regiao = regiao_da_uf(u), UF = as.character(u), i = dom$UF == u)))
  do.call(rbind, lapply(dominios, function(x) {
    if (!any(x$i)) return(NULL)
    cbind(Ano = dom$Ano[1], nivel = x$nivel, regiao = x$regiao, UF = x$UF, decompor_gini(dom[x$i, ]))
  }))
}

# Curvas de concentração e de Lorenz (Figura 4.4), reduzidas a uma grade de pontos.
curvas_concentracao <- function(dom, pontos = 400) {
  o <- order(dom$pc_total)
  p <- cumsum(dom$peso_pessoas[o]) / sum(dom$peso_pessoas)
  grade <- seq(0, 1, length.out = pontos)
  do.call(rbind, lapply(c("total", FONTES), function(h) {
    m <- cumsum(dom[[paste0("pc_", h)]][o] * dom$peso_pessoas[o])
    if (m[length(m)] == 0) return(NULL)
    data.frame(Fonte = h, populacao = grade,
               renda = stats::approx(c(0, p), c(0, m / m[length(m)]), grade, ties = "ordered", rule = 2)$y)
  }))
}
