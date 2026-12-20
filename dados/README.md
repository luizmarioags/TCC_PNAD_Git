# Dados

Tudo aqui vem de divulgações públicas do IBGE. Os microdados não ficam no Git.

| Pasta | Conteúdo | No Git? |
|---|---|---|
| `docs/inputs/` | posição das variáveis nos arquivos TXT, um por ano | sim |
| `docs/dics/` | dicionários das variáveis | sim |
| `docs/deflator_PNADC_2025.xls` | deflatores por ano, trimestre e UF, a preços de 2025 | sim |
| `zip_files/` | ZIPs oficiais dos microdados anuais | não |
| `txt/` | TXTs extraídos | não |
| `parquet/` | `PNADC_<ano>_A<visita>.parquet`, gerados por `construir_bases.R` | não |

## Como obter os microdados

1. Abra a página [Downloads | IBGE](https://www.ibge.gov.br/estatisticas/downloads-estatisticas.html?caminho=Trabalho_e_Rendimento/Pesquisa_Nacional_por_Amostra_de_Domicilios_continua/Anual/Microdados/Visita).
2. Entre na pasta da visita e depois em `Dados`. Baixe um ZIP por ano:

   | Anos | Pasta | Arquivo |
   |---|---|---|
   | 2012–2019 e 2022–2024 | `Visita_1/Dados` | `PNADC_<ano>_visita1_<data>.zip` |
   | 2020–2021 | `Visita_5/Dados` | `PNADC_<ano>_visita5_<data>.zip` |

3. Salve todos em `dados/zip_files/`, sem mudar os nomes nem extrair.
4. Extraia e monte as bases:

   ```bash
   Rscript extrair_microdados.R       # ZIP -> TXT, conferindo se saiu inteiro
   Rscript construir_bases.R          # TXT -> Parquet, conferindo UFs e trimestres
   ```

   Para refazer um ano só: `Rscript extrair_microdados.R 2015` e
   `Rscript construir_bases.R 2015`.

`Rscript baixar_microdados.R` tenta baixar os ZIPs sozinho, menos o de 2015: a cópia obtida
por esse caminho em dezembro de 2026 gerou uma base sem 8 UFs. Baixe esse ano pelo site.

Quem já tem os TXTs pode colocá-los direto em `dados/txt/`. Para usar outra pasta,
defina a variável de ambiente `VENDAVAL_DADOS`.
