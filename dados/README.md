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

```bash
Rscript baixar_microdados.R
```

Ou baixe à mão, para `dados/zip_files/`, os arquivos de
<https://ftp.ibge.gov.br/Trabalho_e_Rendimento/Pesquisa_Nacional_por_Amostra_de_Domicilios_continua/Anual/Microdados/Visita/>:

| Anos | Visita | Arquivo |
|---|---|---|
| 2012–2019 e 2022–2024 | 1ª | `PNADC_<ano>_visita1_<data>.zip` |
| 2020–2021 | 5ª | `PNADC_<ano>_visita5_<data>.zip` |

Quem já tem os TXTs pode colocá-los direto em `dados/txt/`. Para usar outra pasta,
defina a variável de ambiente `VENDAVAL_DADOS`.
