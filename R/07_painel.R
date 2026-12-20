# ETAPA 7. Painel de UFs: efeitos fixos, efeitos aleatórios e teste de Hausman
# (Seção 3.4, Equação 3.9; Tabela 4.3 e Figura 4.13).

REGRESSORES <- c("log_Renda_PC_Sem_Apos", "IF", "Coef_Concentracao", "Prop_PEA_PIA",
                 "Prop_Jovens", "Prop_Adultos", "Prop_Adulto_EF_Comp", "Prop_Adulto_Analfabeto")

ROTULOS_REG <- c(log_Renda_PC_Sem_Apos = "Log Renda PC (s/ Aposentadoria)",
                 IF = "Índice de Focalização (IF)", Coef_Concentracao = "Coef. Concentração",
                 Prop_PEA_PIA = "Proporção PEA/PIA", Prop_Jovens = "Proporção de Jovens",
                 Prop_Adultos = "Proporção de Adultos",
                 Prop_Adulto_EF_Comp = "Prop. Adultos com EF Completo",
                 Prop_Adulto_Analfabeto = "Prop. Adultos Analfabetos", "(Intercept)" = "Constante")

montar_painel <- function(dec, foc, controles, config) {
  niveis <- c("UF", if (config$brasil_no_painel) "Brasil")
  g <- dec[dec$Fonte == config$programa & dec$nivel %in% niveis,
           c("UF", "Ano", "Gini_Total", "Coef_Concentracao")]
  f <- foc[foc$area == "Total" & foc$nivel %in% niveis, c("UF", "Ano", "IF")]
  painel <- merge(merge(g, f, by = c("UF", "Ano")), controles, by = c("UF", "Ano"))
  renda <- switch(config$renda_painel,
                  transferencias = painel$Renda_PC_Transferencias,
                  total_sem_aposentadorias = painel$Renda_PC_Total_Sem_Apos,
                  stop("renda_painel inválida: ", config$renda_painel))
  painel$log_Renda_PC_Sem_Apos <- log(renda)
  painel <- painel[painel$Ano %in% config$anos_painel, ]
  painel[order(painel$UF, painel$Ano), ]
}

estimar_painel <- function(painel) {
  dados <- plm::pdata.frame(painel, index = c("UF", "Ano"))
  f <- stats::reformulate(REGRESSORES, "Gini_Total")
  fe <- plm::plm(f, data = dados, model = "within", effect = "individual")
  re <- plm::plm(f, data = dados, model = "random", effect = "individual")
  # Erros-padrão robustos, agrupados por UF (HC1)
  ep <- function(m) lmtest::coeftest(m, vcov. = plm::vcovHC(m, type = "HC1", cluster = "group"))
  list(dados = dados, fe = fe, re = re, fe_robusto = ep(fe), re_robusto = ep(re),
       hausman = plm::phtest(fe, re))
}

coeficientes_painel <- function(est) {
  um <- function(tab, modelo) data.frame(Modelo = modelo, Variavel = rownames(tab),
    Coeficiente = tab[, 1], Erro_Padrao = tab[, 2], Estatistica = tab[, 3], p_valor = tab[, 4],
    row.names = NULL)
  rbind(um(unclass(est$fe_robusto), "FE"), um(unclass(est$re_robusto), "RE"))
}

ajuste_painel <- function(est) {
  um <- function(m, nome) {
    s <- summary(m)
    data.frame(Modelo = nome, N = stats::nobs(m), UFs = plm::pdim(m)$nT$n,
               R2 = s$r.squared[["rsq"]], R2_Ajustado = s$r.squared[["adjrsq"]],
               Estatistica_F = unname(s$fstatistic$statistic))
  }
  r <- rbind(um(est$fe, "FE"), um(est$re, "RE"))
  r$Hausman_chi2 <- unname(est$hausman$statistic)
  r$Hausman_gl <- unname(est$hausman$parameter)
  r$Hausman_p <- unname(est$hausman$p.value)
  r
}

# O mesmo modelo de efeitos fixos sob outras escolhas: cada regra de pobreza, sem 2015,
# sem 2020 e 2021, com efeitos de ano e com a outra variável de renda.
alternativas_painel <- function(dec, foc_regras, controles, config) {
  um <- function(regra, nome, d, x = REGRESSORES) {
    m <- plm::plm(stats::reformulate(x, "Gini_Total"), data = plm::pdata.frame(d, index = c("UF", "Ano")),
                  model = "within", effect = "individual")
    ct <- lmtest::coeftest(m, vcov. = plm::vcovHC(m, type = "HC1", cluster = "group"))
    v <- intersect(c("log_Renda_PC_Sem_Apos", "IF", "Coef_Concentracao"), rownames(ct))
    data.frame(Regra_pobreza = regra, Variante = nome, N = stats::nobs(m), Variavel = v,
               Coeficiente = ct[v, 1], Erro_Padrao = ct[v, 2], p_valor = ct[v, 4], row.names = NULL)
  }
  sem <- function(d, anos) d[!d$Ano %in% anos, ]
  com_ano <- c(REGRESSORES, "factor(Ano)")
  outra <- setdiff(c("transferencias", "total_sem_aposentadorias"), config$renda_painel)
  do.call(rbind, lapply(unique(foc_regras$regra), function(r) {
    foc <- foc_regras[foc_regras$regra == r, ]
    d <- montar_painel(dec, foc, controles, config)
    rbind(um(r, "base", d),
          um(r, "sem 2015", sem(d, 2015)),
          um(r, "sem 2020 e 2021", sem(d, 2020:2021)),
          um(r, "com efeitos de ano", d, com_ano),
          um(r, "com efeitos de ano, sem 2020 e 2021", sem(d, 2020:2021), com_ano),
          um(r, paste("renda:", outra), montar_painel(dec, foc, controles, utils::modifyList(config, list(renda_painel = outra)))))
  }))
}
