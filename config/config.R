# CONFIGURAÇÃO ÚNICA. Altere caminhos, anos e especificação apenas aqui (ou por
# variáveis de ambiente). Nenhum script usa setwd() nem caminho absoluto.
#
#   VENDAVAL_DADOS      pasta de dados (padrão: <repositório>/dados)
#   VENDAVAL_DEFLATOR   arquivo do deflator (padrão: docs/deflator_PNADC_2025.xls)
#   VENDAVAL_MALHA      malha das UFs em .gpkg/.rds/.geojson (padrão: pacote geobr)

.repo <- if (exists("repo", inherits = TRUE)) get("repo", inherits = TRUE) else getwd()
.dados <- Sys.getenv("VENDAVAL_DADOS", unset = file.path(.repo, "dados"))

# As duas especificações do pacote. A diferença entre elas está explicada em
# docs/NOTAS_DE_REPLICACAO.md.
#
#   monografia  reproduz as regras dos scripts que geraram os números publicados
#   corrigida   segue o texto do Capítulo 3 e corrige os erros de código encontrados
ESPECIFICACOES <- list(
  monografia = list(
    harmonizacao          = "monografia",       # até 2015, só o código antigo V50xx11
    excluir_nao_moradores = FALSE,              # pensionistas e empregados domésticos
    brasil_no_painel      = TRUE,               # "BR" entra como 28ª unidade
    renda_painel          = "transferencias",   # log da renda de transferências
    linha_quantil         = 0.6,                # 60% do percentil 60 (script original)
    linha_renda           = "sem_bf"            # renda que define a linha
  ),
  corrigida = list(
    harmonizacao          = "corrigida",        # soma as rubricas e trata o 4º tri/2015
    excluir_nao_moradores = TRUE,
    brasil_no_painel      = FALSE,              # só as 27 UFs
    renda_painel          = "total_sem_aposentadorias",
    linha_quantil         = 0.5,                # 60% da mediana (Seção 3.3)
    linha_renda           = "total"
  )
)

config <- list(
  especificacao = "monografia",
  anos          = 2012:2024,                    # decomposição e focalização
  anos_painel   = 2012:2023,                    # regressões (336 = 28 x 12)
  visitas       = setNames(ifelse(2012:2024 %in% 2020:2021, 5L, 1L), 2012:2024),
  peso          = "V1031",                      # peso usado na monografia
  alfa_if       = 0.5,                          # Equação 3.7
  unidade_focalizacao = "domicilios",           # vale para a linha e as taxas; ou "pessoas"
  linha_fracao  = 0.6,                          # o quantil da linha está nas especificações
  ano_mapa      = 2023L,                        # mapas isolados do Capítulo 4
  programa      = "bf",                         # programa das tabelas, figuras e painel
  programas_focalizacao = c("bf", "bpc", "ops", "aposentadorias"),
  fazer_mapas   = TRUE,
  formatos      = c("pdf", "png"),
  dpi           = 300L,
  testar_antes  = TRUE,
  dir_zip       = file.path(.dados, "zip_files"),
  dir_txt       = file.path(.dados, "txt"),
  dir_parquet   = file.path(.dados, "parquet"),
  dir_inputs    = file.path(.repo, "dados", "docs", "inputs"),
  deflator      = Sys.getenv("VENDAVAL_DEFLATOR",
                             unset = file.path(.repo, "dados", "docs", "deflator_PNADC_2025.xls")),
  malha         = Sys.getenv("VENDAVAL_MALHA", unset = ""),
  dir_saida     = file.path(.repo, "outputs"),
  dir_publicado = file.path(.repo, "resultados")
)
