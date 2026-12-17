# Trinity V82 — VideoReg

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V82.tar.gz (mesmo em falha).
`--single` = só a 1ª tentativa; `--lab-only` = só testes. NÃO GRAVAR.

## V81 (medida): quase
Multiciclo do barramento Geo3D aplicado; Fmax atingido nos 4 candidatos:
R1 86,001/46,052; R2 88,947/60,130; R0 85,601/62,671 MHz (meta 85,5/42,75).
Em todos sobrou 1 endpoint negativo, o mesmo:
u_video_bridge/read_width → u_dvi/.../TMDS8b10b_inst_r/sel_xnor
(clk85m → dvi_rgb_clk, relação 11,696 ns): R1 −0,588, R0 −1,335, R2 −1,801 ns.
Caminho todo combinacional: DE do scanbridge (comparação com read_width/h)
→ mux de modo do top (4 níveis) → codificador 8b10b do IP (6 níveis).

## Mudança V82 (só board_probe.v)
O pacote de vídeo final (hs, vs, de, r, g, b) passa a ser registrado em
clk85m logo depois do mux de modo, antes do IP DVI. Os seis sinais ganham o
mesmo atraso de 1 ciclo; o alinhamento entre eles não muda. Os codificadores
TMDS passam a partir de um registrador. +27 FF. Nada mais muda (manifesto).
Lint do top completo: nenhum aviso novo.

## Gowin
Varredura route 1 → 2 → 0 (place 1), para no 1º TIMING_OK.
