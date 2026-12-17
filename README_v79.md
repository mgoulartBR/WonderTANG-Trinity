# Trinity V79 — PlaceSweep

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V79.tar.gz (mesmo em falha).
RTL, SDC e CST idênticos à V78 (manifesto inputs_v78.sha256). `--single` faz
só a 1ª tentativa; `--lab-only` só os testes. NÃO GRAVAR.

## V78 (medida, place 1)
- Roteou. CE→DHCEN fechou: setup +1,312 ns, hold +1,896 ns (era −1,295).
- Principal 89,140 MHz (OK). **Geo3D 40,454 MHz (meta 42,75): falha.**
- Violações: 4 recoveries gated dos OSER10 (esperadas) + 40 endpoints
  internos do Geo3D (`u_geo3d/u_engine`: eyb_0→mp_35 −1,328 ns;
  smem→swd_* até −1,258 ns). Só a primeira rota do pior caminho leva
  4,884 ns: efeito de placement, não de lógica.
- Geo3D não muda desde a V73; Fmax medido: 53,9 (V73), 44,0 (V75),
  48,97 (V77), 40,45 (V78). Variação de placement com CLS a ~97%.

## V79
Nenhuma mudança de RTL/projeto. Varre placement em cópias temporárias:
place 2, 0, 3, 4 (route 1). place 3/4 podem não existir nesta versão do
Gowin; erro é registrado e a varredura continua.
Para no primeiro candidato aceito por `tests/avaliar_timing.py`:
- clk85m ≥ 85,5 MHz e clk42g ≥ 42,75 MHz;
- únicos endpoints negativos (setup/hold/recovery/removal) = RESET dos
  OSER10 lançados por u_dvi_quiet/dvi_rst_n (liberação com clock parado).
O verificador foi validado nas medições anteriores: reprova V75 (reset
antigo), V77 (CE) e V78 (Geo3D). RESUMO.txt mostra cada candidato.
Tempo: até 4 rodadas do Gowin.

Se nenhum candidato fechar, o próximo passo é estrutural (registro no
caminho eyb→mp / smem→swd do Geo3D, com regressão Geo), não mais placement.
