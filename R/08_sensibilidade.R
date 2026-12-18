# ETAPA 8. Sensibilidade a variáveis omitidas, de Cinelli e Hazlett (2020)
# (Equações 3.10 a 3.13; Tabela 4.4 e Figura 4.14).

TRATAMENTOS <- c("log_Renda_PC_Sem_Apos", "IF", "Coef_Concentracao")

# O sensemakr exige um objeto lm: usamos a regressão sobre as variáveis em desvio
# da média de cada UF e informamos o coeficiente e o erro-padrão robusto do modelo.
analisar_sensibilidade <- function(est) {
  d <- as.data.frame(est$dados)
  cols <- c("Gini_Total", REGRESSORES)
  w <- as.data.frame(lapply(d[cols], function(x) x - stats::ave(as.numeric(x), d$UF)))
  esqueleto <- stats::lm(stats::reformulate(REGRESSORES, "Gini_Total", intercept = FALSE), data = w)
  gl <- stats::df.residual(esqueleto)
  tab <- est$fe_robusto

  rv <- do.call(rbind, lapply(TRATAMENTOS, function(v) {
    r <- function(alfa) 100 * as.numeric(sensemakr::robustness_value(
      t_statistic = tab[v, "t value"], dof = gl, alpha = alfa))
    data.frame(Variavel = v, RV_efeito_nulo = r(1), RV_insignificancia_5pct = r(0.05))
  }))
  objetos <- setNames(lapply(TRATAMENTOS, function(v) sensemakr::sensemakr(
    model = esqueleto, treatment = v, estimate = tab[v, "Estimate"], se = tab[v, "Std. Error"],
    dof = gl)), TRATAMENTOS)
  list(rv = rv, objetos = objetos, gl = gl)
}
