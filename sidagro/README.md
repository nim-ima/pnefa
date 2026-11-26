# Consultas SIDAGRO (probd_sda) para o pipeline PNEFA – Indicador 1.1

As queries desta pasta geram, a partir do banco SIDAGRO, os insumos que o pipeline
(`scripts/run_preprocess.py` → `run_areas.py` → `run_risks.py`) espera encontrar em `data/raw/`.

Nomes de tabela e coluna conferidos contra `catalogo.html` / `dicionario/*.xml`.
No datalake, a tabela `schema.tb_x` corresponde a `schema_tb_x`.

**As queries ainda não foram executadas contra o banco.** Os pontos marcados com `TODO`
são suposições a confirmar.

## O que havia no repositório e o que o substitui

| Consulta original (repo) | Tabelas originais (Armazém) | Insumo do pipeline | Query SIDAGRO |
|---|---|---|---|
| `armazem/aftosa_propriedade_exploracao.sql`, `armazem/geometria.sql`, `armazem/job_extract_propriedades.py`, `armazem/job_geometrias.py` | `propriedade_produtores`, `produtores`, `locais`, `municipios`, `geometrias` | `Extracao_*_Dados_Exploracao_Pecuaria.json`, `PROPRIEDADES_IMA_COM_COORDENADAS_DENTRO_MG.csv` | `01_propriedades_exploracoes_bovinas.sql` |
| `armazem/coord_esec.sql`, `armazem/job_extract_coord_esec.py` | `municipios`, `unidades_administrativas`, `seccionais`, `coordenadorias` | `coordenadorias/*.csv` | `02_municipio_esec_coordenadoria.sql` |
| `armazem/armazem_gta.sql`, `armazem/job_extract_gta.py`, `armazem/job_update_bovinos_area.py` | `gta_deteccao_fraude` (agregada por propriedade: só estoque/área/data, sem movimentações) | `01_gta/gtas_entrada_..._MG_...csv` | `03_gta_entrada_origem_mg.sql` |
| — (só arquivo) | — | `01_gta/gtas_entrada_..._OE_...csv` | `04_gta_entrada_origem_outro_estado.sql` |
| — (só arquivo) | — | `01_gta/gtas_saida_...csv` (carregado, mas não usado) | `05_gta_saida_origem_mg.sql` |
| `armazem/eventos.sql` (vazio), `armazem/job_load_eventos.py` (lê CSV) | — | `05_eventos/ESTABELECIMENTOS_EVENTOS_2025.csv` | `06_estabelecimentos_eventos.sql` |
| — (regra nova) | — | remover visitados em 2026 | `07_propriedades_visitadas_2026.sql` |

Os jobs `job_delete_null_*`, `job_fill_null_quantidade_de_bovinos` e `job_create_log_table`
fazem só manutenção na tabela `aftosa_propriedade_exploracao` do Armazém e não consultam dados de origem.

## Insumos que NÃO estão no SIDAGRO (continuam externos)

| Insumo | Motivo |
|---|---|
| de-para CAR ↔ COD IMA (`propriedade_car_*.csv`) | nenhuma coluna de CAR no dicionário |
| shapefile `AREA_IMOVEL_1.shp` | SICAR |
| `04_lixoes/lixoes_municipio_MG_v2.csv` | base externa |
| `03_suinos/relatorio_suinos.xlsx` | os campos derivados (`Suinos_S`, `Suinos_COD`, `VULNERABILIDADE`) não existem prontos; parte dos dados brutos está em `client.tb_exploracao_suideo` |
| `data/Capacidade_esecs.xls` | planilha de planejamento |

## Caminho das junções principais

```
tb_exploracao ──id_propriedade──▶ tb_propriedade ──id_pessoa_juridica──▶ tb_pessoa_juridica ──▶ tb_pessoa (nome, id_municipio)
      │                                                         └──id_coordenada_geografica──▶ tb_coordenada_geografica (lat/lon)
      ├──▶ tb_nucleo ──▶ tb_estratificacao_nucleo (qt_animais_existentes) ──▶ tb_estratificacao (id_especie)
      ├──▶ tb_exploracao_produtor (in_titular) ──▶ tb_produtor ──▶ tb_pessoa (CPF/CNPJ)
      └──◀ tb_visita (dt_visita)

tb_gta.id_local_destino ──▶ tb_pessoa  ==  tb_propriedade.id_pessoa_juridica
tb_gta ──◀ tb_estratificacao_gta (qt_animais por faixa)

core.tb_municipio ◀── tb_municipio_uad ──▶ tb_uad (ESEC) ──id_uad_pai──▶ tb_uad (Coordenadoria)
```

## Pontos a confirmar antes de rodar

1. **Espécie bovina**: o filtro `nm_especie ILIKE 'bovin%'` precisa ser trocado pelo `id_especie` real.
2. **Flags `in_*`**: os valores ('S'/'N') foram supostos.
3. **Código do município**: confirmar se `core.tb_municipio.cd_municipio` é o IBGE (o pipeline casa por `CD_MUN`).
4. **Situação da GTA (`st_gta`)**: quais contam como movimentação. Hoje ficam de fora as canceladas (C, H, K) e as só gravadas (G, D).
5. **Janela de GTA**: hoje está em 01/12/2025 a 30/11/2026 nas queries 03–06.
6. **Hierarquia de UAD**: rodar a conferência no fim da query 02.
7. **"Visitado"**: decidir entre `client.tb_visita` e as ordens de serviço do app de fiscalização (`fiscal.*`), ou usar as duas.
8. **Data de atualização cadastral**: a regra (maior entre propriedade e exploração) é provisória.
