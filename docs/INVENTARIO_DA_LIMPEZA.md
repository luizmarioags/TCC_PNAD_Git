# Inventário da limpeza

O repositório original tinha 390 arquivos. Esta tabela mostra para onde foi
cada script aproveitado e o que foi retirado.

## Scripts aproveitados

| Original (`Scripts/`) | Agora |
|---|---|
| `obtendo_objetos_caminhos.R`, `unzip_files.R`, `move_files.R` | `config/config.R`, `R/01_importar_microdados.R` |
| `read_pnad_data_to_parquet.R` (parte anual) | `R/01_importar_microdados.R`, `R/02_preparar_domicilios.R` |
| `dados_extract_deflacionado.R`, `teste_dados_extract_collect.R` | `R/02_preparar_domicilios.R` |
| `Gini_Decomp_Hoffman_Region.R`, `decomp_gini_hofmann.R`, `gini.R` | `R/03_decomposicao_gini.R`, `R/06_controles.R` |
| `decomp_gini_hofmann.R` (variação), `processar_uf.R` | `R/04_variacao_gini.R` |
| `calcula_curva_conc_inc.R`, `calcula_curva_concentracao.R` | `R/03_decomposicao_gini.R` |
| script de focalização, localizado depois (`tests/referencia/focalizacao_original.R`) | `R/05_focalizacao.R` |
| `modelos_econometricos_final.R`, `hausmann_2.R` | `R/07_painel.R` |
| `sensitive_analysis.R` | `R/08_sensibilidade.R` |
| `tabela_gini.R`, `tabela_stargazer_2.R`, `foc_table.R` | `R/09_tabelas.R` |
| `grafico_gini.R`, `graficos_delta_gini.R`, `graficos_foc_tst.R` | `R/10_figuras.R`, `R/11_mapas.R` |

## Retirados

- **Análises que não estão na monografia:** taxas de participação, desocupação e
  ocupação; decis e faixas de renda; razões de renda; curvas de incidência; estudo de
  evento; modelos em log, *pooling* e *two-ways*; mapas de variação do Gini e dos efeitos;
  PNAD antiga; PNAD Contínua trimestral.
- **Rascunhos:** pastas `Backup/` e `temp/`, arquivos `test_*`, `teste_*`, `*_rascunho*`,
  `graph_test.R`, `modelo_teste.R`, `prepare_plot_test.R`, `pontos_espacaod-tes.R`.
- **Versões repetidas:** `hausmann.R`, `tabela_stargazer_.R`, `tabelas_teste.R`,
  `graficos_regiao.R`, `decomp_regional_gini.R`, `vargini.R` e versões em inglês.
- **Figuras e tabelas soltas:** `figs/`, `Plots/`, `Mapas_Variacao/`, `figs_bf/`,
  `graphs/`, `graficos/`, `images/`, que incluíam saídas de outros projetos (salários na
  Rais, mobilidade). As 20 figuras da monografia estão em `resultados/figuras/`.
- **Caminhos pessoais:** todos os endereços absolutos do computador de trabalho.
