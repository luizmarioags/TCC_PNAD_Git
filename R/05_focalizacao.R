# ETAPA 5. Índice de Focalização (Seção 3.3, Equação 3.7).
#
# ATENÇÃO: RECONSTRUÇÃO. O script que calculava este indicador não estava no
# repositório original: os demais só liam o objeto `focalizacao_uf` já pronto.
# As funções abaixo foram reescritas a partir do texto da monografia:
#   - unidade de análise: domicílio (opção unidade_focalizacao);
#   - pobreza definida pela renda per capita sem o benefício;
#   - linha igual a 60% da mediana nacional da renda domiciliar per capita total,
#     com a mediana calculada sobre pessoas.
# Enquanto não forem comparadas à Tabela 4.2 com os microdados, trate-as como
# uma interpretação do texto, não como o código original.

linha_pobreza <- function(dom, fracao = 0.6) fracao * mediana_pond(dom$pc_total, dom$peso_pessoas)

focalizar <- function(dom, programa, linha, alfa = 0.5) {
  beneficio <- dom[[paste0("pc_", programa)]]
  pobre <- (dom$pc_total - beneficio) < linha
  recebe <- beneficio > 0
  taxa <- function(i) if (any(i)) sum(dom$peso[i & recebe]) / sum(dom$peso[i]) else NA_real_
  PI <- taxa(pobre); NPI <- taxa(!pobre)
  data.frame(PI = PI, PE = 1 - PI, NPI = NPI, NPE = 1 - NPI,
             IF = alfa * (PI - (1 - PI)) + (1 - alfa) * ((1 - NPI) - NPI))
}

focalizar_dominios <- function(dom, config) {
  linha <- linha_pobreza(dom, config$fracao_mediana)
  if (config$unidade_focalizacao == "pessoas") dom$peso <- dom$peso_pessoas
  um <- function(i, nivel, regiao, UF, area = "Total") {
    if (!any(i)) return(NULL)
    cbind(data.frame(Ano = dom$Ano[1], nivel = nivel, regiao = regiao, UF = UF, area = area,
                     programa = config$programa, linha = linha),
          focalizar(dom[i, ], config$programa, linha, config$alfa_if))
  }
  tudo <- rep(TRUE, nrow(dom))
  do.call(rbind, c(
    list(um(tudo, "Brasil", "Brasil", "BR"),
         um(!dom$rural, "Brasil", "Brasil", "BR", "Urbana"),
         um(dom$rural, "Brasil", "Brasil", "BR", "Rural")),
    lapply(unname(REGIOES), function(r) um(dom$regiao == r, "Região", r, NA)),
    lapply(UFS, function(u) um(dom$UF == u, "UF", regiao_da_uf(u), as.character(u)))))
}
