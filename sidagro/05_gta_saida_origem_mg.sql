-- =============================================================================
-- 05 - GTAs de SAÍDA de propriedades de MG (qualquer destino, bovinos)
--
-- Substitui no pipeline:
--   data/raw/01_gta/gtas_saida_origem_prop_MG_destino_qualquer_<data>.csv  (sep=";")
--
-- Observação: run_risks.py carrega este arquivo mas NÃO o usa no cálculo
-- ("_ = load_gtas_saida_..."). Só é exigido porque a leitura falha se ele não existir.
-- =============================================================================

WITH especie_bovina AS (
    SELECT id_especie FROM client.tb_especie WHERE nm_especie ILIKE 'bovin%'   -- TODO
),

qtd_gta AS (
    SELECT id_gta, SUM(qt_animais - COALESCE(qt_animais_estorno, 0)) AS qtd
    FROM client.tb_estratificacao_gta
    GROUP BY id_gta
)

SELECT
    g.id_gta,
    g.nr_gta,
    g.dt_emissao_gta,
    g.st_gta,
    po.cd_produtor          AS cod_produtor_origem,
    pd.cd_produtor          AS cod_produtor_destino,
    prop_o.cd_propriedade   AS cod_propriedade_origem,
    g.in_destino_dentro_estado,
    q.qtd
FROM client.tb_gta g
JOIN qtd_gta q                    ON q.id_gta = g.id_gta
JOIN client.tb_propriedade prop_o ON prop_o.id_pessoa_juridica = g.id_local_origem
LEFT JOIN client.tb_produtor po   ON po.id_produtor = g.id_produtor_origem
LEFT JOIN client.tb_produtor pd   ON pd.id_produtor = g.id_produtor_destino
WHERE g.id_especie IN (SELECT id_especie FROM especie_bovina)
  AND g.st_gta NOT IN ('C', 'H', 'K', 'G', 'D')             -- TODO
  AND g.dt_emissao_gta >= DATE '2025-12-01'                 -- :data_inicio  (JANELA)
  AND g.dt_emissao_gta <  DATE '2026-12-01';                -- :data_fim     (JANELA)
