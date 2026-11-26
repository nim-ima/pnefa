-- =============================================================================
-- 04 - GTAs emitidas em OUTRO ESTADO com destino a propriedade de MG (bovinos)
--
-- Substitui no pipeline:
--   data/raw/01_gta/gtas_entrada_origem_qualquer_OE_destino_prop_MG_<data>.csv  (sep=";")
--
-- Mesmas colunas de saída da query 03, para os dois arquivos serem somados
-- em calcular_movimentacoes_gtas_por_propriedade().
--
-- A CONFIRMAR:
--   * st_gta desta tabela: G (Gravada), P (Processada), C (Cancelada)
--   * cod_produtor_origem: aqui é o id do produtor de outro estado (não há cd_produtor)
-- =============================================================================

WITH especie_bovina AS (
    SELECT id_especie FROM client.tb_especie WHERE nm_especie ILIKE 'bovin%'   -- TODO
),

qtd_gta AS (
    SELECT id_gta_origem_outro_estado, SUM(qt_animais) AS qtd
    FROM client.tb_estratificacao_gta_oe
    GROUP BY id_gta_origem_outro_estado
)

SELECT
    g.id_gta_origem_outro_estado,
    g.nr_gta,
    g.nr_serie,
    g.dt_emissao_gta,
    g.st_gta,
    g.id_produtor_oe            AS cod_produtor_origem,
    pd.cd_produtor              AS cod_produtor_destino,
    g.id_local_oe               AS cod_propriedade_origem,
    prop_d.cd_propriedade       AS cod_propriedade_destino,
    g.id_cidade_origem          AS cod_municipio_origem,
    md.cd_municipio             AS cod_municipio_destino,
    fin.nm_tipo_finalidade_gta  AS finalidade,
    q.qtd
FROM client.tb_gta_origem_outro_estado g
JOIN qtd_gta q                    ON q.id_gta_origem_outro_estado = g.id_gta_origem_outro_estado
JOIN client.tb_propriedade prop_d ON prop_d.id_pessoa_juridica = g.id_local_destino
LEFT JOIN client.tb_produtor pd   ON pd.id_produtor = g.id_produtor_destino
LEFT JOIN core.tb_municipio md    ON md.id_municipio = g.id_municipio_destino
LEFT JOIN client.tb_tipo_finalidade_gta fin ON fin.id_tipo_finalidade_gta = g.id_tipo_finalidade_gta
WHERE g.id_especie IN (SELECT id_especie FROM especie_bovina)
  AND g.st_gta <> 'C'
  AND COALESCE(g.in_cancelada_na_origem, 'N') <> 'S'
  AND g.dt_emissao_gta >= DATE '2025-12-01'                 -- :data_inicio  (JANELA)
  AND g.dt_emissao_gta <  DATE '2026-12-01';                -- :data_fim     (JANELA)
