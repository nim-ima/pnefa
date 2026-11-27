-- =============================================================================
-- 01 - Propriedades e explorações bovinas (SIDAGRO / probd_sda)
--
-- Substitui no pipeline:
--   data/raw/Extracao_*_Dados_Exploracao_Pecuaria.json
--   data/raw/PROPRIEDADES_IMA_COM_COORDENADAS_DENTRO_MG.csv
--   armazem/aftosa_propriedade_exploracao.sql + armazem/geometria.sql
--
-- Granularidade: 1 linha por exploração bovina.
-- (run_preprocess.py escolhe a maior exploração por propriedade e soma o total.)
-- =============================================================================

WITH especie_bovina AS (
    SELECT id_especie
    FROM db_dlsidagro_staging.client_tb_especie
    WHERE id_especie = 1
),

saldo_exploracao AS (
    -- Saldo atual de animais por exploração = soma das faixas etárias de todos os núcleos ativos
    SELECT
        n.id_exploracao,
        SUM(en.qt_animais_existentes) AS quantidade_de_bovinos
    FROM db_dlsidagro_staging.client_tb_nucleo n
    JOIN db_dlsidagro_staging.client_tb_estratificacao_nucleo en ON en.id_nucleo = n.id_nucleo
    JOIN db_dlsidagro_staging.client_tb_estratificacao est        ON est.id_estratificacao = en.id_estratificacao
    WHERE n.in_ativo = 'S'
      AND est.id_especie IN (SELECT id_especie FROM especie_bovina)
    GROUP BY n.id_exploracao
),

titular_exploracao AS (
    -- Um produtor por exploração
    SELECT DISTINCT ON (ep.id_exploracao)
        ep.id_exploracao,
        pr.cd_produtor,
        COALESCE(pe.nm_pessoa, pr.nm_produtor) AS nome_do_produtor,
        pe.nr_cpf_cnpj
    FROM db_dlsidagro_staging.client_tb_exploracao_produtor ep
    JOIN db_dlsidagro_staging.client_tb_produtor pr ON pr.id_produtor = ep.id_produtor
    LEFT JOIN db_dlsidagro_staging.client_tb_pessoa pe ON pe.id_pessoa = pr.id_pessoa
    WHERE ep.in_ativo = 'S'
    ORDER BY ep.id_exploracao, (ep.in_titular = 'S') DESC, ep.dt_atualizacao DESC
)

SELECT
    mun.cd_municipio                    AS codigo_do_municipio,
    mun.id_municipio                    AS id_municipio_sidagro,
    mun.ds_municipio                    AS descricao_do_municipio,
    prop.cd_propriedade                 AS codigo_da_propriedade,
    pes_prop.nm_pessoa                  AS nome_da_propriedade,
    exp.cd_exploracao                   AS codigo_da_exploracao,
    tit.cd_produtor                     AS codigo_do_produtor,
    tit.nome_do_produtor                AS nome_do_produtor,
    tit.nr_cpf_cnpj                     AS cpf_cnpj_do_produtor,
    COALESCE(se.quantidade_de_bovinos, 0) AS quantidade_de_bovinos,
    CASE
        WHEN exp.in_ativo = 'S' AND COALESCE(exp.in_suspenso, 'N') <> 'S' THEN 'Ativo'
        WHEN exp.in_suspenso = 'S' THEN 'Suspenso'
        ELSE 'Inativo'
    END                                 AS situacao_da_exploracao,
    GREATEST(prop.dt_atualizacao, exp.dt_atualizacao)
                                        AS data_da_atualizacao_cadastral,
    cg.nr_latitude                      AS latitude,
    cg.nr_longitude                     AS longitude,
    prop.nr_area_total                  AS area_total_declarada_ha
FROM db_dlsidagro_staging.client_tb_exploracao exp
JOIN db_dlsidagro_staging.client_tb_propriedade prop           ON prop.id_propriedade = exp.id_propriedade
JOIN db_dlsidagro_staging.client_tb_pessoa_juridica pj         ON pj.id_pessoa_juridica = prop.id_pessoa_juridica
JOIN db_dlsidagro_staging.client_tb_pessoa pes_prop            ON pes_prop.id_pessoa = pj.id_pessoa_juridica
LEFT JOIN db_dlsidagro_staging.core_tb_municipio mun           ON mun.id_municipio = pes_prop.id_municipio
LEFT JOIN db_dlsidagro_staging.client_tb_coordenada_geografica cg ON cg.id_coordenada_geografica = pj.id_coordenada_geografica
LEFT JOIN saldo_exploracao se             ON se.id_exploracao = exp.id_exploracao
LEFT JOIN titular_exploracao tit          ON tit.id_exploracao = exp.id_exploracao
WHERE exp.id_especie IN (SELECT id_especie FROM especie_bovina)
  AND prop.cd_propriedade IS NOT NULL;
