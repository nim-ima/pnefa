-- =============================================================================
-- 06 - Estabelecimentos de eventos agropecuários (leilões, feiras, exposições)
--
-- Substitui no pipeline:
--   data/raw/05_eventos/ESTABELECIMENTOS_EVENTOS_2025.csv
--   armazem/eventos.sql (estava vazio)
--
-- Colunas usadas por src/risk_processing.py:
--   LATITUDE, LONGITUDE, n_eventos_realizados, n_gta
--   (filtro de alto risco = percentil 75 de n_eventos_realizados e n_gta)
--
-- n_gta = GTAs (bovinos) cujo destino é o estabelecimento, na mesma janela.
-- A CONFIRMAR: se n_gta deve contar entradas, saídas ou ambas.
-- =============================================================================

WITH especie_bovina AS (
    SELECT id_especie FROM db_dlsidagro_staging.client_tb_especie WHERE nm_especie ILIKE 'bovin%'   -- TODO
),

eventos AS (
    SELECT id_estabelecimento_evento, COUNT(*) AS n_eventos_realizados
    FROM db_dlsidagro_staging.client_tb_evento_agropecuario
    WHERE dt_inicio_evento >= DATE '2025-12-01'             -- :data_inicio
      AND dt_inicio_evento <  DATE '2026-12-01'             -- :data_fim
    GROUP BY id_estabelecimento_evento
),

gtas AS (
    SELECT g.id_local_destino AS id_pessoa, COUNT(*) AS n_gta
    FROM db_dlsidagro_staging.client_tb_gta g
    WHERE g.id_especie IN (SELECT id_especie FROM especie_bovina)
      AND g.st_gta NOT IN ('C', 'H', 'K', 'G', 'D')         -- TODO
      AND g.dt_emissao_gta >= DATE '2025-12-01'
      AND g.dt_emissao_gta <  DATE '2026-12-01'
    GROUP BY g.id_local_destino
)

SELECT
    ee.id_estabelecimento_evento,
    ee.cd_estabelecimento_evento   AS codigo_estabelecimento,
    pe.nm_pessoa                   AS nome_estabelecimento,
    tipo.ds_estab_evento_tipo      AS tipo_estabelecimento,
    mun.cd_municipio               AS codigo_do_municipio,
    mun.ds_municipio               AS municipio,
    ee.qt_capacidade_bovideos,
    cg.nr_latitude                 AS "LATITUDE",
    cg.nr_longitude                AS "LONGITUDE",
    COALESCE(ev.n_eventos_realizados, 0) AS n_eventos_realizados,
    COALESCE(gt.n_gta, 0)                AS n_gta
FROM db_dlsidagro_staging.client_tb_estabelecimento_evento ee
LEFT JOIN db_dlsidagro_staging.client_tb_estab_evento_tipo tipo ON tipo.id_estab_evento_tipo = ee.id_estab_evento_tipo
LEFT JOIN db_dlsidagro_staging.client_tb_pessoa_juridica pj     ON pj.id_pessoa_juridica = ee.id_pessoa_juridica
LEFT JOIN db_dlsidagro_staging.client_tb_pessoa pe              ON pe.id_pessoa = pj.id_pessoa_juridica
LEFT JOIN db_dlsidagro_staging.core_tb_municipio mun            ON mun.id_municipio = pe.id_municipio
LEFT JOIN db_dlsidagro_staging.client_tb_coordenada_geografica cg ON cg.id_coordenada_geografica = pj.id_coordenada_geografica
LEFT JOIN eventos ev ON ev.id_estabelecimento_evento = ee.id_estabelecimento_evento
LEFT JOIN gtas gt    ON gt.id_pessoa = ee.id_pessoa_juridica;
