# Consultas SIDAGRO para o pipeline PNEFA – Indicador 1.1

As queries desta pasta geram, a partir do datalake do SIDAGRO, os insumos que o pipeline
(`scripts/run_preprocess.py` → `run_areas.py` → `run_risks.py`) espera encontrar em `data/raw/`.

## O que veio no repositório como construção da UFLA e, na última coluna, qual query responde a essa demanda

| Consulta UFLA (repo) | Tabelas utilizadas pela UFLA (Pasta armazem) | Insumo do pipeline | Query Datalake SIDAGRO |
|---|---|---|---|
| `armazem/aftosa_propriedade_exploracao.sql`, `armazem/geometria.sql`, `armazem/job_extract_propriedades.py`, `armazem/job_geometrias.py` | `propriedade_produtores`, `produtores`, `locais`, `municipios`, `geometrias` | `Extracao_*_Dados_Exploracao_Pecuaria.json`, `PROPRIEDADES_IMA_COM_COORDENADAS_DENTRO_MG.csv` | `01_propriedades_exploracoes_bovinas.sql` |
| `armazem/coord_esec.sql`, `armazem/job_extract_coord_esec.py` | `municipios`, `unidades_administrativas`, `seccionais`, `coordenadorias` | `coordenadorias/*.csv` | `02_municipio_esec_coordenadoria.sql` |
| `armazem/armazem_gta.sql`, `armazem/job_extract_gta.py`, `armazem/job_update_bovinos_area.py` | `gta_deteccao_fraude` (agregada por propriedade: só estoque/área/data, sem movimentações) | `01_gta/gtas_entrada_..._MG_...csv` | `03_gta_entrada_origem_mg.sql` |
| `armazem/eventos.sql` (vazio), `armazem/job_load_eventos.py` (lê CSV) | — | `05_eventos/ESTABELECIMENTOS_EVENTOS_2025.csv` | `05_estabelecimentos_eventos.sql` |

Os jobs `job_delete_null_*`, `job_fill_null_quantidade_de_bovinos` e `job_create_log_table`
fazem só manutenção na tabela `aftosa_propriedade_exploracao` do Armazém e não consultam dados de origem.

## Insumos que compreendi não serem possíveis de extrair pelo datalake do Sidagro

### Insumo
- de-para CAR ↔ COD IMA (`propriedade_car_*.csv`)
- shapefile `AREA_IMOVEL_1.shp`
- `04_lixoes/lixoes_municipio_MG_v2.csv`
- `data/Capacidade_esecs.xls`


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

## Pontos a desenvolver

Existe no repositório a tabela `03_suinos/relatorio_suinos.xlsx`. Ainda preciso trazer essa query aqui pra dentro

