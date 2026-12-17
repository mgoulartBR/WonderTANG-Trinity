# Trinity V78 — QuietCE

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V78.tar.gz (mesmo em falha).
`--single` faz só a 1ª tentativa de PnR; `--lab-only` só os testes. NÃO GRAVAR.

## V77 (medida) — roteou na 1ª tentativa
`CLOCK_LOC "dclk_en" BUFS = CE;` devolveu dclk_en ao long wire; PnR completo.
Logic 18.818/20.736, CLS 10.084/10.368, BSRAM 43/46, DHCEN 1/16.
Principal 89,984 MHz (meta 85,5); Geo3D 48,972 MHz (meta 42,75).
Clock propagado pelo DHCEN: 322 caminhos até u_dvi, nenhum setup/hold negativo.
5 endpoints de setup violados:
- 4 recovery u_dvi_quiet/dvi_rst_n → OSER10 RESET (−1,9 ns): esperados,
  liberação com FCLK parado, sem significado físico.
- 1 real: u_dvi_quiet/stop_sync_1 → u_dhcen_tmds/CE, −1,295 ns.
  dvi_reset_clk[R] → dvi_serial_clk[F]: o DHCEN amostra o CE na DESCIDA
  do CLKIN (meio período, 2,339 ns), e o lançamento sai da árvore global
  com 2,271 ns de inserção contra 0 no HCLK. Mesmo padrão físico do antigo
  recovery dos OSER10, agora num requisito verdadeiro.

## Mudança V78
- Último estágio do CE (`stop_ce`) clocado na borda de DESCIDA de
  `dvi_reset_clk`. Relação passa a F→F = 4,678 ns. Com os atrasos da V77:
  chegada 2,339+2,271+0,232+0,909 = 5,751 ns; requerido
  7,018−0,035−0,186 = 6,797 ns → folga estimada +1,05 ns. Hold F→F folgado
  (lançamento atrasado ~2,3 ns pela árvore global). Novo caminho interno
  stop_sync[1](R) → stop_ce(F), mesmo clock, meio período sem skew.
- `CLOCK_LOC "dclk_en" BUFS = CE;` agora permanente no probe.cst.
- Nenhuma outra mudança (manifesto inputs_v78.sha256; só
  trinity_dvi_quiet_reset.v e probe.cst diferem da V76).
- Se P1 não rotear, o script tenta place 2 e place 0 em cópias.

## Testes
DVI_QUIET_RESET PASS (400 ensaios, folga mínima 175 ns, alinhamento 100%),
mutação detectada. Rodados também no ambiente de preparação.

## O que conferir
RESET_WINDOW.txt: CE→DHCEN com setup/hold positivos; os únicos violados
devem ser as 4 recoveries dos OSER10 (gated). Fmax e roteamento.
Depois disso: checklist de bancada.
