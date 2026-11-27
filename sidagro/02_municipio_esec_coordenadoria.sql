-- =============================================================================
-- 02 - Município -> ESEC -> Coordenadoria (SIDAGRO / probd_sda)
--
-- Substitui no pipeline:
--   data/raw/coordenadorias/*.csv   (colunas CD_MUN, ESEC; nome do arquivo = coordenadoria)
--   armazem/coord_esec.sql
--
-- Dicionário: db_dlsidagro_staging.client_tb_municipio_uad "informa quais municípios estão relacionados
-- com um Escritório Seccional". A Coordenadoria é a UAD pai (id_uad_pai).
-- O nome da UAD vem da pessoa jurídica associada (tb_pessoa.nm_pessoa); sg_uad é a sigla.
--

-- =============================================================================

SELECT
    mun.cd_municipio              AS "CD_MUN",
    mun.id_municipio              AS id_municipio_sidagro,
    mun.ds_municipio              AS municipio,
    esec.id_uad                   AS id_esec,
    COALESCE(pe_esec.nm_pessoa, esec.sg_uad)   AS "ESEC",
    tipo_esec.ds_tipo_uad         AS tipo_uad_esec,
    coord.id_uad                  AS id_coordenadoria,
    COALESCE(pe_coord.nm_pessoa, coord.sg_uad) AS coordenadoria,
    tipo_coord.ds_tipo_uad        AS tipo_uad_coordenadoria
FROM db_dlsidagro_staging.client_tb_municipio_uad mu
JOIN db_dlsidagro_staging.core_tb_municipio mun        ON mun.id_municipio = mu.id_municipio
JOIN db_dlsidagro_staging.client_tb_uad esec           ON esec.id_uad = mu.id_uad
LEFT JOIN db_dlsidagro_staging.client_tb_tipo_uad tipo_esec  ON tipo_esec.id_tipo_uad = esec.id_tipo_uad
LEFT JOIN db_dlsidagro_staging.client_tb_pessoa pe_esec      ON pe_esec.id_pessoa = esec.id_pessoa_juridica
LEFT JOIN db_dlsidagro_staging.client_tb_uad coord           ON coord.id_uad = esec.id_uad_pai
LEFT JOIN db_dlsidagro_staging.client_tb_tipo_uad tipo_coord ON tipo_coord.id_tipo_uad = coord.id_tipo_uad
LEFT JOIN db_dlsidagro_staging.client_tb_pessoa pe_coord     ON pe_coord.id_pessoa = coord.id_pessoa_juridica
ORDER BY coordenadoria, "ESEC", municipio;
