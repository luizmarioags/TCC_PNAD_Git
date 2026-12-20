# Dinheiro na Mão é Vendaval? — PNAD Contínua 2012–2024

Pacote de replicação da monografia **"Dinheiro na Mão é Vendaval? Desigualdade,
Focalização e o Poder Distributivo dos Programas Sociais"** (Luiz Mario Andrade Gomes da
Silva; orientador Reinaldo Crispiniano Garcia; coorientador Carlos Alberto Ramos; UnB,
Departamento de Engenharia de Produção, 2025).

O trabalho mede quanto o **Bolsa Família** e as demais fontes de renda contribuem para a
desigualdade no Brasil. Decompõe o **índice de Gini** por fontes de renda, calcula um
**Índice de Focalização** do programa e estima um **painel de UFs** que relaciona o Gini
à focalização, à progressividade do benefício e à renda.

> **Resultado central:** o Gini da renda domiciliar per capita caiu de 0,555 em 2012 para
> 0,512 em 2024. O Bolsa Família é a fonte mais progressiva em todos os anos, embora não
> passe de 2,2% da renda total. No painel, cada 0,1 ponto a mais no Índice de Focalização
> está associado a um Gini 0,005 menor (coeficiente −0,053; erro-padrão 0,017).
> Com os dados corrigidos, essa associação não é significativa (−0,023; erro-padrão 0,021).

> **Antes de usar os números de 2012 a 2015:** a revisão do código encontrou uma falha na
> leitura das rendas do 4º trimestre de 2015 e rubricas incompletas de 2012 a 2015. O pico
> do Gini em 2015 decorre, ao menos em parte, dessa falha. O pacote reproduz a regra
> original e oferece uma versão corrigida. Veja
> [`docs/NOTAS_DE_REPLICACAO.md`](docs/NOTAS_DE_REPLICACAO.md).

---

## Sumário

- [Estrutura do repositório](#estrutura-do-repositório)
- [Metodologia](#metodologia)
  - [Base de dados](#1-base-de-dados)
  - [Renda domiciliar per capita e suas fontes](#2-renda-domiciliar-per-capita-e-suas-fontes)
  - [Decomposição do índice de Gini](#3-decomposição-do-índice-de-gini)
  - [Variação do Gini entre dois anos](#4-variação-do-gini-entre-dois-anos)
  - [Índice de Focalização](#5-índice-de-focalização)
  - [Modelo em painel](#6-modelo-em-painel)
  - [Sensibilidade a variáveis omitidas](#7-sensibilidade-a-variáveis-omitidas)
- [Como reproduzir](#como-reproduzir)
- [Correspondência entre código e monografia](#correspondência-entre-código-e-monografia)
- [Resultados incluídos](#resultados-incluídos)
- [Limitações](#limitações)
- [Citação](#citação)
- [Licença](#licença)

---

## Estrutura do repositório

```text
TCC_PNAD_Git/
├── instalar_pacotes.R      # Dependências (nenhum outro script instala nada)
├── baixar_microdados.R     # Etapa 0: download opcional dos ZIPs do IBGE
├── extrair_microdados.R    # Etapa 0: extrai e confere os ZIPs baixados
├── construir_bases.R       # Etapa 1: ZIP/TXT -> um Parquet por ano
├── run.R                   # Etapas 2 a 11: tabelas, figuras, mapas e painel
├── conferir_focalizacao.R  # Qual linha de pobreza reproduz a Tabela 4.2
├── replot.R                # Refaz tabelas e figuras nacionais sem microdados
├── config/config.R         # Caminhos, anos e especificações
├── R/
│   ├── 00_utilitarios.R           # Constantes e funções de apoio
│   ├── 01_importar_microdados.R   # Leitura dos TXTs do IBGE
│   ├── 02_preparar_domicilios.R   # Harmonização, deflação e renda per capita
│   ├── 03_decomposicao_gini.R     # Gini, concentração e progressividade
│   ├── 04_variacao_gini.R         # Efeitos composição e concentração
│   ├── 05_focalizacao.R           # PI, PE, NPI, NPE e IF
│   ├── 06_controles.R             # Controles demográficos e educacionais
│   ├── 07_painel.R                # Efeitos fixos, aleatórios e Hausman
│   ├── 08_sensibilidade.R         # Cinelli e Hazlett (2020)
│   ├── 09_tabelas.R               # Tabelas em LaTeX
│   ├── 10_figuras.R               # Figuras
│   ├── 11_mapas.R                 # Mapas por UF
│   └── 12_executar.R              # Encadeia as etapas
├── tests/                  # Testes das fórmulas e teste de ponta a ponta
├── dados/                  # Inputs, dicionários e deflator do IBGE
├── docs/                   # Notas de replicação e inventário da limpeza
├── resultados/             # Números e figuras publicados na monografia
└── outputs/                # Saídas de novas execuções (fora do Git)
```

---

## Metodologia

Resumo do Capítulo 3 da monografia, com as variáveis e regras usadas no código.

### 1. Base de dados

Microdados anuais por visita da PNAD Contínua (IBGE), de 2012 a 2024.

| Período | Visita |
|---|---|
| 2012–2019 | 1ª |
| 2020–2021 | 5ª |
| 2022–2024 | 1ª |

A 5ª visita substitui a 1ª nos anos em que a pandemia prejudicou a coleta. As rendas são
deflacionadas pelo fator oficial `CO2e`, por ano, trimestre e UF. O peso é `V1031`.

### 2. Renda domiciliar per capita e suas fontes

A renda do domicílio $`d`$ é a soma de nove fontes (Equação 3.1), dividida pelo número de
moradores (`VD2003`):

```math
x_d = \frac{1}{n_d}\sum_{h=1}^{9} y_{hd}
```

| Sigla | Fonte | Até o 3º tri/2015 | Desde o 4º tri/2015 |
|---|---|---|---|
| TRAB | Trabalho (efetivo, todos os trabalhos) | `VD4020` | `VD4020` |
| BF | Bolsa Família | `V501011` | `V5002A2` |
| BPC | Benefício de Prestação Continuada | `V500911` | `V5001A2` |
| OPS | Outros programas sociais | `V501111` | `V5003A2` |
| APOS | Aposentadorias e pensões | `V500111`, `V500211` | `V5004A2` |
| SDE | Seguro-desemprego | `V500811` | `V5005A2` |
| PDO | Pensões alimentícias e doações | `V500511`, `V500711` | `V5006A2` |
| ALUG | Aluguel e arrendamento | `V500611` | `V5007A2` |
| OR | Outros rendimentos | `V500311`, `V500411`, `V501211`, `V501311` | `V5008A2` |

A especificação `monografia` usa só o primeiro código de cada fonte até 2015 (em OR,
`V501211`) e não lê as rubricas novas no 4º trimestre de 2015. A `corrigida` segue a
tabela.

### 3. Decomposição do índice de Gini

O Gini é a soma das participações $`\phi_h`$ de cada fonte na renda, ponderadas pelos
coeficientes de concentração $`C_h`$ (Equação 3.2):

```math
G = \sum_{h=1}^{k} \phi_h C_h,
\qquad
\phi_h = \frac{\mu_h}{\mu}
```

Com as pessoas ordenadas pela renda domiciliar per capita e $`p_i`$ a população acumulada:

```math
C_h = \sum_i (p_i + p_{i-1})\,\frac{w_i y_{hi}}{\sum_j w_j y_{hj}} - 1
```

A progressividade é a distância entre o Gini e a concentração da fonte (Equação 3.3).
Valores positivos indicam que a fonte reduz a desigualdade:

```math
\pi_h = G - C_h
```

A decomposição é feita para o Brasil, as cinco regiões e as 27 UFs.

### 4. Variação do Gini entre dois anos

A mudança no Gini se divide em efeito composição e efeito concentração (Equações 3.4 a
3.6). Barras indicam a média dos dois anos:

```math
\Delta G = \sum_{h=1}^{k}
\Big[
\underbrace{(\bar{C}_h - \bar{G})\,\Delta\phi_h}_{\text{composição}}
+ \underbrace{\bar{\phi}_h\,\Delta C_h}_{\text{concentração}}
\Big]
```

### 5. Índice de Focalização

Um domicílio é pobre quando sua renda per capita **sem o benefício** fica abaixo de 60%
da mediana da renda domiciliar per capita. O índice combina acertos e erros (Equação 3.7):

```math
IF = \alpha\,(PI - PE) + (1-\alpha)\,(NPE - NPI), \qquad \alpha = 0{,}5
```

| Sigla | Proporção de domicílios |
|---|---|
| PI | pobres incluídos no programa |
| PE | pobres excluídos (erro tipo II) |
| NPI | não pobres incluídos (erro tipo I) |
| NPE | não pobres excluídos |

Como $`PE = 1 - PI`$ e $`NPE = 1 - NPI`$, com $`\alpha = 0{,}5`$ o índice se reduz a
$`PI - NPI`$.

> A Tabela 4.2 usa outra linha: o próprio **percentil 60** da renda sem o benefício, ou
> seja, são pobres os 60% de menor renda. A especificação `monografia` segue a tabela; a
> `corrigida`, o texto. Veja a seção 3.6 das [notas](docs/NOTAS_DE_REPLICACAO.md).

### 6. Modelo em painel

Para a UF $`i`$ no ano $`t`$ (Equação 3.9):

```math
G_{it} = \beta_1 IF_{it} + \beta_2 C^{BF}_{it} + \beta_3 \log(RPCA_{it})
+ \boldsymbol{\theta}'\mathbf{Z}_{it} + \gamma_i + \varepsilon_{it}
```

$`C^{BF}`$ é a concentração do Bolsa Família e $`RPCA`$, a renda per capita sem
aposentadorias. $`\mathbf{Z}`$ reúne a razão PEA/PIA, as proporções de jovens (15 a 24
anos) e adultos (25 a 64) e, entre os adultos, as de ensino fundamental completo e
analfabetos. O painel cobre 2012 a 2023, com efeitos fixos (FE) e aleatórios (RE), teste
de Hausman e erros-padrão robustos agrupados por UF.

### 7. Sensibilidade a variáveis omitidas

O valor de robustez de Cinelli e Hazlett (2020) diz que parcela da variância residual do
tratamento e do resultado um fator omitido teria de explicar para anular o coeficiente
(Equações 3.10 e 3.11):

```math
f = \frac{|t|}{\sqrt{gl}},
\qquad
RV = \frac{1}{2}\left(\sqrt{f^4 + 4f^2} - f^2\right)
```

---

## Como reproduzir

### Requisitos

- R 4.1 ou mais recente.
- Cerca de 35 GB livres para os TXTs e Parquets.
- Internet na primeira execução, para os microdados e a malha das UFs.

### Sem microdados

Refaz as Tabelas 4.1, 4.2, A.2 e A.3 e as Figuras 4.1b, 4.3, 4.6, 4.7 e 4.8 a partir dos
números publicados:

```bash
Rscript instalar_pacotes.R
Rscript replot.R
```

### Com microdados

```bash
Rscript instalar_pacotes.R                 # uma única vez
# baixe os ZIPs do IBGE para dados/zip_files/; o passo a passo está em dados/README.md
Rscript extrair_microdados.R               # ZIP -> TXT
Rscript construir_bases.R                  # TXT -> Parquet
Rscript run.R                              # regras da monografia
Rscript run.R --especificacao=corrigida    # regras corrigidas
```

Os três últimos scripts aceitam anos, como em `Rscript run.R 2022 2023`. O painel só é
estimado com todos os anos de 2012 a 2023.

Cada execução grava tabelas (CSV e LaTeX), figuras e mapas em
`outputs/<especificacao>/`. O arquivo `tabelas/comparacao_com_publicado.csv` mostra a
diferença entre cada número calculado e o publicado.

### As duas especificações

| Regra | `monografia` (padrão) | `corrigida` |
|---|---|---|
| Rubricas de renda até 2015 | incompletas | completas |
| 4º trimestre de 2015 | sem renda fora do trabalho | com as rubricas novas |
| Pensionistas e empregados domésticos | incluídos | excluídos |
| Linha de pobreza da focalização | percentil 60 da renda sem BF, por ano | 60% da mediana da renda total, por ano |
| Brasil como unidade do painel | sim (336 observações) | não (324) |
| Renda do painel | transferências, sem aposentadorias | renda total, sem aposentadorias |

### Testes

```bash
Rscript tests/testes_unitarios.R     # fórmulas e identidades (segundos)
Rscript tests/teste_integracao.R     # pacote inteiro com microdados fictícios
```

`run.R` executa os testes unitários antes de começar.

### Configuração

Tudo fica em `config/config.R`. Os caminhos também podem vir das variáveis de ambiente
`VENDAVAL_DADOS`, `VENDAVAL_DEFLATOR` e `VENDAVAL_MALHA`. Nenhum script usa `setwd()` ou
caminho absoluto.

---

## Correspondência entre código e monografia

| Resultado | Seção | Código | Saída |
|---|---|---|---|
| Renda domiciliar per capita | 3.1, Eq. 3.1 | `R/02_preparar_domicilios.R` | — |
| Tabelas 4.1, A.2 e A.3 | 3.2, Eq. 3.2–3.3 | `R/03_decomposicao_gini.R` | `tabela_4_1.tex`, `tabela_A_2.tex`, `tabela_A_3.tex` |
| Tabela 4.2 | 3.3, Eq. 3.7 | `R/05_focalizacao.R` | `tabela_4_2.tex` |
| Tabela 4.3 | 3.4, Eq. 3.8–3.9 | `R/06_controles.R`, `R/07_painel.R` | `tabela_4_3.tex` |
| Tabela 4.4 | 3.4, Eq. 3.10–3.13 | `R/08_sensibilidade.R` | `tabela_4_4.tex` |
| Figuras 4.1, 4.3 e 4.4 | 4.1 | `R/03_decomposicao_gini.R`, `R/10_figuras.R` | `figura_4_1*`, `figura_4_3*`, `figura_4_4` |
| Figuras 4.6 e 4.7 | 3.2, Eq. 3.4–3.6 | `R/04_variacao_gini.R`, `R/10_figuras.R` | `figura_4_6*`, `figura_4_7` |
| Figuras 4.8 e 4.9 | 4.2 | `R/05_focalizacao.R`, `R/10_figuras.R` | `figura_4_8`, `figura_4_9*` |
| Figuras 4.2, 4.5, 4.10–4.12 e B.1–B.6 | Cap. 4 e Anexo B | `R/11_mapas.R` | `mapas/` |
| Figura 4.13 | 4.3 | `R/10_figuras.R` | `figura_4_13` |
| Figura 4.14 | 4.3 | `R/08_sensibilidade.R`, `R/10_figuras.R` | `figura_4_14*` |

A Tabela 3.1 (variáveis) e a Tabela A.1 (revisão de literatura) não são geradas por código.

---

## Resultados incluídos

`resultados/` guarda os números das tabelas em CSV e as 20 figuras da monografia em PNG.
O conteúdo de cada arquivo está em [`resultados/README.md`](resultados/README.md).

| Ano | Gini | Participação do BF na renda | Progressividade do BF | IF |
|---|---|---|---|---|
| 2012 | 0,5551 | 0,77% | 1,107 | 0,335 |
| 2019 | 0,5529 | 0,55% | 1,198 | 0,281 |
| 2021 | 0,5510 | 0,38% | 1,172 | 0,161 |
| 2022 | 0,5309 | 1,53% | 1,031 | 0,314 |
| 2023 | 0,5257 | 2,15% | 1,033 | 0,341 |
| 2024 | 0,5120 | 2,01% | 1,036 | 0,333 |

---

## Limitações

- **A Tabela 4.3 replica só em parte** (seção 1 das notas). O Gini, a decomposição e a
  focalização replicam.
- **O efeito do IF depende da amostra** e perde a significância nos dados corrigidos (seção
  3.7 das notas).
- **A linha de pobreza da Tabela 4.2 difere da descrita no texto** (seção 3.6 das notas).
- **O painel mede associações.** Os efeitos fixos não eliminam fatores que mudam no tempo
  dentro de cada UF, e o modelo não inclui efeitos de ano.
- **O IF e a concentração vêm da mesma pesquisa que o Gini**, o que pode gerar correlação
  por construção.
- **A PNAD Contínua subestima rendas altas e recebimento de benefícios.** Não há correção
  com registros administrativos.
- **2020 e 2021 usam a 5ª visita**, e o Auxílio Emergencial aparece em OPS. A queda do
  Bolsa Família nesses anos reflete, em grande parte, a troca entre os dois programas.

As divergências entre código, texto e tabelas estão em
[`docs/NOTAS_DE_REPLICACAO.md`](docs/NOTAS_DE_REPLICACAO.md). O que saiu do repositório
original está em [`docs/INVENTARIO_DA_LIMPEZA.md`](docs/INVENTARIO_DA_LIMPEZA.md).

---

## Citação

**SILVA, Luiz Mario Andrade Gomes da.** Dinheiro na Mão é Vendaval? Desigualdade,
Focalização e o Poder Distributivo dos Programas Sociais. Projeto de Graduação
(Engenharia de Produção) — Universidade de Brasília, Brasília, 2025. Orientador:
Reinaldo Crispiniano Garcia. Coorientador: Carlos Alberto Ramos.

```bibtex
@monograph{silva2025vendaval,
  author      = {Silva, Luiz Mario Andrade Gomes da},
  title       = {Dinheiro na Mão é Vendaval? Desigualdade, Focalização e o Poder
                 Distributivo dos Programas Sociais},
  year        = {2025},
  address     = {Brasília},
  institution = {Universidade de Brasília},
  type        = {Projeto de Graduação em Engenharia de Produção},
  note        = {Orientador: Reinaldo Crispiniano Garcia. Coorientador: Carlos Alberto Ramos}
}
```

### Referências metodológicas

- LERMAN, R. I.; YITZHAKI, S. Income inequality effects by income source. *The Review of
  Economics and Statistics*, 1985.
- HOFFMANN, R. Transferências de renda e a redução da desigualdade no Brasil e cinco
  regiões entre 1997 e 2004. *Econômica*, 2006.
- CINELLI, C.; HAZLETT, C. Making sense of sensitivity: extending omitted variable bias.
  *Journal of the Royal Statistical Society: Series B*, 2020.

### Fonte dos dados

INSTITUTO BRASILEIRO DE GEOGRAFIA E ESTATÍSTICA (IBGE). **Pesquisa Nacional por Amostra de
Domicílios Contínua**. Microdados anuais por visita. <https://www.ibge.gov.br/>

---

## Licença

Código sob a licença [GPL-3.0](LICENSE). Os arquivos de `dados/docs/` são do IBGE.
