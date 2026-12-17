# Trinity V81 — BusMC (rodada barata)

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V81.tar.gz (mesmo em falha).
`--single` = só a 1ª tentativa; `--lab-only` = só testes. NÃO GRAVAR.

## V80 (medida)
Geo motor: 40 → 4 endpoints (pior −0,904 ns), Geo3D 41,159 MHz.
clk85m caiu para 70,03 MHz: u_geo3d/a_data_6 → data_half_6 (R→F, meio
ciclo, 5,848 ns), só rota: 6,876 ns. CLS 10.107/10.368.

## Mudanças V81 (só rtl/geo3d/geo3d_bus.v e probe.sdc)
1. RTL: `req_t` passa a alternar um ciclo de clk85m DEPOIS de o pacote
   {a_sel, a_wr, a_data} ser carregado (`req_go`). Custo: +1 ciclo
   (11,7 ns) por acesso de I/O do Z80 ao Geo3D, coberto por busy_f.
2. SDC: primeira e única exceção do projeto, multiciclo (não false path)
   nos três pares a_* → *_half: setup 2 (relação 17,544 ns), hold 1.
   Justificativa: com (1), o pacote fica estável ≥ 1 ciclo antes da borda
   de descida em que req_half vê o toggle, e não muda até o ack.
   req_t → req_half continua com restrição de ciclo único.

## Testes
- tests/geo_bus_mc_check.sv verifica exatamente esse fato a cada captura:
  V80: FAIL (5.243 de 6.794 capturas com o pacote mudando no mesmo ciclo);
  V81: PASS (6.794 capturas, 0 violações), nas duas fases de clk_eng.
- geo_bridge_tb (integridade de leituras, escritas, comandos e reset):
  PASS nas duas fases; max_wait 7 → 8 ciclos (o ciclo do req_go).
- Lockstep do motor (inalterado desde V80) + mutante; reset TMDS.
- Lint do top completo: nenhum aviso novo.

## Gowin: varredura (para no 1º TIMING_OK de tests/avaliar_timing.py)
V81_R1 (place 1/route 1/opt area) → V81_R2 → V81_R0 → V81_R1_timing
(opt_goal timing). Cada um com TIMING.txt e sdc_messages.txt (confirmar
que o Gowin aplicou o multiciclo).

Se nenhum fechar: decidir entre cortar função (área) ou FPGA maior.
