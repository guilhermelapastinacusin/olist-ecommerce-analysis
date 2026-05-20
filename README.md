# 📊 Projeto E-Commerce Olist — Análise de Dados Completa (Python vs SQL)

Este repositório apresenta um estudo analítico aprofundado sobre o ecossistema de e-commerce da **Olist** (composto por mais de 100 mil pedidos reais no Brasil entre 2016 e 2018).

O projeto demonstra e compara duas abordagens completas de tratamento e modelagem analítica:
1. **Abordagem Python (Pandas + Machine Learning):** Focada em ETL de DataFrames, visualizações estatísticas e modelos preditivos de atrasos de entrega.
2. **Abordagem SQL (T-SQL / SQL Server):** Focada em consultas analíticas complexas, Joins, subconsultas organizadas por CTEs e Funções de Janela (*Window Functions*).

---

## 📂 Estrutura das Pastas

Para manter o repositório organizado e profissional, dividimos o projeto em diretórios especializados:

*   📂 **`python-analysis/`**: Contém o Jupyter Notebook [OLIST.ipynb](./python-analysis/OLIST.ipynb) com o fluxo completo de importação, limpeza, análise exploratória (Seaborn), Teste A/B de Machine Learning e modelagem preditiva avançada (Gradient Boosting vs LightGBM).
*   📂 **`sql-analysis/`**: Contém o script SQL [olist_queries_portfolio.sql](./sql-analysis/olist_queries_portfolio.sql) contendo as queries de alto nível escritas em dialeto T-SQL para Microsoft SQL Server.

---

## 🚨 O Caso de Estudo: A Auditoria de Dados (O Bug de Duplicação por Merge)

Durante a fase inicial de modelagem de dados, foi descoberto um **erro clássico de engenharia de dados** que afeta grande parte das análises juniores encontradas no mercado. 

Ao realizar múltiplos merges sequenciais no Pandas ou `INNER JOINs` diretos em SQL para consolidar as tabelas de `pedidos`, `itens_pedido`, `pagamentos_pedido` e `avaliacoes_pedido` em um único DataFrame/Tabela unificada, ocorre uma **duplicação indesejada de linhas** (relação 1-para-M). Pedidos pagos com múltiplos cartões/vouchers ou com mais de uma avaliação multiplicam o número de registros, duplicando a soma da coluna de preços.

*   **Faturamento com Merge Completo (Errado):** `R$ 14.273.699,65`
*   **Faturamento Real Auditado (Correto):** **`R$ 13.591.643,70`**
*   **Margem de Erro por Duplicação:** **`R$ 682.055,95`** (quase R$ 700 mil inflados artificialmente!).

Tanto a versão em **SQL** quanto a em **Python** foram ajustadas para calcular indicadores financeiros de forma isolada e segura nas tabelas fatos corretas, blindando o projeto contra inflações de faturamento.

---

## 🤖 Evolução do Modelo Preditivo (Machine Learning)

A análise em Python conta com uma versão otimizada da pipeline preditiva de atrasos logísticos:
* **Teste A/B de Modelos:** Comparação direta entre o baseline (`GradientBoostingClassifier`) e o mais robusto `LightGBMClassifier`.
* **Desbalanceamento e Ajuste de Threshold:** Aplicação de `scale_pos_weight` e calibragem do limite de decisão para maximizar a detecção de pedidos com risco real de atraso.
* **Novas Features de Negócio:** Inclusão do preço do produto, valor do frete, estado do cliente e categoria.
* **Resultados e Performance:** Melhoria de **~4.47% na métrica ROC-AUC** em relação ao modelo baseline e um balanço superior de Precision/Recall, criando uma solução aplicável à operação logística real.

---

## 📊 5. Resultados e Métricas das Consultas (Visualização em Tabelas)

Abaixo constam as tabelas com os resultados reais das consultas extraídas diretamente do banco de dados `OlistDb` no SQL Server:

### 1. Faturamento Bruto e Auditoria Financeira
| Indicador | Valor Real (R$) |
| :--- | :---: |
| **Faturamento Bruto de Itens** | **R$ 13.591.643,70** |
| **Custo Total de Frete** | **R$ 2.181.727,29** |
| **Faturamento Total com Frete** | **R$ 15.773.370,99** |

### 2. Volume e Ticket Médio
| Métrica | Resultado |
| :--- | :---: |
| **Total de Pedidos Únicos** | **99.441** |
| **Total de Itens Físicos Vendidos** | **112.650** |
| **Ticket Médio por Pedido** | **R$ 136,68** |

### 3. Distribuição Geográfica de Vendas (Top 5 Estados)
| Estado do Cliente | Volume de Pedidos | Faturamento Total (R$) | Participação na Receita (%) |
| :---: | :---: | :---: | :---: |
| **SP** | 41.746 | R$ 5.202.959,01 | 38,28% |
| **RJ** | 12.852 | R$ 1.824.095,85 | 13,42% |
| **MG** | 11.635 | R$ 1.585.390,73 | 11,66% |
| **RS** | 5.466 | R$ 749.679,20 | 5,52% |
| **PR** | 5.045 | R$ 683.083,76 | 5,03% |

### 4. Meios de Pagamento e Financiamentos
| Meio de Pagamento | Quantidade de Transações | Faturamento Pago (R$) | Parcelamento Médio (Vezes) |
| :--- | :---: | :---: | :---: |
| **Credit Card** | 76.795 | R$ 12.542.912,96 | 3,5x |
| **Boleto** | 19.784 | R$ 2.869.361,27 | 1,0x |
| **Voucher** | 5.775 | R$ 379.436,87 | 1,0x |
| **Debit Card** | 1.529 | R$ 217.975,89 | 1,0x |

### 5. O Impacto Logístico na Satisfação (NPS do Cliente)
| Status da Entrega | Total de Avaliações | Nota Média do Cliente (1 a 5) |
| :---: | :---: | :---: |
| **No Prazo** | 89.605 | **4,134** |
| **Atrasado** | 7.014 | **2,546** |

*Nota-se que a ocorrência de atraso gera uma redução de **1.59 pontos** na avaliação de satisfação do consumidor, comprovando que falhas de prazo são o fator crítico número um de reclamações.*

### 6. Eficiência e Tempo Médio de Entrega por Estado (Sudeste)
| Estado do Cliente | Volume de Entregas | Dias Médios de Entrega Real | Dias Médios de Prazo Estimado |
| :---: | :---: | :---: | :---: |
| **SP** | 40.501 | **8,3 dias** | 15,2 dias |
| **PR** | 4.887 | **11,5 dias** | 20,0 dias |
| **MG** | 11.272 | **11,5 dias** | 22,0 dias |
| **RJ** | 12.377 | **14,8 dias** | 23,8 dias |

### 7. Top 5 Categorias de Produtos Mais Vendidos
| Posição | Categoria de Produto | Quantidade de Itens Vendidos | Faturamento Total (R$) |
| :---: | :--- | :---: | :---: |
| **1º** | Cama, Mesa e Banho | 11.115 | R$ 1.036.988,68 |
| **2º** | Beleza e Saúde | 9.670 | R$ 1.258.681,34 |
| **3º** | Esporte e Lazer | 8.641 | R$ 988.048,97 |
| **4º** | Móveis de Decoração | 8.334 | R$ 729.762,49 |
| **5º** | Informática e Acessórios | 7.827 | R$ 911.954,32 |

---

## 🛠️ Tecnologias Utilizadas
*   **Banco de Dados:** Microsoft SQL Server (T-SQL)
*   **Linguagem de Programação:** Python (Jupyter Notebook)
*   **Bibliotecas Python:** Pandas, Numpy, Matplotlib, Seaborn, Scikit-Learn e LightGBM (Modelagem e Algoritmos de Machine Learning).

---

## 👨‍💻 Autor

Desenvolvido por **Guilherme La Pastina**.  
📧 Contato: [guilhermecusin@hotmail.com](mailto:guilhermecusin@hotmail.com)  
🔗 Conecte-se comigo no [LinkedIn](https://www.linkedin.com/in/guilhermelapastina/) ou acompanhe meu portfólio no [GitHub](https://github.com/guilhermelapastinacusin).
