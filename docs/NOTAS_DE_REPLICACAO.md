# Notas de replicação

O que foi possível confirmar, o que foi reconstruído e onde o código, o texto e os
números publicados não coincidem. Este pacote foi montado a partir dos scripts de
trabalho da monografia. As seções 1 e 3.1 trazem o que já foi conferido com os microdados.

## 1. O que foi testado

| Verificação | Situação |
|---|---|
| Fórmulas de Gini, concentração, variação e focalização (`tests/testes_unitarios.R`) | passa |
| Caminho completo, do TXT aos mapas, com microdados fictícios (`tests/teste_integracao.R`) | passa nas duas especificações |
| Identidades das tabelas publicadas (participações somam 1; G = Σ φC; IF = PI − NPI) | passam |
| Figuras 4.1b, 4.3, 4.6, 4.7 e 4.8 refeitas a partir dos números publicados (`replot.R`) | mesmas séries da monografia |
| Gini e decomposição com os microdados (Tabelas 4.1, A.2 e A.3) | replicam: diferença máxima de 0,0014 no Gini e 0,0009 nas participações |
| Focalização com os microdados (Tabela 4.2) | replica com a linha no percentil 60 (seção 3.6): erro máximo de 0,0007 em *PI* e *NPI* |
| Painel com os microdados (Tabela 4.3) | replica em parte: renda e concentração próximas; IF de −0,036 (publicado: −0,053); controles de educação e jovens diferentes, sem causa identificada |

`outputs/monografia/tabelas/comparacao_com_publicado.csv` lista a diferença para cada
número das Tabelas 4.1, 4.2, 4.3, A.2 e A.3.

## 2. As duas especificações

| Regra | `monografia` (padrão) | `corrigida` |
|---|---|---|
| Rubricas de renda até 2015 | só o código homônimo (`V500111`, `V500511`, `V501211`...) | soma as rubricas equivalentes |
| 4º trimestre de 2015 | renda fora do trabalho fica ausente | lida nas rubricas novas (`V5001A2`...`V5008A2`) |
| Pensionistas e empregados domésticos | entram na soma da renda | excluídos, como diz a Seção 3.1 |
| Brasil no painel | entra como 28ª unidade | só as 27 UFs |
| Linha de pobreza da focalização | percentil 60 da renda sem BF, por ano, sobre pessoas | 60% da mediana da renda total, por ano |
| "Renda per capita sem aposentadorias" | só transferências, sem trabalho | renda total menos aposentadorias |

## 3. Problemas que afetam os números publicados

### 3.1. O 4º trimestre de 2015 perdeu toda a renda fora do trabalho

O questionário mudou no 4º trimestre de 2015. O script de importação só passava a ler
as rubricas novas a partir de 2016. Nas entrevistas de outubro a dezembro de 2015,
Bolsa Família, BPC, aposentadorias e demais fontes ficaram ausentes, e depois zeradas.

As tabelas publicadas mostram o efeito. De 2014 para 2015, a participação do Bolsa
Família cai de 0,0075 para 0,0056 (75% do valor anterior, como se faltasse um
trimestre), a das aposentadorias cai de 0,1564 para 0,1293, e *PI* cai de 0,3290 para
0,2278. Em 2016 as séries voltam.

Consequência: o pico do Gini em 2015 (0,5601), o salto dos erros de exclusão naquele
ano e as variações 2014–2015 e 2015–2016 das Figuras 4.6 e 4.7 vêm dessa falha. Na
especificação `corrigida`, o Gini de 2015 é 0,5309, abaixo do de 2014 (0,5316), e sobe para
0,5471 em 2016. A série oficial do IBGE faz o mesmo caminho: 0,524 em 2015 e 0,537 em 2016. O ano também entra no painel da Tabela 4.3.

### 3.2. Rubricas incompletas de 2012 a 2015

No mesmo período o script usava apenas a rubrica homônima. Ficavam de fora a
previdência do setor público (`V500211`), as doações (`V500711`) e parte dos outros
rendimentos (`V500311`, `V500411` e `V501311`). A partir de 2016 tudo isso está nas
rubricas novas. Por isso as aposentadorias passam de 0,1564 (2014) para 0,1869 (2016) e
pensões e doações, de 0,0063 para 0,0110. Comparações entre 2012–2015 e 2016–2024
misturam mudança real com mudança de definição.

### 3.3. O Brasil entrou no painel como uma UF

A Tabela 4.3 informa 336 observações. São 28 unidades × 12 anos; com 27 UFs seriam 324.
O R² ajustado (0,225) e a estatística F (16,5) publicados só fecham com 28 grupos, e o
script não retira a linha `BR` antes da regressão.

### 3.4. A variável de renda do painel não inclui trabalho

`log_Renda_PC_Sem_Apos` soma Bolsa Família, BPC, outros programas, seguro-desemprego e
pensões/doações. A Seção 3.4 a descreve como renda per capita sem aposentadorias. O
coeficiente de −0,032 refere-se, portanto, à renda de transferências.

### 3.5. Tabela 4.4, texto e Figura 4.14 vêm de contas diferentes

- O texto da p. 48–50 cita valores de robustez de 20,9%, 5,9% e 0%. A Tabela 4.4 traz
  20,18, 8,3 e 1,3, com as duas colunas iguais. Com os coeficientes e erros-padrão da
  Tabela 4.3, o código dá colunas diferentes: cerca de 15% a 16% (efeito nulo) e 5,5% a
  6,8% (insignificância a 5%) para o IF. Os números do texto são compatíveis com a
  segunda coluna.
- Os gráficos da Figura 4.14 partem de coeficientes −0,033, −0,064 e −0,050; a Tabela
  4.3 tem −0,032, −0,053 e −0,039. A figura veio de outra rodada do modelo.

### 3.6. A linha de pobreza não é 60% da mediana

O script de focalização chama `svyarpt(~renda_base, design, quantile = 0.6)`. A função do
`convey` tem dois argumentos: `quantiles` (padrão 0,5) e `percent` (padrão 0,6). O R
completa `quantile` para `quantiles`, e a linha vira 60% do percentil 60. Para 60% da
mediana bastaria `svyarpt(~renda_base, design)`.

Há outra diferença para a Seção 3.3: a linha sai da renda **sem** o Bolsa Família, não da
renda total. Nas duas especificações a linha é calculada em cada ano, como informou o
autor. A função só faz isso se receber o desenho de um ano por vez: com vários anos no
mesmo `pnad_design`, `svyarpt` daria uma linha única.

**O script localizado não reproduz a Tabela 4.2.** Entre 16 regras testadas com
os microdados, a mais próxima da tabela é o próprio percentil 60 da renda sem o Bolsa
Família, sem multiplicar por 0,6, com linha e taxas sobre pessoas. O erro médio
em *PI* é de 0,0002; com a regra do script, é de 0,04. A especificação `monografia` usa,
portanto, o percentil 60: na Tabela 4.2, "pobres" são os 60% de menor renda.

`Rscript conferir_focalizacao.R` calcula 16 combinações de regra e mostra qual fica mais
perto da Tabela 4.2. `run.R` grava `focalizacao_regras.csv` e `painel_alternativas.csv` com
as três regras: a do script, a do texto e a do percentil 60.

### 3.7. O efeito do IF no painel não resiste às correções

| Coeficiente do IF (efeitos fixos) | `monografia`, percentil 60 | `corrigida`, texto | `corrigida`, percentil 60 |
|---|---|---|---|
| Base | −0,036 (p = 0,04) | −0,023 (p = 0,27) | 0,003 (p = 0,92) |
| Sem 2015 | 0,015 (p = 0,49) | −0,022 (p = 0,28) | 0,002 (p = 0,95) |
| Sem 2020 e 2021 | −0,066 (p = 0,09) | −0,094 (p = 0,001) | −0,059 (p = 0,13) |
| Com efeitos de ano | 0,024 (p = 0,31) | 0,044 (p = 0,10) | 0,031 (p = 0,33) |

Na especificação `monografia`, a significância vem só de 2015, ano com a falha da seção 3.1.
Na `corrigida`, o IF só é significativo sem 2020 e 2021, e o sinal se inverte com efeitos de
ano. O coeficiente da renda passa a positivo (0,072) porque a variável inclui o trabalho.

### 3.8. Arquivo de 2015 incompleto

Em dezembro de 2026, o arquivo de 2015 obtido do FTP do IBGE gerou uma base sem 8 das 27 UFs.
Com outra cópia do arquivo, o Gini de 2015 volta a 0,5602 (publicado: 0,5601).
`extrair_microdados.R` confere se o TXT saiu inteiro do ZIP, e `construir_bases.R` e `run.R`
param se faltar alguma UF ou trimestre. Baixe 2015 pelo site (`dados/README.md`).

## 4. O que foi reconstruído

**Focalização.** O script original calcula só as UFs e recebe prontos o objeto
`pnad_design` e as variáveis `recebe_*`, cuja criação não foi localizada. Segundo o autor,
a unidade é o domicílio e a linha é anual. O pacote supõe ainda que o domicílio recebe o
benefício quando algum morador recebe.
Brasil e regiões usam a mesma linha das UFs. Nessas condições,
`tests/testes_unitarios.R` confirma que os resultados são iguais aos do script.

**Unidade do Gini.** O script de extração mais recente agregava uma linha por
domicílio, mas os números publicados foram calculados sobre pessoas. O indício está na
diferença entre `svygini` e Σ φC, que vale (w̄ − 1)/N, em que w̄ é o peso médio ponderado
pela renda. Em 2012 ela é 4,8 × 10⁻⁶, o que implica w̄ ≈ 944 com N de pessoas (peso
médio 441) e w̄ ≈ 293 com N de domicílios, menor que o próprio peso médio. O pacote usa
pessoas.

**Controles.** Calculados sobre pessoas. O script original exigia variáveis
individuais que a extração por domicílio já tinha descartado.

**Mapas do Gini e da participação do Bolsa Família.** O script não foi localizado; as
figuras são geradas por `R/11_mapas.R`.

## 5. Diferenças menores

- As tabelas em `resultados/tabelas/decomposicao_gini_brasil.csv` vêm do arquivo de
  precisão completa que estava no repositório. Em relação à monografia impressa, a maior
  diferença é 0,0023 no coeficiente de concentração de OPS e 0,0002 no Gini.
- O Gini é calculado por fórmula direta. `convey::svygini` usa outra correção de amostra
  finita; a diferença fica na sexta casa no tamanho da PNAD.
- O deflator incluído está a preços de 2025; a monografia usou o de 2024. A troca altera
  o nível das rendas e pode mudar o Gini nas últimas casas, porque o fator varia por UF.
- A importação usa as versões dos microdados disponíveis hoje; o IBGE revisa os pesos.
- O peso é `V1031` (sem calibração populacional), como no código original. O IBGE
  recomenda `V1032` para estimativas de população; troque `peso` em `config/config.R`.
- "Adultos com EF completo" são os que têm o fundamental completo como nível **máximo**
  (`VD3004 = 3`), não os que têm ao menos o fundamental.
- Na Equação 3.10 da monografia, R² parcial aparece como f². O correto é f²/(1 + f²). O
  pacote `sensemakr` usa a expressão correta.
- A nota da Tabela 4.2 chama *PI* e *PE* de "erros de inclusão e exclusão". *PI* é acerto
  (pobres incluídos); os erros são *PE* e *NPI*.
- O texto diz que o efeito concentração do Bolsa Família é sempre negativo e que ele
  puxa a queda recente do Gini. Nos números publicados ele é positivo em 2014–2015,
  2019–2020, 2020–2021 e 2021–2022, e o efeito composição responde por quase toda a
  contribuição do programa em 2021–2023.
