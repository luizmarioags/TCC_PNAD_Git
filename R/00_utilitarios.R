# Constantes e funções de apoio usadas por todos os módulos.

FONTES <- c("trabalho", "bf", "bpc", "aposentadorias", "ops", "seguro_desemprego",
            "pensoes_doacoes", "aluguel", "outros")

# Siglas das tabelas da monografia (Tabela 3.1)
SIGLAS <- c(trabalho = "TRAB", bf = "BF", bpc = "BPC", aposentadorias = "APOS", ops = "OPS",
            seguro_desemprego = "SDE", pensoes_doacoes = "PDO", aluguel = "ALUG", outros = "OR")

ROTULOS <- c(trabalho = "Trabalho", bf = "Bolsa Família", bpc = "BPC",
             aposentadorias = "Aposentadorias", ops = "Outros programas sociais",
             seguro_desemprego = "Seguro-desemprego", pensoes_doacoes = "Pensões e doações",
             aluguel = "Aluguel e arrendamento", outros = "Outros rendimentos")

REGIOES <- c("1" = "Norte", "2" = "Nordeste", "3" = "Sudeste", "4" = "Sul", "5" = "Centro-Oeste")

UFS <- c(11:17, 21:29, 31:33, 35, 41:43, 50:53)

regiao_da_uf <- function(uf) unname(REGIOES[substr(as.character(uf), 1, 1)])

exigir_pacotes <- function(pacotes) {
  faltam <- pacotes[!vapply(pacotes, requireNamespace, logical(1), quietly = TRUE)]
  if (length(faltam))
    stop("Pacotes ausentes: ", paste(faltam, collapse = ", "),
         ". Rode antes: Rscript instalar_pacotes.R", call. = FALSE)
  invisible(TRUE)
}

aviso_log <- function(...) message(format(Sys.time(), "%H:%M:%S"), "  ", ...)

# Soma que trata NA como zero, mas devolve NA quando todas as parcelas faltam.
soma_na <- function(...) {
  m <- cbind(...)
  s <- rowSums(m, na.rm = TRUE)
  s[rowSums(!is.na(m)) == 0] <- NA_real_
  s
}

media_pond <- function(x, w) sum(x * w, na.rm = TRUE) / sum(w[!is.na(x)])

# Menor valor cuja participação acumulada no peso alcança p.
quantil_pond <- function(x, w, p = 0.5) {
  ok <- !is.na(x) & !is.na(w)
  x <- x[ok]; w <- w[ok]
  o <- order(x)
  x[o][which(cumsum(w[o]) >= p * sum(w))[1]]
}

# Número no padrão brasileiro para as tabelas em LaTeX.
num_br <- function(x, d = 4) {
  ifelse(is.na(x), "--", formatC(x, format = "f", digits = d, decimal.mark = ","))
}

gravar_csv <- function(df, arquivo) {
  dir.create(dirname(arquivo), recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(df, arquivo, row.names = FALSE, fileEncoding = "UTF-8")
  invisible(arquivo)
}

# Aplica uma especificação (monografia ou corrigida) à configuração.
aplicar_especificacao <- function(config, nome = config$especificacao) {
  if (!nome %in% names(ESPECIFICACOES))
    stop("Especificação desconhecida: ", nome, ". Use ",
         paste(names(ESPECIFICACOES), collapse = " ou "), ".", call. = FALSE)
  config[names(ESPECIFICACOES[[nome]])] <- ESPECIFICACOES[[nome]]
  config <- utils::modifyList(config, REGRAS_POBREZA[[config$regra_pobreza]])
  config$especificacao <- nome
  config
}

# Um TXT cortado no download gera um ano sem parte das UFs, e nada mais avisa.
conferir_cobertura <- function(ano, uf, trimestre) {
  f_uf <- setdiff(as.character(UFS), as.character(uf)); f_tri <- setdiff(1:4, as.integer(trimestre))
  if (length(f_uf) || length(f_tri))
    stop("A base de ", ano, " está incompleta.",
         if (length(f_uf)) paste0(" UFs ausentes: ", paste(f_uf, collapse = ", "), "."),
         if (length(f_tri)) paste0(" Trimestres ausentes: ", paste(f_tri, collapse = ", "), "."),
         " Apague o ZIP, o TXT e o Parquet desse ano, baixe de novo e rode: Rscript construir_bases.R ", ano,
         ". Se a cópia do FTP vier incompleta, use outra versão do arquivo.", call. = FALSE)
}
