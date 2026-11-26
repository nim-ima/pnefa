-- =============================================================================
-- 02 - Município -> ESEC -> Coordenadoria (SIDAGRO / probd_sda)
--
-- Substitui no pipeline:
--   data/raw/coordenadorias/*.csv   (colunas CD_MUN, ESEC; nome do arquivo = coordenadoria)
--   armazem/coord_esec.sql
--
-- Dicionário: client.tb_municipio_uad "informa quais municípios estão relacionados
-- com um Escritório Seccional". A Coordenadoria é a UAD pai (id_uad_pai).
-- O nome da UAD vem da pessoa jurídica associada (tb_pessoa.nm_pessoa); sg_uad é a sigla.
--
-- A CONFIRMAR: rode antes a consulta de conferência no fim do arquivo para ver
-- os tipos de UAD e garantir que o pai de uma ESEC é mesmo uma Coordenadoria.
-- =============================================================================

SELECT
    mun.cd_municipio              AS "CD_MUN",          -- TODO: IBGE?
    mun.id_municipio              AS id_municipio_sidagro,
    mun.ds_municipio              AS municipio,
    esec.id_uad                   AS id_esec,
    COALESCE(pe_esec.nm_pessoa, esec.sg_uad)   AS "ESEC",
    tipo_esec.ds_tipo_uad         AS tipo_uad_esec,
    coord.id_uad                  AS id_coordenadoria,
    COALESCE(pe_coord.nm_pessoa, coord.sg_uad) AS coordenadoria,
    tipo_coord.ds_tipo_uad        AS tipo_uad_coordenadoria
FROM client.tb_municipio_uad mu
JOIN core.tb_municipio mun        ON mun.id_municipio = mu.id_municipio
JOIN client.tb_uad esec           ON esec.id_uad = mu.id_uad
LEFT JOIN client.tb_tipo_uad tipo_esec  ON tipo_esec.id_tipo_uad = esec.id_tipo_uad
LEFT JOIN client.tb_pessoa pe_esec      ON pe_esec.id_pessoa = esec.id_pessoa_juridica
LEFT JOIN client.tb_uad coord           ON coord.id_uad = esec.id_uad_pai
LEFT JOIN client.tb_tipo_uad tipo_coord ON tipo_coord.id_tipo_uad = coord.id_tipo_uad
LEFT JOIN client.tb_pessoa pe_coord     ON pe_coord.id_pessoa = coord.id_pessoa_juridica
ORDER BY coordenadoria, "ESEC", municipio;

-- -----------------------------------------------------------------------------
-- Conferência da hierarquia de UADs (rodar à parte)
-- -----------------------------------------------------------------------------
-- SELECT t.id_tipo_uad, t.ds_tipo_uad, t.id_tipo_uad_pai, t.in_possui_municipios, COUNT(u.id_uad)
-- FROM client.tb_tipo_uad t
-- LEFT JOIN client.tb_uad u ON u.id_tipo_uad = t.id_tipo_uad
-- GROUP BY 1,2,3,4 ORDER BY 1;
