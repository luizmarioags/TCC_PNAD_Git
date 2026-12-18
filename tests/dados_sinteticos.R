# Gera microdados FICTÍCIOS no formato de largura fixa do IBGE, usando os inputs
# oficiais de cada ano. Servem só para testar o caminho inteiro do código: os
# números não têm nenhum significado.
gerar_txt_sintetico <- function(ano, config, domicilios_por_uf = 40) {
  layout <- ler_layout(achar_input(ano, config))
  n_dom <- domicilios_por_uf * length(UFS)
  uf <- rep(UFS, each = domicilios_por_uf)
  tri <- rep(1:4, length.out = n_dom)
  tam <- sample(1:5, n_dom, TRUE)
  i <- rep(seq_len(n_dom), tam)
  n <- length(i)
  ordem <- sequence(tam)
  rico <- rlnorm(n_dom, 0, 0.8) * (1 + (uf %/% 10) / 8)
  idade <- ifelse(ordem == 1, sample(25:80, n, TRUE), sample(0:70, n, TRUE))
  v <- function(p, media) ifelse(runif(n) < p & idade >= 14, round(media * rico[i] * rlnorm(n, 0, 0.3)), NA)
  pobre <- 1 / (1 + exp(3 * (rico[i] - 0.8)))

  d <- data.frame(Ano = ano, Trimestre = tri[i], UF = uf[i],
    UPA = sprintf("%02d%07d", uf[i], (i - 1) %/% 10 + 1), Estrato = sprintf("%02d%05d", uf[i], 1),
    V1008 = sprintf("%02d", (i - 1) %% 10 + 1), V1014 = "01",
    V1022 = ifelse((i %% 7) == 0, 2, 1), V1031 = round(runif(n_dom, 100, 900), 4)[i],
    V2003 = sprintf("%02d", ordem), V2009 = idade, V3001 = ifelse(idade < 5, NA, 1 + rbinom(n, 1, 0.1)),
    VD2002 = ifelse(ordem == 1, "01", ifelse(ordem == 5, "16", "03")),
    VD2003 = (tam - (tam == 5))[i], VD3004 = ifelse(idade < 5, NA, sample(1:7, n, TRUE)),
    VD4001 = ifelse(idade < 14, NA, sample(1:2, n, TRUE, c(.65, .35))), VD4020 = v(.6, 1500))
  d$V1032 <- d$V1031
  r <- list(bpc = v(.03, 900), bf = ifelse(runif(n) < .5 * pobre & ordem == 1, sample(80:600, n, TRUE), NA),
            ops = v(.01, 150), inss = ifelse(idade > 60, v(.7, 1200), NA), rpps = ifelse(idade > 60, v(.1, 4000), NA),
            sde = v(.02, 1000), pensao = v(.02, 500), doacao = v(.02, 300), alug = v(.03, 1200), outros = v(.04, 500))
  antigas <- ano < 2015 | (ano == 2015 & d$Trimestre < 4)
  novas <- !antigas
  se <- function(cond, x) ifelse(cond, x, NA)
  if (ano <= 2015) d <- cbind(d, V500111 = se(antigas, r$inss), V500211 = se(antigas, r$rpps), V500311 = NA,
    V500411 = NA, V500511 = se(antigas, r$pensao), V500611 = se(antigas, r$alug), V500711 = se(antigas, r$doacao),
    V500811 = se(antigas, r$sde), V500911 = se(antigas, r$bpc), V501011 = se(antigas, r$bf),
    V501111 = se(antigas, r$ops), V501211 = se(antigas, r$outros), V501311 = NA)
  if (ano >= 2015) d <- cbind(d, V5001A2 = se(novas, r$bpc), V5002A2 = se(novas, r$bf), V5003A2 = se(novas, r$ops),
    V5004A2 = se(novas, soma_na(r$inss, r$rpps)), V5005A2 = se(novas, r$sde),
    V5006A2 = se(novas, soma_na(r$pensao, r$doacao)), V5007A2 = se(novas, r$alug), V5008A2 = se(novas, r$outros))

  # Monta a linha de largura fixa, deixando em branco o que não é usado.
  layout <- layout[layout$variavel %in% names(d), ]
  layout <- layout[order(layout$inicio), ]
  linha <- rep("", n); pos <- 1L
  for (k in seq_len(nrow(layout))) {
    larg <- layout$fim[k] - layout$inicio[k] + 1L
    x <- d[[layout$variavel[k]]]
    txt <- ifelse(is.na(x), "", format(x, trim = TRUE, scientific = FALSE))
    if (layout$tipo[k] == "c" && is.numeric(x)) txt <- ifelse(is.na(x), "", formatC(x, width = larg, flag = "0", format = "d"))
    linha <- paste0(linha, strrep(" ", layout$inicio[k] - pos), formatC(trimws(txt), width = larg))
    pos <- layout$fim[k] + 1L
  }
  dir.create(config$dir_txt, recursive = TRUE, showWarnings = FALSE)
  writeLines(linha, file.path(config$dir_txt, sprintf("PNADC_%d_visita%d.txt", ano, config$visitas[[as.character(ano)]])))
  invisible(d)
}
