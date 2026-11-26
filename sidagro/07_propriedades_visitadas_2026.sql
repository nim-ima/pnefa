-- =============================================================================
-- 07 - Propriedades visitadas em 2026 (para REMOVER da lista)
--
-- Não existe no pipeline atual. É a nova regra "remover os códigos que foram
-- visitados em 2026". Saída: lista única de cd_propriedade.
--
-- Há duas fontes possíveis no dicionário. É preciso decidir qual conta como
-- "visita" (ou usar as duas):
--   A) client.tb_visita           -> visita registrada por exploração (dt_visita)
--   B) fiscal.tb_ordem_servico    -> ASV do app de fiscalização; o destino
--      + tb_destino_ordem_servico    realizado aponta para fiscal.tb_local, cujo
--      + tb_local                    cd_local pode ser o código da propriedade
--                                    (A CONFIRMAR, depende de tb_tipo_local)
-- =============================================================================

-- A) Visitas registradas no SIDAGRO
SELECT DISTINCT
    prop.cd_propriedade  AS codigo_da_propriedade,
    'tb_visita'          AS fonte,
    v.dt_visita          AS data_visita
FROM client.tb_visita v
JOIN client.tb_exploracao exp  ON exp.id_exploracao = v.id_exploracao
JOIN client.tb_propriedade prop ON prop.id_propriedade = exp.id_propriedade
WHERE v.dt_visita >= DATE '2026-01-01'
  AND v.dt_visita <  DATE '2027-01-01'

UNION ALL

-- B) Destinos realizados em ordens de serviço do app de fiscalização
SELECT DISTINCT
    loc.cd_local              AS codigo_da_propriedade,   -- TODO: confirmar que é cd_propriedade
    'fiscal.ordem_servico'    AS fonte,
    dos.dt_chegada_destino    AS data_visita
FROM fiscal.tb_destino_ordem_servico dos
JOIN fiscal.tb_ordem_servico os ON os.id_ordem_servico = dos.id_ordem_servico
JOIN fiscal.tb_local loc        ON loc.id_local = dos.id_local
JOIN fiscal.tb_tipo_local tl    ON tl.id_tipo_local = loc.id_tipo_local
WHERE dos.in_destino_realizado = 'S'                      -- TODO: confirmar valor
  AND tl.nm_tipo_local ILIKE '%propriedade%'              -- TODO: confirmar tipo
  AND dos.dt_chegada_destino >= DATE '2026-01-01'
  AND dos.dt_chegada_destino <  DATE '2027-01-01';
