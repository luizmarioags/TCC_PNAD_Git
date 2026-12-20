# Encadeia as etapas 2 a 11 para uma especificação.

ler_domicilios <- function(ano, deflator, config) {
  arq <- arquivo_parquet(ano, config)
  if (!file.exists(arq)) stop("Falta ", basename(arq), ". Rode antes: Rscript construir_bases.R ", ano, call. = FALSE)
  bruto <- arrow::read_parquet(arq)
  conferir_cobertura(ano, bruto$UF, bruto$Trimestre)
  p <- preparar_pessoas(bruto, ano, deflator, config); rm(bruto)
  dom <- agregar_domicilios(p)
  aviso_log(ano, ": ", nrow(dom), " domicílios")
  list(pessoas = p, dom = dom)
}

processar_ano <- function(ano, deflator, config) {
  d <- ler_domicilios(ano, deflator, config)
  list(dec = decompor_dominios(d$dom), controles = controles_dominios(d$pessoas, d$dom),
       dom = d$dom[c("Ano", "UF", "regiao", "rural", "peso", "peso_pessoas", "pc_total", paste0("pc_", FONTES))])
}

executar <- function(config, saida) {
  tab <- file.path(saida, "tabelas"); fig <- file.path(saida, "figuras")
  deflator <- ler_deflator(config$deflator)
  anos <- lapply(config$anos, function(a) { r <- processar_ano(a, deflator, config); gc(); r })
  junta <- function(x) { r <- do.call(rbind, lapply(anos, `[[`, x)); rownames(r) <- NULL; r }
  dec <- junta("dec"); controles <- junta("controles"); dom <- junta("dom"); rm(anos)
  foc_prog <- focalizar_dominios(dom, config, union(config$programa, config$programas_focalizacao))
  foc <- foc_prog[foc_prog$programa == config$programa, ]
  foc_regras <- focalizar_regras(dom, config)
  curvas <- curvas_concentracao(dom); rm(dom)

  gravar_csv(dec, file.path(tab, "decomposicao_gini.csv"))
  gravar_csv(foc, file.path(tab, "focalizacao.csv"))
  gravar_csv(foc_prog, file.path(tab, "focalizacao_programas.csv"))
  gravar_csv(foc_regras, file.path(tab, "focalizacao_regras.csv"))
  gravar_csv(controles, file.path(tab, "controles.csv"))
  gravar_csv(curvas, file.path(tab, "curvas_concentracao.csv"))

  dec_br <- dec[dec$nivel == "Brasil", ]
  foc_br <- foc[foc$nivel == "Brasil" & foc$area == "Total", ]
  var <- variacao_gini(dec_br)
  if (!is.null(var)) gravar_csv(var, file.path(tab, "variacao_gini_brasil.csv"))
  tabelas_nacionais(dec_br, foc_br, tab)
  figuras_nacionais(dec_br, foc_br, fig, config)
  figura_gini_regioes(dec, fig, config)
  figura_curvas(curvas, fig, config)
  figura_erros_regioes(foc, fig, config)
  if (config$fazer_mapas) gerar_mapas(dec, foc, file.path(saida, "mapas"), config)

  if (!all(config$anos_painel %in% config$anos)) {
    aviso_log("Painel não estimado: exige todos os anos de ", min(config$anos_painel), " a ", max(config$anos_painel), ".")
    return(invisible(NULL))
  }
  painel <- montar_painel(dec, foc, controles, config)
  gravar_csv(painel, file.path(tab, "painel_uf.csv"))
  est <- estimar_painel(painel)
  coefs <- coeficientes_painel(est); ajuste <- ajuste_painel(est)
  sens <- analisar_sensibilidade(est)
  gravar_csv(coefs, file.path(tab, "painel_coeficientes.csv"))
  gravar_csv(ajuste, file.path(tab, "painel_ajuste.csv"))
  gravar_csv(alternativas_painel(dec, foc_regras, controles, config), file.path(tab, "painel_alternativas.csv"))
  gravar_csv(sens$rv, file.path(tab, "valores_robustez.csv"))
  tabela_painel(coefs, ajuste, file.path(tab, "tabela_4_3.tex"))
  tabela_robustez(sens$rv, file.path(tab, "tabela_4_4.tex"))
  figura_diagnostico(est, fig, config)
  figura_sensibilidade(sens, fig, config)
  comparar_publicado(dec_br, foc_br, coefs, config, tab)
  writeLines(utils::capture.output(utils::sessionInfo()), file.path(saida, "sessionInfo.txt"))
  invisible(list(dec = dec, foc = foc, foc_regras = foc_regras, painel = painel, est = est, sens = sens))
}

# Diferença entre o que acabou de ser calculado e o que saiu na monografia.
comparar_publicado <- function(dec_br, foc_br, coefs, config, dir) {
  ler <- function(x) utils::read.csv(file.path(config$dir_publicado, "tabelas", x), encoding = "UTF-8")
  une <- function(novo, pub, chaves, cols, tabela) do.call(rbind, lapply(cols, function(v) {
    m <- merge(novo[c(chaves, v)], pub[c(chaves, v)], by = chaves, suffixes = c("_novo", "_pub"))
    data.frame(Tabela = tabela, Item = do.call(paste, m[chaves]), Medida = v,
               Calculado = m[[paste0(v, "_novo")]], Publicado = m[[paste0(v, "_pub")]])
  }))
  r <- rbind(
    une(dec_br, ler("decomposicao_gini_brasil.csv"), c("Ano", "Fonte"), c("Share", "Coef_Concentracao", "Gini_Total"), "4.1/A.2/A.3"),
    une(foc_br, ler("focalizacao_brasil.csv"), "Ano", c("PI", "NPI", "IF"), "4.2"),
    une(coefs, ler("painel_coeficientes.csv"), c("Modelo", "Variavel"), c("Coeficiente", "Erro_Padrao"), "4.3"))
  r$Diferenca <- r$Calculado - r$Publicado
  gravar_csv(r, file.path(dir, "comparacao_com_publicado.csv"))
  aviso_log("Maior diferença absoluta para a monografia: ",
            paste(tapply(abs(r$Diferenca), r$Tabela, function(x) num_br(max(x, na.rm = TRUE))),
                  names(table(r$Tabela)), sep = " na Tabela ", collapse = "; "))
  invisible(r)
}
