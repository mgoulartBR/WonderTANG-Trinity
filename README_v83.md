# Trinity V83 — MemSlot16

Correção da taxa de `RAM_REQ` (`mem_slot`) do V9990 em `projetos/PNR_INTEGRATED_AREA/board_probe.v`, de período 12 (7,125 MHz) para período 16 (5,34375 MHz).

## Diagnóstico (V82 em bancada)
- Em todos os modos do `T9990` (`t9990_timing.sv`), um bloco de 16 px (P1/B1/B2) ou 32 px (P2/B3/B4) dura 256 ciclos de `clk85m` em `MCS_21MHZ` (16 slots de tabela) ou 192 ciclos em `MCS_14MHZ` (12 slots de tabela) -> `RAM_REQ` exige período exato de **16 ciclos** (`256/16 = 192/12 = 16`).
- Na V82, `mem_slot` usava o contador `tick90` mod 12 (`MMC(4,6)`), rodando 33,3% rápido demais:
  - Primeiros 75% da linha: tiles duplicados ou pulados (pixels internos de 8 px intactos, comprovando que `burst2`/`rdata1` estava íntegro).
  - Últimos 25% da linha (`12/16 = 75%`): `pa_cnt`/`pb_cnt`/`bp_cnt` zerava prematuramente e repetia o último bloco até a borda direita.

## Mudanças V83
1. `projetos/PNR_INTEGRATED_AREA/board_probe.v`:
   - Substituído `tick90` (mod 12) por `tick16` (4 bits free-running) + `tick6` (3 bits mod 6):
     - `ce21 = (tick16[1:0] == 2'd0)` (/4 = 21,375 MHz)
     - `ce14 = (tick6 == 3'd0)` (/6 = 14,250 MHz)
     - `mem_slot = (tick16 == 4'd2)` (/16 = 5,34375 MHz)
   - Mantém alinhamento `clk_master_delay[1] && MEM_REQ` em `t9990_clock.sv` (ambos em `t = 2, 50, ...`) e amplia a folga por acesso na SDRAM de 12 para 16 ciclos.
2. `integration_lab/real90_integrated_tb.sv`: atualizado de `period=12` para `period=16`.
3. `tests/provar_memslot16.py`: verificação automática de fase, divisores e razão de linha dos 8 modos (P1/P2/B1/B2/B3/B4).
4. `medir.sh`: inclui `provar_memslot16.py` + `real90_integrated_tb`, e copia o `.fs` para `bancada/WonderTANG_Trinity_v83.fs` **somente** quando `tests/avaliar_timing.py` retornar `TIMING_OK`.

## Como executar
```bash
bash medir.sh
```
Se fechar `TIMING_OK`, gravar na **flash externa**:
```bash
openFPGALoader -f -b tangnano20k --external-flash bancada/WonderTANG_Trinity_v83.fs
```
