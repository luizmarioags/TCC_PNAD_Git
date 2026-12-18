# ETAPA 10. Figuras 4.1, 4.3, 4.4, 4.6 a 4.9, 4.13 e 4.14.

CORES_FONTES <- c(trabalho = "#1f78b4", bf = "#33a02c", bpc = "#e31a1c", aposentadorias = "#ff7f00",
                  ops = "#e0b000", seguro_desemprego = "#6a3d9a", pensoes_doacoes = "#b15928",
                  aluguel = "#a6cee3", outros = "#fb9a99")
CORES_REGIOES <- c(Norte = "#1b9e77", Nordeste = "#d95f02", Sudeste = "#7570b3", Sul = "#e7298a",
                   "Centro-Oeste" = "#66a61e")
FONTE_DADOS <- "Fonte: elaboração própria com base na PNAD Contínua (IBGE)."

tema <- function() {
  ggplot2::theme_bw(base_size = 11) +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank(),
                   panel.grid.major.x = ggplot2::element_blank(),
                   plot.title = ggplot2::element_text(face = "bold"),
                   plot.caption = ggplot2::element_text(hjust = 0))
}
virgula <- function(x) format(x, decimal.mark = ",", trim = TRUE)

salvar <- function(g, dir, nome, config, largura = 8, altura = 4.8) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  for (f in config$formatos)
    ggplot2::ggsave(file.path(dir, paste0(nome, ".", f)), g, width = largura, height = altura,
                    dpi = config$dpi, device = if (f == "pdf") grDevices::cairo_pdf else f, bg = "white")
  invisible(g)
}

serie <- function(d, y, cor, cores, titulo, eixo, legenda) {
  ggplot2::ggplot(d, ggplot2::aes(.data$Ano, .data[[y]], colour = .data[[cor]])) +
    ggplot2::geom_line(linewidth = 0.9) + ggplot2::geom_point(size = 2) +
    ggplot2::scale_colour_manual(values = cores, name = legenda) +
    ggplot2::scale_x_continuous(breaks = seq(2012, 2024, 2)) +
    ggplot2::scale_y_continuous(labels = virgula) +
    ggplot2::labs(title = titulo, x = "Ano", y = eixo, caption = FONTE_DADOS) + tema()
}

rotular <- function(x) factor(ROTULOS[x], levels = ROTULOS)

figura_gini_brasil <- function(dec_br, dir, config) {
  d <- unique(dec_br[c("Ano", "Gini_Total")]); d$s <- "Brasil"
  g <- serie(d, "Gini_Total", "s", c(Brasil = "#c00000"), "Índice de Gini no Brasil", "Índice de Gini", NULL) +
    ggplot2::theme(legend.position = "none")
  salvar(g, dir, "figura_4_1b", config)
}

figura_gini_regioes <- function(dec, dir, config) {
  d <- unique(dec[dec$nivel == "Região", c("Ano", "regiao", "Gini_Total")])
  salvar(serie(d, "Gini_Total", "regiao", CORES_REGIOES, "Índice de Gini por região", "Índice de Gini", "Região"),
         dir, "figura_4_1a", config)
}

figura_fontes <- function(dec_br, dir, config) {
  d <- dec_br; d$rotulo <- rotular(d$Fonte)
  cores <- setNames(CORES_FONTES, ROTULOS[names(CORES_FONTES)])
  salvar(serie(d, "Progressividade", "rotulo", cores, "Progressividade das fontes de renda", "Progressividade", "Fonte"),
         dir, "figura_4_3a", config)
  salvar(serie(d, "Share", "rotulo", cores, "Participação das fontes de renda", "Participação na renda", "Fonte"),
         dir, "figura_4_3b", config)
}

figura_curvas <- function(curvas, dir, config) {
  rot <- c(total = "Curva de Lorenz", ROTULOS)
  curvas$rotulo <- factor(rot[curvas$Fonte], levels = rot)
  cores <- setNames(c("black", CORES_FONTES), c("Curva de Lorenz", ROTULOS[names(CORES_FONTES)]))
  g <- ggplot2::ggplot(curvas, ggplot2::aes(.data$populacao, .data$renda, colour = .data$rotulo)) +
    ggplot2::geom_abline(linetype = "dashed") + ggplot2::geom_line(linewidth = 0.9) +
    ggplot2::scale_colour_manual(values = cores, name = "Fonte") + ggplot2::coord_equal() +
    ggplot2::scale_x_continuous(labels = virgula) + ggplot2::scale_y_continuous(labels = virgula) +
    ggplot2::labs(title = "Curvas de concentração das fontes de renda, todos os anos",
                  x = "População acumulada", y = "Renda acumulada", caption = FONTE_DADOS) + tema()
  salvar(g, dir, "figura_4_4", config, 8, 6)
}

figura_variacao <- function(var, dir, config) {
  var$Periodo <- paste(var$Ano1, var$Ano2, sep = "-")
  giro <- ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
  y <- ggplot2::scale_y_continuous(labels = virgula)
  zero <- ggplot2::geom_hline(yintercept = 0, linetype = "dashed")
  tot <- var[var$Fonte == "TOTAL", ]

  d <- var[var$Fonte != "TOTAL", ]; d$rotulo <- rotular(d$Fonte)
  a <- ggplot2::ggplot(d, ggplot2::aes(.data$Periodo, .data$Efeito_Total)) +
    ggplot2::geom_col(ggplot2::aes(fill = .data$rotulo)) +
    ggplot2::geom_line(data = tot, ggplot2::aes(y = .data$Delta_Gini, group = 1), linewidth = 0.8) +
    ggplot2::geom_point(data = tot, ggplot2::aes(y = .data$Delta_Gini), size = 2) + zero + y +
    ggplot2::scale_fill_manual(values = setNames(CORES_FONTES, ROTULOS[names(CORES_FONTES)]), name = "Fonte") +
    ggplot2::labs(title = "Contribuição de cada fonte para a variação do Gini", x = NULL,
                  y = "Variação (pontos de Gini)", caption = paste0("Linha: variação total. ", FONTE_DADOS)) +
    tema() + giro
  salvar(a, dir, "figura_4_6a", config)

  empilha <- function(x, cols, nomes) do.call(rbind, Map(function(c1, n) data.frame(
    Periodo = x$Periodo, Efeito = n, Valor = x[[c1]]), cols, nomes))
  e <- empilha(tot, c("Efeito_Composicao", "Efeito_Concentracao"), c("Composição", "Concentração"))
  b <- ggplot2::ggplot(e, ggplot2::aes(.data$Periodo, .data$Valor, fill = .data$Efeito)) +
    ggplot2::geom_col(position = "dodge") + zero + y +
    ggplot2::scale_fill_manual(values = c("Composição" = "#1b4965", "Concentração" = "#f4a261")) +
    ggplot2::labs(title = "Efeito composição e efeito concentração", x = NULL,
                  y = "Variação (pontos de Gini)", caption = FONTE_DADOS) + tema() + giro
  salvar(b, dir, "figura_4_6b", config)

  f <- empilha(var[var$Fonte == "bf", ], c("Efeito_Total", "Efeito_Composicao", "Efeito_Concentracao"),
               c("Total", "Composição", "Concentração"))
  c1 <- ggplot2::ggplot(f, ggplot2::aes(.data$Periodo, .data$Valor, colour = .data$Efeito, group = .data$Efeito)) +
    ggplot2::geom_line(linewidth = 0.9) + ggplot2::geom_point(size = 2) + zero + y +
    ggplot2::scale_colour_manual(values = c(Total = "#c00000", "Composição" = "#0072B2", "Concentração" = "#009E73")) +
    ggplot2::labs(title = "Efeitos do Bolsa Família sobre a variação do Gini", x = NULL,
                  y = "Variação (pontos de Gini)", caption = FONTE_DADOS) + tema() + giro
  salvar(c1, dir, "figura_4_7", config)
}

figura_erros_brasil <- function(foc_br, dir, config) {
  d <- rbind(data.frame(Ano = foc_br$Ano, Erro = "Tipo I (não pobres incluídos)", v = foc_br$NPI),
             data.frame(Ano = foc_br$Ano, Erro = "Tipo II (pobres excluídos)", v = foc_br$PE))
  salvar(serie(d, "v", "Erro", c("Tipo I (não pobres incluídos)" = "#1f78b4", "Tipo II (pobres excluídos)" = "#c00000"),
               "Erros de focalização do Bolsa Família", "Proporção de domicílios", "Erro"), dir, "figura_4_8", config)
}

figura_erros_regioes <- function(foc, dir, config) {
  d <- foc[foc$nivel == "Região", ]
  salvar(serie(d, "NPI", "regiao", CORES_REGIOES, "Erro tipo I por região", "Proporção (NPI)", "Região"), dir, "figura_4_9a", config)
  salvar(serie(d, "PE", "regiao", CORES_REGIOES, "Erro tipo II por região", "Proporção (PE)", "Região"), dir, "figura_4_9b", config)
}

figura_diagnostico <- function(est, dir, config) {
  if (!requireNamespace("performance", quietly = TRUE) || !requireNamespace("see", quietly = TRUE)) {
    aviso_log("Figura 4.13 não gerada: instale os pacotes performance, see e qqplotr.")
    return(invisible(NULL))
  }
  g <- plot(performance::check_model(est$fe, verbose = FALSE))
  salvar(g, dir, "figura_4_13", config, 11.7, 8.3)
}

figura_sensibilidade <- function(sens, dir, config) {
  nomes <- c(log_Renda_PC_Sem_Apos = "figura_4_14a", IF = "figura_4_14b", Coef_Concentracao = "figura_4_14c")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  for (v in names(nomes)) for (f in config$formatos) {
    arq <- file.path(dir, paste0(nomes[[v]], ".", f))
    if (f == "pdf") grDevices::cairo_pdf(arq, width = 7, height = 6)
    else grDevices::png(arq, width = 7, height = 6, units = "in", res = config$dpi)
    tryCatch({
      graphics::par(oma = c(0, 0, 2, 0))
      plot(sens$objetos[[v]])
      graphics::title(ROTULOS_REG[[v]], outer = TRUE)
    }, finally = grDevices::dev.off())
  }
}

# Figuras que dependem apenas das séries nacionais.
figuras_nacionais <- function(dec_br, foc_br, dir, config) {
  figura_gini_brasil(dec_br, dir, config)
  figura_fontes(dec_br, dir, config)
  v <- variacao_gini(dec_br)
  if (!is.null(v)) figura_variacao(v, dir, config)
  if (!is.null(foc_br)) figura_erros_brasil(foc_br, dir, config)
}
