# Trinity V84 — DviStayAlive

Mantém o link HDMI/TMDS (`u_dvi_quiet`, `DHCEN`, `CLKDIV`, `DVI_TX_Top`) ativo durante pulsos/bounce de `slot_reset_n` (botão RESET do MSX).

## Base
- V83 (`MemSlot16`): corrigiu o período de `RAM_REQ` (`mem_slot`) de 12 para 16 ciclos de `clk85m`, validada em bancada com jogos V9990 e V9968.

## Mudança V84
- `projetos/PNR_INTEGRATED_AREA/board_probe.v`:
  - `ff_reset_n2_2` (`reset_n2` -> `u_dvi_quiet.req_n`) agora é alimentado por um sincronizador dedicado (`ff_dvi_lock_n0` -> `ff_dvi_lock_n1` -> `ff_reset_n2_2`) apenas de `clk85m_lock & dvi_clk_lock`, sem depender de `slot_reset_n`.
  - O botão RESET do MSX continua resetando normalmente `u_v9958`, `u_v9990`, `u_geo3d`, `u_sdram`, `u_select` e `u_arb` via `reset_n`, sem cortar o clock TMDS de 213,75 MHz no `DHCEN` nem derrubar o sync do monitor HDMI.

## Como executar
```bash
bash medir.sh
```
Se fechar `TIMING_OK`, grave na flash externa:
```bash
openFPGALoader -f -b tangnano20k --external-flash bancada/WonderTANG_Trinity_v84.fs
```
