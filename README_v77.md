# Trinity V77 — QuietRoute

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V77.tar.gz (mesmo em falha).
RTL, projeto, SDC e CST base idênticos à V76 (manifesto inputs_v76.sha256).
Só o place & route muda, em cópias temporárias. `--single` faz só a 1ª
tentativa; `--lab-only` só os testes. NÃO GRAVAR.

## V76 (medida)
- Testes de laboratório: PASS (DVI_QUIET_RESET, mutação detectada).
- Síntese OK; Gowin aceitou DHCEN (1/16) e CLKDIV no HCLK. Área ≈ V75:
  Logic 18.818 (+18), CLS 10.084/10.368, BSRAM 43/46.
- Roteamento: PR0004, 48 redes não roteadas (sem relatório de timing).
- Diagnóstico pelos recursos globais (budget.rpt, seção 6):
  V75: dclk_en em LW; u_v9990/u_pb/u_gen/n5097_5 em PRIMARY;
       u_v9990/u_pa/u_gen/n5096_5 em LW.
  V76: dclk_en promovido a PRIMARY; n5097_5 e n5096_5 perderam recurso
       global (roteados na malha comum) — com CLS a 98%, plausível causa
       das 48 redes. O reset do IP já usava LW na V75 (ff_dvi_reset_pipe[2]),
       então isso não mudou.

## Tentativas (para na 1ª que rotear; erro de outro tipo interrompe)
1. V76_LWdclk_P1: `CLOCK_LOC "dclk_en" BUFS = CE;` (Gowin SUG935 A.8,
   BUFS = long wire), place 1 / route 1 — restaura a atribuição da V75.
2. V76_P2: sem CST extra, place 2.
3. V76_LWdclk_P2: CST extra + place 2.
Cada tentativa tem gowin.log, relatórios, RESET_WINDOW.txt e
clock_messages.txt próprios. RESUMO.txt lista o resultado de cada uma.
Nenhuma imagem de programação é mantida.

## O que conferir
Seção 6 do budget.rpt (dclk_en em LW? n5096_5/n5097_5 com recurso global?),
Fmax, e no RESET_WINDOW.txt: launch do reset = u_dvi_quiet, CE→DHCEN,
propagação do clock através do DHCEN até u_dvi.
