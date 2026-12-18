# ETAPA 4. Variação do Gini entre dois anos (Equações 3.4 a 3.6):
#   dG = soma de [(C_medio - G_medio) * d_phi  +  phi_medio * d_C]
#                  efeito composição              efeito concentração

variacao_par <- function(a, b) {
  b <- b[match(a$Fonte, b$Fonte), ]
  zero <- function(x) ifelse(is.na(x), 0, x)   # fonte ausente no domínio não contribui
  ca <- zero(a$Coef_Concentracao); cb <- zero(b$Coef_Concentracao)
  g <- (a$Gini_Total + b$Gini_Total) / 2
  r <- data.frame(Ano1 = a$Ano, Ano2 = b$Ano, Fonte = a$Fonte,
                  Efeito_Composicao = ((ca + cb) / 2 - g) * (b$Share - a$Share),
                  Efeito_Concentracao = (a$Share + b$Share) / 2 * (cb - ca))
  r$Efeito_Total <- r$Efeito_Composicao + r$Efeito_Concentracao
  tot <- r[1, ]
  tot$Fonte <- "TOTAL"
  tot[4:6] <- colSums(r[4:6])
  r <- rbind(r, tot)
  r$Delta_Gini <- b$Gini_Total[1] - a$Gini_Total[1]
  r
}

# Pares de anos consecutivos para um único domínio (por exemplo, Brasil).
variacao_gini <- function(dec) {
  anos <- sort(unique(dec$Ano))
  if (length(anos) < 2) return(NULL)
  r <- do.call(rbind, Map(function(i, j) variacao_par(dec[dec$Ano == i, ], dec[dec$Ano == j, ]),
                          anos[-length(anos)], anos[-1]))
  rownames(r) <- NULL
  r
}
