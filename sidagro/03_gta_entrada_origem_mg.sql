-- =============================================================================
-- 03 - GTAs emitidas em MG com destino a propriedade de MG (bovinos)
--
-- Substitui no pipeline:
--   data/raw/01_gta/gtas_entrada_origem_qualquer_MG_destino_prop_MG_<data>.csv  (sep=";")
--
-- Colunas usadas por src/risk_processing.py:
--   dt_emissao_gta, cod_produtor_origem, cod_produtor_destino,
--   cod_propriedade_destino, qtd
--
-- JANELA DE GTA: ajuste :data_inicio / :data_fim (o pipeline não filtra datas;
-- usa tudo o que vier no arquivo).
--
-- A CONFIRMAR:
--   * quais st_gta contam como movimentação efetiva (abaixo: exclui canceladas e só gravadas)
--   * se qtd deve descontar qt_animais_estorno
--   * id_local_destino aponta para tb_pessoa; a propriedade é ligada pela
--     pessoa jurídica (tb_propriedade.id_pessoa_juridica = tb_pessoa.id_pessoa)
-- =============================================================================

WITH especie_bovina AS (
    SELECT id_especie FROM client.tb_especie WHERE nm_especie ILIKE 'bovin%'   -- TODO
),

qtd_gta AS (
    SELECT
        eg.id_gta,
        SUM(eg.qt_animais - COALESCE(eg.qt_animais_estorno, 0)) AS qtd
    FROM client.tb_estratificacao_gta eg
    GROUP BY eg.id_gta
)

SELECT
    g.id_gta,
    g.nr_gta,
    g.nr_serie,
    g.dt_emissao_gta,
    g.st_gta,
    po.cd_produtor              AS cod_produtor_origem,
    pd.cd_produtor              AS cod_produtor_destino,
    prop_o.cd_propriedade       AS cod_propriedade_origem,
    prop_d.cd_propriedade       AS cod_propriedade_destino,
    mo.cd_municipio             AS cod_municipio_origem,
    md.cd_municipio             AS cod_municipio_destino,
    fin.nm_tipo_finalidade_gta  AS finalidade,
    q.qtd
FROM client.tb_gta g
JOIN qtd_gta q                         ON q.id_gta = g.id_gta
-- destino precisa ser propriedade (exclui abatedouro, evento etc.)
JOIN client.tb_propriedade prop_d      ON prop_d.id_pessoa_juridica = g.id_local_destino
LEFT JOIN client.tb_propriedade prop_o ON prop_o.id_pessoa_juridica = g.id_local_origem
LEFT JOIN client.tb_produtor po        ON po.id_produtor = g.id_produtor_origem
LEFT JOIN client.tb_produtor pd        ON pd.id_produtor = g.id_produtor_destino
LEFT JOIN core.tb_municipio mo         ON mo.id_municipio = g.id_municipio_origem
LEFT JOIN core.tb_municipio md         ON md.id_municipio = g.id_municipio_destino
LEFT JOIN client.tb_tipo_finalidade_gta fin ON fin.id_tipo_finalidade_gta = g.id_tipo_finalidade_gta
WHERE g.id_especie IN (SELECT id_especie FROM especie_bovina)
  AND g.in_destino_dentro_estado = 'S'                      -- TODO: confirmar valor
  AND g.st_gta NOT IN ('C', 'H', 'K', 'G', 'D')             -- TODO: canceladas e só gravadas
  AND g.dt_emissao_gta >= DATE '2025-12-01'                 -- :data_inicio  (JANELA)
  AND g.dt_emissao_gta <  DATE '2026-12-01';                -- :data_fim     (JANELA)
