# ETAPA 11. Mapas por UF: Figuras 4.2, 4.5, 4.10 a 4.12 e B.1 a B.6.

ler_malha <- function(config) {
  if (!requireNamespace("sf", quietly = TRUE)) stop("instale o pacote sf")
  if (nzchar(config$malha)) {
    m <- if (grepl("\\.rds$", config$malha, ignore.case = TRUE)) readRDS(config$malha)
         else sf::st_read(config$malha, quiet = TRUE)
    if (!"code_state" %in% names(m)) stop("A malha precisa da coluna code_state (código IBGE da UF).")
    return(m)
  }
  if (!requireNamespace("geobr", quietly = TRUE)) stop("instale geobr ou informe VENDAVAL_MALHA")
  geobr::read_state(year = 2020, showProgress = FALSE)
}

mapa <- function(malha, d, coluna, titulo, legenda, escala = 1) {
  m <- merge(malha, d, by.x = "code_state", by.y = "UF")
  m$valor <- m[[coluna]] * escala
  g <- ggplot2::ggplot(m) + ggplot2::geom_sf(ggplot2::aes(fill = .data$valor), colour = "white", linewidth = 0.15) +
    ggplot2::scale_fill_viridis_c(name = legenda, labels = virgula) +
    ggplot2::labs(title = titulo, caption = FONTE_DADOS) + ggplot2::theme_void() +
    ggplot2::theme(plot.title = ggplot2::element_text(face = "bold", hjust = 0.5),
                   strip.text = ggplot2::element_text(face = "bold"))
  if (length(unique(m$Ano)) > 1) g <- g + ggplot2::facet_wrap(~Ano, ncol = 2)
  g
}

gerar_mapas <- function(dec, foc, dir, config) {
  malha <- tryCatch(ler_malha(config), error = function(e) {
    aviso_log("Mapas não gerados: ", conditionMessage(e)); NULL })
  if (is.null(malha)) return(invisible(NULL))
  uf <- function(x) { x <- x[x$nivel == "UF", ]; x$UF <- as.numeric(x$UF); x }
  bf <- uf(dec[dec$Fonte == config$programa, ]); fo <- uf(foc)
  a <- config$ano_mapa
  isolados <- list(
    list("figura_4_2", bf, "Gini_Total", "Índice de Gini por UF", "Gini", 1),
    list("figura_4_5", bf, "Share", "Participação do Bolsa Família na renda", "%", 100),
    list("figura_4_10", fo, "IF", "Índice de Focalização por UF", "IF", 1),
    list("figura_4_11", fo, "NPI", "Erro tipo I (não pobres incluídos)", "%", 100),
    list("figura_4_12", fo, "PE", "Erro tipo II (pobres excluídos)", "%", 100))
  for (x in isolados) {
    d <- x[[2]][x[[2]]$Ano == a, ]
    if (nrow(d)) salvar(mapa(malha, d, x[[3]], paste0(x[[4]], ", ", a), x[[5]], x[[6]]), dir, x[[1]], config, 7, 6)
  }
  blocos <- list(2012:2015, 2016:2019, 2020:2023)
  for (i in seq_along(blocos)) {
    d <- bf[bf$Ano %in% blocos[[i]], ]
    if (!nrow(d)) next
    periodo <- paste(range(blocos[[i]]), collapse = " a ")
    salvar(mapa(malha, d, "Gini_Total", paste("Índice de Gini por UF,", periodo), "Gini"),
           dir, paste0("figura_B_", i), config, 8, 7)
    salvar(mapa(malha, d, "Share", paste("Participação do Bolsa Família,", periodo), "%", 100),
           dir, paste0("figura_B_", i + 3), config, 8, 7)
  }
}
