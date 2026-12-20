# SCRIPT ORIGINAL da focalização, guardado só como referência dos testes.
# O pacote usa R/05_focalizacao.R, que dá os mesmos números sem depender de
# `survey`. Única mudança: a chamada final, que usava o objeto `pnad_design`, saiu.
# Exige survey, convey, dplyr e tidyr carregados.
calcular_focalizacao_multiplos <- function(design, beneficios, alpha = 0.5) {

  resultados_lista <- list()

  for (benef in beneficios) {

    # Verifica se a variável de benefício existe no design
    if (!(benef %in% names(design$variables))) {
      warning(paste("Variável de benefício não encontrada no design:", benef))
      next
    }

    # Atualiza o design com a variável de benefício e renda_base já existente
    design_temp <- update(
      design,
      beneficio = get(benef),
      renda_base = renda_total_efe_pc_anual_sem_bf
    )

    # Subset com casos válidos de renda
    design_valid <- subset(design_temp, !is.na(renda_base))

    # Calcula o limiar de pobreza relativa (60% da mediana)
    limiar <- as.numeric(svyarpt(~renda_base, design_valid, quantile = 0.6, na.rm = TRUE))

    # Atualiza o design com a dummy de pobreza relativa
    design_temp <- update(
      design_temp,
      pobre_rel = ifelse(!is.na(renda_base) & renda_base < limiar, 1, 0)
    )

    # Subset com casos válidos para pobreza e benefício
    design_final <- subset(design_temp, !is.na(pobre_rel) & !is.na(beneficio))

    # Cálculo da proporção de beneficiários por pobre/não pobre, UF, região e ano
    resultado <- svyby(
      ~beneficio,
      ~pobre_rel + UF + regiao + Ano,
      design_final,
      svymean,
      na.rm = TRUE
    ) %>%
      mutate(programa = benef)

    # Reestruturação para cálculo do índice de focalização
    focalizacao <- resultado %>%
      pivot_wider(
        id_cols = c(programa, Ano, regiao, UF),
        names_from = pobre_rel,
        values_from = beneficio,
        names_prefix = "pobre_",
        values_fill = NA
      ) %>%
      mutate(
        PI = pobre_1,
        PE = 1 - pobre_1,
        NPI = pobre_0,
        NPE = 1 - pobre_0,
        IF = ifelse(
          is.na(PI) | is.na(PE) | is.na(NPI) | is.na(NPE),
          NA,
          alpha * (PI - PE) + (1 - alpha) * (NPE - NPI)
        )
      ) %>%
      select(programa, Ano, regiao, UF, PI, PE, NPI, NPE, IF)

    resultados_lista[[benef]] <- focalizacao
  }

  # Junta os resultados de todos os programas
  resultado_final <- bind_rows(resultados_lista)
  return(resultado_final)
}
