#!/usr/bin/env Rscript
# Testes das fórmulas, sem microdados. run.R executa este arquivo antes de começar.
#   Rscript tests/testes_unitarios.R
if (!exists("repo")) {
  .arq <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  repo <- normalizePath(if (length(.arq)) file.path(dirname(.arq[1]), "..") else getwd())
  source(file.path(repo, "R", "carregar.R"), encoding = "UTF-8")
}
ok <- function(descricao, cond) {
  if (!isTRUE(all(cond))) stop("FALHOU: ", descricao, call. = FALSE)
  cat("ok  ", descricao, "\n")
}
perto <- function(a, b, tol = 1e-10) max(abs(a - b)) < tol
set.seed(42)

# Gini
ok("Gini é zero com rendas iguais", perto(gini(rep(5, 100), rep(1, 100)), 0))
ok("Gini de (0, 1) é 1/2", perto(gini(c(0, 1), c(1, 1)), 0.5))
x <- rlnorm(500); w <- runif(500, 1, 9)
ok("Gini não muda com a escala da renda", perto(gini(x, w), gini(7 * x, w)))
ok("Peso 2 equivale a repetir o domicílio", perto(gini(x, rep(2, 500)), gini(rep(x, 2), rep(1, 1000)), 1e-3))
# convey::svygini usa outra correção de amostra finita: a diferença cai com n e,
# no tamanho da PNAD, fica na sexta casa decimal.
if (requireNamespace("convey", quietly = TRUE)) {
  y <- rlnorm(50000); z <- runif(50000, 1, 9)
  des <- survey::svydesign(~1, weights = ~z, data = data.frame(y, z))
  ok("Gini próximo ao de convey::svygini",
     perto(gini(y, z), as.numeric(coef(convey::svygini(~y, convey::convey_prep(des)))), 1e-4))
}

# Decomposição
dom_teste <- function(ano, n = 800) {
  d <- as.data.frame(setNames(lapply(FONTES, function(h) rlnorm(n) * rbinom(n, 1, .4)), paste0("pc_", FONTES)))
  d$pc_total <- rowSums(d); d$peso_pessoas <- runif(n, 1, 9); d$Ano <- ano; d
}
a <- cbind(Ano = 2012, decompor_gini(dom_teste(2012))); b <- cbind(Ano = 2013, decompor_gini(dom_teste(2013)))
ok("Participações somam 1", perto(sum(a$Share), 1))
ok("G é a soma de phi_h * C_h", perto(sum(a$Contribuicao), a$Gini_Total[1]))
v <- variacao_gini(rbind(a, b)); t <- v[v$Fonte == "TOTAL", ]
ok("Efeitos composição e concentração somam a variação do Gini", perto(t$Efeito_Total, t$Delta_Gini))

# Focalização
d <- data.frame(peso = c(1, 1, 2, 4), pc_bf = c(50, 0, 0, 10), pc_total = c(60, 20, 500, 900))
f <- focalizar(d$pc_total - d$pc_bf < 100, d$pc_bf > 0, d$peso)
ok("PI e NPI conferem com a conta à mão", perto(c(f$PI, f$NPI), c(1 / 2, 4 / 6)))
ok("Com alfa = 0,5, IF é igual a PI - NPI", perto(f$IF, f$PI - f$NPI))
ds <- dom_teste(2012, 300); np <- sample(1:5, 300, TRUE); ds$peso_pessoas <- ds$peso_pessoas * np
dp <- ds[rep(1:300, np), ]; dp$peso_pessoas <- dp$peso_pessoas / rep(np, np)
ok("Domicílio com peso n*w equivale a n pessoas com peso w", perto(decompor_gini(ds)$Contribuicao, decompor_gini(dp)$Contribuicao))
ok("Mediana ponderada", quantil_pond(c(1, 2, 3), c(1, 1, 5)) == 3)
dq <- data.frame(Ano = 2012, peso = 1, peso_pessoas = 1, pc_bf = 0, pc_total = as.numeric(1:1000))
falha <- function(...) inherits(try(conferir_cobertura(...), silent = TRUE), "try-error")
ok("Base sem alguma UF ou trimestre é recusada", falha(2015, UFS[-1], 1:4) && falha(2015, UFS, 1:3) && !falha(2015, UFS, c("1", "2", "3", "4")))
linha_regra <- function(r) linha_pobreza(dq, utils::modifyList(config, REGRAS_POBREZA[[r]]))
ok("As três regras de pobreza dão a linha esperada",
   perto(vapply(names(REGRAS_POBREZA), linha_regra, 0), c(0.6 * 600, 0.6 * 500, 600)))
# A regra "script_original" tem de dar os números do script original, por UF, ano e programa.
if (all(vapply(c("survey", "convey", "dplyr", "tidyr"), requireNamespace, NA, quietly = TRUE))) {
  g <- do.call(rbind, lapply(2012:2014, function(a) dom_teste(a, 2700)))
  g$UF <- rep(UFS, length.out = nrow(g)); g$regiao <- regiao_da_uf(g$UF); g$rural <- FALSE
  g$peso <- runif(nrow(g), 1, 9)
  progs <- c(recebe_bf = "bf", recebe_bpc = "bpc", recebe_ops = "ops", recebe_aposentadoria = "aposentadorias")
  for (z in names(progs)) g[[z]] <- as.numeric(g[[paste0("pc_", progs[[z]])]] > 0)
  g$renda_total_efe_pc_anual_sem_bf <- g$pc_total - g$pc_bf
  amb <- new.env(parent = globalenv())
  for (z in c("survey", "convey", "dplyr", "tidyr")) for (o in getNamespaceExports(z))
    if (!exists(o, amb, inherits = FALSE)) assign(o, getExportedValue(z, o), amb)
  source(file.path(repo, "tests", "referencia", "focalizacao_original.R"), local = amb, encoding = "UTF-8")
  # Um desenho por ano: a linha de pobreza é anual.
  velho <- do.call(rbind, lapply(split(g, g$Ano), function(x) {
    des <- convey::convey_prep(survey::svydesign(~1, weights = ~peso, data = x))
    as.data.frame(amb$calcular_focalizacao_multiplos(des, names(progs)))
  }))
  novo <- focalizar_dominios(g, utils::modifyList(config, REGRAS_POBREZA$script_original), unname(progs))
  novo <- novo[novo$nivel == "UF", ]
  m <- match(paste(progs[velho$programa], velho$Ano, velho$UF), paste(novo$programa, novo$Ano, novo$UF))
  ok("Focalização igual à do script original (324 combinações)",
     nrow(velho) == 324 && !anyNA(m) && perto(as.matrix(velho[c("PI", "NPI", "IF")]), as.matrix(novo[m, c("PI", "NPI", "IF")])))
}

# Harmonização das rubricas
nomes <- c(VARS_RENDA_ATE_2015, VARS_RENDA_APOS_2015, "VD4020")
p <- as.data.frame(setNames(rep(list(c(NA_real_, NA_real_)), length(nomes)), nomes))
p$Trimestre <- c("3", "4"); p$V500111[1] <- 1000; p$V500711[1] <- 70; p$V5002A2[2] <- 200; p$V5004A2[2] <- 900
m <- harmonizar_rendas(p, 2015, "monografia"); k <- harmonizar_rendas(p, 2015, "corrigida")
ok("Regra da monografia perde a renda do 4º tri/2015", is.na(m$bf[2]) && is.na(m$aposentadorias[2]))
ok("Regra corrigida recupera a renda do 4º tri/2015", k$bf[2] == 200 && k$aposentadorias[2] == 900)
ok("Regra corrigida soma doações às pensões", is.na(m$pensoes_doacoes[1]) && k$pensoes_doacoes[1] == 70)

# Números publicados
pub <- function(z) utils::read.csv(file.path(repo, "resultados", "tabelas", z), encoding = "UTF-8")
dec <- pub("decomposicao_gini_brasil.csv"); foc <- pub("focalizacao_brasil.csv")
ok("Publicado: 13 anos x 9 fontes", nrow(dec) == 117 && all(table(dec$Ano) == 9))
ok("Publicado: participações somam 1", perto(tapply(dec$Share, dec$Ano, sum), 1, 1e-8))
ok("Publicado: G = soma das contribuições", perto(tapply(dec$Contribuicao, dec$Ano, sum), tapply(dec$Gini_Total, dec$Ano, mean), 1e-5))
ok("Publicado: IF = PI - NPI", perto(foc$IF, foc$PI - foc$NPI, 2.1e-4))
cat("Todos os testes passaram.\n")
