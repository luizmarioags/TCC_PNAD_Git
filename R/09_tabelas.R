# ETAPA 9. Tabelas da monografia em CSV e LaTeX (pacotes booktabs e caption).

gravar_tex <- function(corpo, arquivo, titulo, rotulo, colunas, cabecalho, nota = NULL) {
  dir.create(dirname(arquivo), recursive = TRUE, showWarnings = FALSE)
  linhas <- c("\\begin{table}[htb]", "  \\centering",
              paste0("  \\caption{", titulo, "}"), paste0("  \\label{", rotulo, "}"),
              paste0("  \\begin{tabular}{", colunas, "}"), "    \\toprule",
              paste0("    ", paste(cabecalho, collapse = " & "), " \\\\"), "    \\midrule",
              paste0("    ", corpo), "    \\bottomrule", "  \\end{tabular}",
              "  \\caption*{Fonte: Elaboração própria com base na PNAD Contínua.}",
              if (!is.null(nota)) paste0("  \\caption*{\\textit{Nota:} ", nota, "}"), "\\end{table}")
  writeLines(enc2utf8(linhas), arquivo, useBytes = TRUE)
  invisible(arquivo)
}

linhas_tex <- function(df) paste(apply(df, 1, paste, collapse = " & "), "\\\\")

# Tabelas 4.1, A.2 e A.3
tabela_decomposicao <- function(dec_br, anos, arquivo, rotulo) {
  d <- dec_br[dec_br$Ano %in% anos, ]
  if (!nrow(d)) return(invisible(NULL))
  t <- data.frame(d$Ano, SIGLAS[d$Fonte], num_br(d$Share), num_br(d$Coef_Concentracao),
                  num_br(d$Contribuicao), num_br(d$Gini_Total), num_br(d$Contribuicao_Rel, 2),
                  num_br(d$Progressividade))
  gravar_tex(linhas_tex(t), arquivo,
             sprintf("Decomposição do Índice de Gini -- Brasil (%d a %d)", min(d$Ano), max(d$Ano)),
             rotulo, "llrrrrrr",
             c("Ano", "Fonte", "$\\phi_h$", "$C_h$", "Contrib. abs.", "Gini total",
               "Contrib. rel. (\\%)", "$\\pi_h$"))
}

# Tabela 4.2
tabela_focalizacao <- function(foc_br, arquivo) {
  t <- data.frame(foc_br$Ano, lapply(foc_br[c("PI", "PE", "NPI", "NPE", "IF")], num_br))
  gravar_tex(linhas_tex(t), arquivo, "Indicadores de focalização do Bolsa Família -- Brasil",
             "tab:focalizacao", "lrrrrr", c("Ano", "$PI$", "$PE$", "$NPI$", "$NPE$", "$IF$"),
             paste("$PI$ e $PE$ são as proporções de domicílios pobres incluídos e excluídos;",
                   "$NPI$ e $NPE$, as de não pobres incluídos e excluídos."))
}

# Tabela 4.3
tabela_painel <- function(coefs, ajuste, arquivo) {
  estrela <- function(p) ifelse(p < .01, "***", ifelse(p < .05, "**", ifelse(p < .1, "*", "")))
  corpo <- unlist(lapply(c(REGRESSORES, "(Intercept)"), function(v) {
    x <- lapply(c("FE", "RE"), function(m) coefs[coefs$Modelo == m & coefs$Variavel == v, ])
    cel <- vapply(x, function(l) if (nrow(l)) sprintf("$%s^{%s}$", num_br(l$Coeficiente, 3), estrela(l$p_valor)) else "", "")
    ep <- vapply(x, function(l) if (nrow(l)) sprintf("(%s)", num_br(l$Erro_Padrao, 3)) else "", "")
    c(paste(ROTULOS_REG[[v]], "&", cel[1], "&", cel[2], "\\\\"), paste("&", ep[1], "&", ep[2], "\\\\"))
  }))
  linha <- function(nome, x, d) paste(nome, "&", num_br(x[1], d), "&", num_br(x[2], d), "\\\\")
  corpo <- c(corpo, "\\midrule", linha("Observações", ajuste$N, 0), linha("UFs (grupos)", ajuste$UFs, 0),
             linha("$R^2$", ajuste$R2, 3), linha("$R^2$ ajustado", ajuste$R2_Ajustado, 3),
             linha("Estatística F", ajuste$Estatistica_F, 3))
  gravar_tex(corpo, arquivo, "Modelos de efeitos fixos (FE) e aleatórios (RE)", "tab:painel", "lrr",
             c("Variável", "FE", "RE"),
             sprintf("Erros-padrão robustos e agrupados por UF entre parênteses. Hausman: $\\chi^2(%d)=%s$, $p=%s$. * $p<0{,}1$; ** $p<0{,}05$; *** $p<0{,}01$.",
                     as.integer(ajuste$Hausman_gl[1]), num_br(ajuste$Hausman_chi2[1], 2), num_br(ajuste$Hausman_p[1])))
}

# Tabela 4.4
tabela_robustez <- function(rv, arquivo) {
  t <- data.frame(ROTULOS_REG[rv$Variavel], num_br(rv$RV_efeito_nulo, 2), num_br(rv$RV_insignificancia_5pct, 2))
  gravar_tex(linhas_tex(t), arquivo, "Valores de robustez (RV)", "tab:rv", "lrr",
             c("Variável", "RV para efeito nulo (\\%)", "RV para $p>0{,}05$ (\\%)"))
}

# Tabelas que dependem apenas das séries nacionais.
tabelas_nacionais <- function(dec_br, foc_br, dir) {
  tabela_decomposicao(dec_br, 2022:2024, file.path(dir, "tabela_4_1.tex"), "tab:decomposicao")
  tabela_decomposicao(dec_br, 2012:2016, file.path(dir, "tabela_A_2.tex"), "tab:decomposicao_a2")
  tabela_decomposicao(dec_br, 2017:2021, file.path(dir, "tabela_A_3.tex"), "tab:decomposicao_a3")
  if (!is.null(foc_br)) tabela_focalizacao(foc_br, file.path(dir, "tabela_4_2.tex"))
}
