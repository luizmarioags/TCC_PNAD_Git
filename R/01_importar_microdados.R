# ETAPA 1. Microdados oficiais (ZIP ou TXT de largura fixa) -> Parquet nominal.
# Nada é deflacionado nem harmonizado aqui: o Parquet guarda as variáveis como
# vêm do IBGE, e as duas especificações partem do mesmo arquivo.

VARS_BASE <- c("Ano", "Trimestre", "UF", "UPA", "Estrato", "V1008", "V1014", "V1022",
               "V1031", "V1032", "V2003", "V2009", "V3001",
               "VD2002", "VD2003", "VD3004", "VD4001", "VD4020")
VARS_RENDA_ATE_2015 <- c("V500111", "V500211", "V500311", "V500411", "V500511", "V500611",
                         "V500711", "V500811", "V500911", "V501011", "V501111", "V501211", "V501311")
VARS_RENDA_APOS_2015 <- paste0("V500", 1:8, "A2")

variaveis_do_ano <- function(ano) {
  c(VARS_BASE, if (ano <= 2015) VARS_RENDA_ATE_2015, if (ano >= 2015) VARS_RENDA_APOS_2015)
}

# Lê o "input" SAS do IBGE e devolve posição, largura e tipo de cada variável.
ler_layout <- function(arquivo) {
  linhas <- readLines(arquivo, warn = FALSE, encoding = "latin1")
  linhas <- iconv(linhas, "latin1", "ASCII", sub = "")
  m <- regmatches(linhas, regexec("^@\\s*([0-9]+)\\s+(\\S+)\\s+(\\$?)\\s*([0-9]+)\\.", linhas))
  m <- do.call(rbind, m[lengths(m) == 5])
  data.frame(variavel = m[, 3], inicio = as.integer(m[, 2]),
             fim = as.integer(m[, 2]) + as.integer(m[, 5]) - 1L,
             tipo = ifelse(m[, 4] == "$", "c", "d"))
}

achar_input <- function(ano, config) {
  padrao <- if (ano <= 2014) "input_PNADC_2012_a_2014_visita1"
            else sprintf("input_PNADC_%d_visita%d", ano, config$visitas[[as.character(ano)]])
  f <- list.files(config$dir_inputs, pattern = paste0("^", padrao), full.names = TRUE)
  if (length(f) != 1) stop("Esperava um único input para ", ano, " em ", config$dir_inputs, call. = FALSE)
  f
}

padrao_microdados <- function(ano, config, extensao)
  sprintf("^PNADC_%d_visita%d.*\\.%s$", ano, config$visitas[[as.character(ano)]], extensao)

# Extrai o ZIP oficial do ano para dados/txt e confere se o TXT saiu inteiro. Havendo
# mais de um ZIP, usa o de data mais recente no nome. Um TXT anterior vai para
# dados/txt/antigos. Devolve NULL se não houver ZIP.
extrair_ano <- function(ano, config) {
  zips <- sort(list.files(config$dir_zip, padrao_microdados(ano, config, "zip"), full.names = TRUE, ignore.case = TRUE))
  if (!length(zips)) return(NULL)
  zip <- zips[length(zips)]
  if (length(zips) > 1) aviso_log(ano, ": há ", length(zips), " ZIPs; usando ", basename(zip))
  itens <- tryCatch(utils::unzip(zip, list = TRUE), error = function(e) NULL, warning = function(w) NULL)
  itens <- itens[grepl("\\.txt$", itens$Name, ignore.case = TRUE), ]
  if (is.null(itens) || nrow(itens) != 1)
    stop(basename(zip), " está corrompido ou não traz um único TXT. Baixe de novo (veja dados/README.md).", call. = FALSE)

  destino <- file.path(config$dir_txt, sub("\\.zip$", ".txt", basename(zip), ignore.case = TRUE))
  atuais <- list.files(config$dir_txt, padrao_microdados(ano, config, "txt"), full.names = TRUE, ignore.case = TRUE)
  if (identical(basename(atuais), basename(destino)) && file.size(destino) == itens$Length) {
    aviso_log(basename(destino), " já extraído")
    return(destino)
  }
  tmp <- file.path(config$dir_txt, "extraindo")
  on.exit(unlink(tmp, recursive = TRUE))
  dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  aviso_log("Extraindo ", basename(zip))
  novo <- tryCatch(utils::unzip(zip, files = itens$Name, exdir = tmp, junkpaths = TRUE), error = function(e) character())
  if (length(novo) != 1 || !isTRUE(file.size(novo) == itens$Length))
    stop("A extração de ", basename(zip), " ficou incompleta. Confira o espaço em disco, baixe de novo ",
         "ou extraia o ZIP à mão para ", config$dir_txt, call. = FALSE)
  if (length(atuais)) {
    antigos <- file.path(config$dir_txt, "antigos")
    dir.create(antigos, showWarnings = FALSE)
    if (!all(file.rename(atuais, file.path(antigos, paste0(format(Sys.time(), "%Y%m%d_%H%M%S_"), basename(atuais))))))
      stop("Não foi possível mover o TXT anterior de ", ano, ". Feche o arquivo e rode de novo.", call. = FALSE)
    aviso_log("O TXT anterior de ", ano, " foi para ", antigos)
  }
  if (!file.rename(novo, destino)) stop("Não foi possível gravar ", destino, call. = FALSE)
  destino
}

# Procura o TXT; se só houver o ZIP oficial, extrai antes.
achar_txt <- function(ano, config) {
  txt <- list.files(config$dir_txt, padrao_microdados(ano, config, "txt"), full.names = TRUE, ignore.case = TRUE)
  if (!length(txt)) txt <- extrair_ano(ano, config)
  if (!length(txt))
    stop("Microdados de ", ano, " não encontrados em dados/txt nem em dados/zip_files. ",
         "Veja dados/README.md.", call. = FALSE)
  if (length(txt) != 1) stop("Esperava um único TXT para ", ano, " em ", config$dir_txt, call. = FALSE)
  txt
}

arquivo_parquet <- function(ano, config) {
  file.path(config$dir_parquet, sprintf("PNADC_%d_A%d.parquet", ano, config$visitas[[as.character(ano)]]))
}

importar_ano <- function(ano, config) {
  layout <- ler_layout(achar_input(ano, config))
  vars <- variaveis_do_ano(ano)
  faltam <- setdiff(vars, layout$variavel)
  if (length(faltam)) stop("Variáveis ausentes no input de ", ano, ": ", paste(faltam, collapse = ", "))
  layout <- layout[match(vars, layout$variavel), ]
  layout <- layout[order(layout$inicio), ]

  # As variáveis de renda vêm vazias ou com pontos quando não se aplicam.
  d <- readr::read_fwf(achar_txt(ano, config),
                       readr::fwf_positions(layout$inicio, layout$fim, layout$variavel),
                       col_types = paste(layout$tipo, collapse = ""),
                       na = c("", "NA", "."), trim_ws = TRUE, progress = FALSE)
  if (!all(d$Ano == as.character(ano))) stop("O TXT de ", ano, " contém outro ano.")
  conferir_cobertura(ano, d$UF, d$Trimestre)
  d$ID_DOMICILIO <- paste0(d$UPA, d$V1008, d$V1014)
  d <- d[order(d$Trimestre, d$UF, d$UPA, d$V1008, d$V1014, d$V2003), ]

  dir.create(config$dir_parquet, recursive = TRUE, showWarnings = FALSE)
  arrow::write_parquet(d, arquivo_parquet(ano, config), compression = "snappy")
  aviso_log(ano, ": ", nrow(d), " pessoas, ", length(unique(d$ID_DOMICILIO)), " domicílios")
  invisible(d)
}
