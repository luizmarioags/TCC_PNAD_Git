# ETAPA 5. Índice de Focalização (Seção 3.3, Equação 3.7).
#
# É pobre quem tem renda per capita sem o Bolsa Família abaixo da linha do ano,
# qualquer que seja o programa avaliado. Três regras para a linha:
#
#   percentil_60     percentil 60 da renda sem o Bolsa Família, sobre pessoas. É a que
#                    reproduz a Tabela 4.2 (Rscript conferir_focalizacao.R). Usada na
#                    especificação "monografia".
#   texto            60% da mediana da renda total, sobre domicílios (Seção 3.3). Usada
#                    na especificação "corrigida".
#   script_original  60% do percentil 60, sobre domicílios: o que faz o script localizado
#                    (tests/referencia/focalizacao_original.R), por chamar
#                    svyarpt(..., quantile = 0.6). Não reproduz a Tabela 4.2.
REGRAS_POBREZA <- list(
  script_original = list(linha_fracao = 0.6, linha_quantil = 0.6, linha_renda = "sem_bf", unidade_focalizacao = "domicilios"),
  texto           = list(linha_fracao = 0.6, linha_quantil = 0.5, linha_renda = "total",  unidade_focalizacao = "domicilios"),
  percentil_60    = list(linha_fracao = 1,   linha_quantil = 0.6, linha_renda = "sem_bf", unidade_focalizacao = "pessoas"))

renda_sem_bf <- function(dom) dom$pc_total - dom$pc_bf

linha_pobreza <- function(dom, config) {
  x <- switch(config$linha_renda, sem_bf = renda_sem_bf(dom), total = dom$pc_total,
              stop("linha_renda deve ser 'sem_bf' ou 'total'."))
  w <- if (config$unidade_focalizacao == "pessoas") dom$peso_pessoas else dom$peso
  config$linha_fracao * quantil_pond(x, w, config$linha_quantil)
}

# Para cada domicílio, a linha de pobreza do seu ano.
linhas_por_domicilio <- function(dom, config) {
  por_ano <- vapply(split(seq_len(nrow(dom)), dom$Ano), function(i) linha_pobreza(dom[i, ], config), 0)
  unname(por_ano[as.character(dom$Ano)])
}

focalizar <- function(pobre, recebe, peso, alfa = 0.5) {
  taxa <- function(i) if (any(i)) sum(peso[i & recebe]) / sum(peso[i]) else NA_real_
  PI <- taxa(pobre); NPI <- taxa(!pobre)
  data.frame(PI = PI, PE = 1 - PI, NPI = NPI, NPE = 1 - NPI,
             IF = alfa * (PI - (1 - PI)) + (1 - alfa) * ((1 - NPI) - NPI))
}

# Brasil (total, urbano e rural), regiões e UFs, para cada ano e programa.
# `dom` pode reunir vários anos.
focalizar_dominios <- function(dom, config, programas = config$programa) {
  linha <- linhas_por_domicilio(dom, config)
  pobre <- renda_sem_bf(dom) < linha
  peso <- if (config$unidade_focalizacao == "pessoas") dom$peso_pessoas else dom$peso
  um <- function(i, prog, nivel, regiao, UF, area = "Total") {
    if (!length(i)) return(NULL)
    cbind(data.frame(Ano = dom$Ano[i[1]], nivel = nivel, regiao = regiao, UF = UF, area = area,
                     programa = prog, linha = linha[i[1]]),
          focalizar(pobre[i], dom[[paste0("pc_", prog)]][i] > 0, peso[i], config$alfa_if))
  }
  r <- do.call(rbind, unlist(lapply(programas, function(prog)
    lapply(split(seq_len(nrow(dom)), dom$Ano), function(i) do.call(rbind, c(
      list(um(i, prog, "Brasil", "Brasil", "BR"),
           um(i[!dom$rural[i]], prog, "Brasil", "Brasil", "BR", "Urbana"),
           um(i[dom$rural[i]], prog, "Brasil", "Brasil", "BR", "Rural")),
      lapply(unname(REGIOES), function(g) um(i[dom$regiao[i] == g], prog, "Região", g, NA)),
      lapply(UFS, function(u) um(i[dom$UF[i] == u], prog, "UF", regiao_da_uf(u), as.character(u))))))),
    recursive = FALSE))
  rownames(r) <- NULL
  r
}

focalizar_regras <- function(dom, config) do.call(rbind, lapply(names(REGRAS_POBREZA), function(r)
  cbind(regra = r, focalizar_dominios(dom, utils::modifyList(config, REGRAS_POBREZA[[r]])))))

# Compara PI e NPI do Brasil com a Tabela 4.2 sob todas as combinações de regra.
comparar_regras_focalizacao <- function(dom, publicado, config) {
  g <- expand.grid(linha_fracao = c(0.6, 1), linha_quantil = c(0.6, 0.5),
                   linha_renda = c("sem_bf", "total"), unidade = c("domicilios", "pessoas"),
                   stringsAsFactors = FALSE)
  anos <- sort(unique(dom$Ano))
  pub <- publicado[match(anos, publicado$Ano), ]
  recebe <- dom$pc_bf > 0
  erros <- lapply(seq_len(nrow(g)), function(k) {
    cfg <- config
    cfg[c("linha_fracao", "linha_quantil", "linha_renda")] <- g[k, 1:3]
    cfg$unidade_focalizacao <- g$unidade[k]
    pobre <- renda_sem_bf(dom) < linhas_por_domicilio(dom, cfg)
    peso <- if (g$unidade[k] == "pessoas") dom$peso_pessoas else dom$peso
    f <- do.call(rbind, lapply(anos, function(a) { i <- dom$Ano == a; focalizar(pobre[i], recebe[i], peso[i]) }))
    data.frame(erro_medio_PI = mean(abs(f$PI - pub$PI)), erro_medio_NPI = mean(abs(f$NPI - pub$NPI)),
               erro_maximo = max(abs(c(f$PI - pub$PI, f$NPI - pub$NPI))))
  })
  r <- cbind(g, do.call(rbind, erros))
  r <- r[order(r$erro_medio_PI + r$erro_medio_NPI), ]
  rownames(r) <- NULL
  r
}
