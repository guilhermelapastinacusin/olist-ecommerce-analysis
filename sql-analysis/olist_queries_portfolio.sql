USE OlistDb;
GO
-- CONSULTA 1: FATURAMENTO BRUTO REAL & AUDITORIA DE DUPLICAÇÃO

-- OBJETIVO: Calcular a receita bruta real gerada apenas pela venda de mercadorias.
-- Lógica: Somamos o valor unitário de cada item direto da tabela fato de itens.
-- NOTA TÉCNICA: Não realizamos JOIN com as tabelas de pagamentos ou avaliações aqui.
-- Fazer isso duplicaria linhas de pedidos que possuem múltiplos meios de pagamento,
-- gerando um faturamento inflado incorreto (erro clássico de merges/joins).
SELECT 
    ROUND(SUM(preco), 2) AS faturamento_bruto_real,
    ROUND(SUM(frete), 2) AS custo_frete_total,
    ROUND(SUM(preco + frete), 2) AS receita_total_com_frete
FROM itens_pedido;

-- LÓGICA DE NEGÓCIO: Este indicador representa a saúde financeira básica do e-commerce.
-- O faturamento bruto real deve ser de R$ 13.591.643,70. Se fizéssemos joins incorretos,
-- o valor saltaria para R$ 14.273.699,65 devido a registros duplicados.
-- ====================================================================================

-- CONSULTA 2: VOLUME DE PEDIDOS & TICKET MÉDIO REAL POR CLIENTE
-- OBJETIVO: Mapear a quantidade de transações únicas de compra e o ticket médio real.
-- Lógica: Dividimos a soma real de preços pela contagem distinta de IDs de pedidos.

SELECT 
    COUNT(DISTINCT id_pedido) AS total_pedidos_unicos,
    COUNT(id_item) AS total_itens_vendidos,
    ROUND(SUM(preco) / COUNT(DISTINCT id_pedido), 2) AS ticket_medio_real
FROM itens_pedido;

-- LÓGICA DE NEGÓCIO: O ticket médio real de R$ 136,68 indica o gasto médio por transação.
-- Saber que a relação itens/pedido é próxima a 1.13 indica que a maioria dos clientes 
-- compra apenas um produto por vez, abrindo oportunidade para estratégias de cross-selling.

-- ====================================================================================
-- CONSULTA 3: GEOGRAFIA DE VENDAS - CONCENTRAÇÃO DE RECEITA POR ESTADO
-- OBJETIVO: Identificar a representatividade de faturamento por estado do cliente.
-- Lógica: Realizamos JOIN entre as tabelas 'itens_pedido', 'pedidos' e 'clientes'.
-- Agrupamos por estado do cliente e usamos uma Window Function para calcular a
-- participação percentual de cada estado sobre a receita total nacional.

WITH faturamento_por_estado AS (
    SELECT 
        c.estado_cliente,
        SUM(i.preco) AS faturamento_estado,
        COUNT(DISTINCT p.id_pedido) AS volume_pedidos
    FROM itens_pedido i
    INNER JOIN pedidos p ON i.id_pedido = p.id_pedido
    INNER JOIN clientes c ON p.id_cliente = c.id_cliente
    GROUP BY c.estado_cliente
)
SELECT 
    estado_cliente,
    volume_pedidos,
    ROUND(faturamento_estado, 2) AS faturamento_estado_real,
    -- Window function que divide o faturamento do estado pela soma total da coluna de faturamento
    ROUND((faturamento_estado / SUM(faturamento_estado) OVER()) * 100, 2) AS participacao_percentual
FROM faturamento_por_estado
ORDER BY faturamento_estado_real DESC;

-- LÓGICA DE NEGÓCIO: São Paulo (SP) concentra 38,28% de todo o faturamento da empresa,
-- seguido pelo Rio de Janeiro (RJ) com 13,42%. Isso prova que mais de 50% de toda a
-- operação de e-commerce é direcionada a apenas dois estados, facilitando decisões logísticas.

-- ====================================================================================
-- CONSULTA 4: MÉTODOS DE PAGAMENTO E PARCELAMENTOS
-- OBJETIVO: Analisar a preferência do consumidor brasileiro por tipo de pagamento.
-- Lógica: Agrupamos os pagamentos por 'tipo_pagamento', calculando volumetria, valor e
-- a média de parcelas de financiamento escolhidas.


SELECT 
    tipo_pagamento,
    COUNT(id_pedido) AS quantidade_transacoes,
    ROUND(SUM(valor_pagamento), 2) AS total_faturamento_pago,
    ROUND(AVG(CAST(parcelas AS FLOAT)), 1) AS media_parcelamento
FROM pagamentos_pedido
GROUP BY tipo_pagamento
ORDER BY quantidade_transacoes DESC;

-- LÓGICA DE NEGÓCIO: O cartão de crédito domina com mais de 73 mil transações e tem uma
-- média de parcelamento de 3,5x. O boleto bancário é o segundo meio mais comum, 
-- indicando a necessidade de dar foco a formas instantâneas de pagamento (como o Pix).

-- ====================================================================================
-- CONSULTA 5: A CRISE LOGÍSTICA - IMPACTO DO ATRASO NA SATISFAÇÃO (NPS)
-- OBJETIVO: Comprovar com dados a queda da nota do cliente quando a entrega atrasa.
-- Lógica: Criamos uma CTE para classificar cada pedido como "No Prazo" ou "Atrasado" 
-- utilizando a diferença de dias (DATEDIFF) entre a entrega real e a prevista.
-- Depois, cruzamos com a tabela de avaliações para tirar a nota média por status.

WITH status_logistico_pedidos AS (
    SELECT 
        id_pedido,
        data_entrega_cliente,
        data_prevista_entrega,
        -- DATEDIFF calcula a diferença de dias no SQL Server (se maior que zero, atrasou)
        CASE 
            WHEN DATEDIFF(day, data_prevista_entrega, data_entrega_cliente) > 0 THEN 'Atrasado'
            ELSE 'No Prazo'
        END AS status_entrega
    FROM pedidos
    -- Filtramos apenas registros válidos com datas preenchidas
    WHERE data_entrega_cliente IS NOT NULL 
      AND data_prevista_entrega IS NOT NULL
)
SELECT 
    sl.status_entrega,
    COUNT(DISTINCT a.id_avaliacao) AS total_avaliacoes,
    ROUND(AVG(CAST(a.nota AS FLOAT)), 3) AS nota_media_satisfacao
FROM avaliacoes_pedido a
INNER JOIN status_logistico_pedidos sl ON a.id_pedido = sl.id_pedido
GROUP BY sl.status_entrega;

-- LÓGICA DE NEGÓCIO: O resultado é avassalador. Pedidos entregues 'No Prazo' possuem
-- uma excelente média de avaliação de 4,13. Quando há atraso, a satisfação despenca
-- para 2,54. Esse diagnóstico comprova que falhas logísticas destroem o NPS do e-commerce.
-- ====================================================================================

-- CONSULTA 6: EFICIÊNCIA DE PRAZO - TEMPO DE ENTREGA EM DIAS POR ESTADO (SUDESTE)
-- OBJETIVO: Calcular a eficiência real de dias de frete para estados vizinhos.
-- Lógica: Calculamos a média da diferença de dias entre a data de compra e a data de
-- entrega real na casa do cliente para os estados da Região Sudeste.


SELECT 
    c.estado_cliente,
    COUNT(DISTINCT p.id_pedido) AS total_pedidos_entregues,
    -- Calcula a média de dias reais desde a compra até a entrega do pedido
    AVG(DATEDIFF(day, pd.data_compra, pd.data_entrega_cliente)) AS dias_medios_entrega_real,
    -- Calcula a média de dias que a plataforma prometeu de prazo estimado ao cliente
    AVG(DATEDIFF(day, pd.data_compra, pd.data_prevista_entrega)) AS dias_medios_prazo_estimado
FROM clientes c
INNER JOIN pedidos pd ON c.id_cliente = pd.id_cliente
INNER JOIN pedidos p ON c.id_cliente = p.id_cliente
WHERE pd.data_entrega_cliente IS NOT NULL
  AND c.estado_cliente IN ('SP', 'RJ', 'MG', 'ES')
GROUP BY c.estado_cliente
ORDER BY dias_medios_entrega_real ASC;

-- LÓGICA DE NEGÓCIO: Esta query ajuda o gestor de supply chain a avaliar se o tempo
-- prometido de entrega ao cliente está de acordo com a realidade das transportadoras.
-- Estados vizinhos como SP têm entregas muito rápidas (média de 8 dias) comparado a RJ e MG.
-- ====================================================================================


-- CONSULTA 7: TOP 10 CATEGORIAS DE PRODUTOS MAIS VENDIDAS
-- OBJETIVO: Identificar o mix de categorias mais forte em vendas.
-- Lógica: Realizamos JOIN entre itens de pedidos e produtos, agregando faturamento e
-- quantidade e cruzando com o mapeamento em português de categorias.

SELECT 
    pr.categoria,
    COUNT(i.id_item) AS quantidade_itens_vendidos,
    ROUND(SUM(i.preco), 2) AS faturamento_categoria_real
FROM itens_pedido i
INNER JOIN produtos pr ON i.id_produto = pr.id_produto
WHERE pr.categoria IS NOT NULL
GROUP BY pr.categoria
ORDER BY quantidade_itens_vendidos DESC
OFFSET 0 ROWS FETCH NEXT 10 ROWS ONLY; -- Sintaxe ANSI/T-SQL equivalente a LIMIT 10

-- LÓGICA DE NEGÓCIO: 'Cama, mesa e banho' e 'Beleza e saúde' lideram a quantidade
-- de produtos vendidos, representando os principais motores de fluxo da plataforma.
