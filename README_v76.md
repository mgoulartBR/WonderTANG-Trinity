# Trinity V76 — QuietReset

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V76.tar.gz (mesmo em falha).
Primeiro simula; executa Gowin uma vez somente se os testes passarem.
`bash medir.sh --lab-only` omite Gowin. `bash medir.sh --full` repete também
a regressão de vídeo da V75. NÃO GRAVAR.

## V75 (medida)
PnR fechou: Logic 18.800, CLS 10.084/10.368, BSRAM 43/46. Principal
88,077 MHz, Geo3D 44,000 MHz, TNS zero. Recovery OSER10 na descida
−1,743 ns; na subida seguinte +0,588 ns, por variação de rota.
Logs em relatorios/v75, timing em referencia/timing_v75.tr.

## Problema atacado
1. Até a V75, o CLKDIV (PCLK = FCLK/5) saía do reset no lock da PLL e os
   quatro OSER10 do IP DVI saíam muito depois, numa borda arbitrária do
   FCLK. Se o OSER10 carrega a palavra por contador interno, a fase de
   carga em relação ao PCLK muda a cada boot.
2. A liberação do RESET do OSER10 a partir da malha não cabe na meia
   janela do FCLK de 213,75 MHz (recovery na descida sempre negativo).

## Mudança V76
- Novo `integration_lab/trinity_dvi_quiet_reset.v` (domínio clk85m):
  HOLD → STOP (DHCEN para o HCLK, 16 ciclos) → RELEASE (solta reset de
  CLKDIV + IP DVI sem nenhuma borda de FCLK/PCLK, 16 ciclos) → RUN
  (religa o clock: CLKDIV e os quatro OSER10 recebem a mesma 1ª borda).
  Asserção continua imediata. CE do DHCEN é lançado por registrador em
  `dvi_reset_clk` (CLKOUTP, mesma frequência/fase do FCLK, sem gate).
- `DHCEN u_dhcen_tmds` entre rPLL e {CLKDIV.HCLKIN, DVI I_serial_clk}.
  Gowin UG286 §4.1: "DHCEN is conductive when CE is low"; saída pode ir
  para FCLK do IOLOGIC e HCLKIN do CLKDIV, entre rPLL e CLKDIV.
- CLKDIV.RESETN passa de `dvi_clk_lock` para o mesmo `dvi_reset_n` do IP.
- Removidos `ff_dvi_request` e `ff_dvi_reset_pipe` (técnica de janela v70).
- Nenhuma mudança em rtl/ (idêntico à V75), PLLs, SDC, CST ou pinagem.
  Sem exceções de timing: o STA continuará listando recovery/removal do
  reset para os OSER10, agora lançado de `u_dvi_quiet`, sem significado
  físico porque não existe FCLK durante a liberação. O requisito real
  passa a ser CE → DHCEN; `RESET_WINDOW.txt` separa os dois.

## Testes (Icarus; também executados no ambiente de preparação)
- DVI_QUIET_RESET: 400 ensaios, rotas de reset aleatórias 0–3 ns por ramo,
  100 abortos no meio da sequência. 2195 liberações, nenhuma a menos de
  175 ns de uma borda de FCLK; CLKDIV e 4 OSER10 alinhados em todos os
  ensaios; FCLK contínuo após RUN.
- DVI_QUIET_MUTATION: mesmo RTL com GATE=0; o verificador precisa detectar
  liberações junto à borda (detecta 4390).
- DVI_V75_SCHEME (informativo): esquema V75 no mesmo modelo → 318/400
  ensaios com fase de carga desalinhada.
Modelos comportamentais: DHCEN como gate sem glitch (CE travado com CLKIN
baixo) e OSER10/CLKDIV como contadores mod 5 zerados pelo reset. O
comportamento interno real do OSER10 não é documentado pela Gowin (UG289
só diz que RESET é assíncrono, ativo alto).
Lint Verilator do top completo com modelos Gowin do Yosys: nenhum erro
novo em relação à V75.

## O que conferir no retorno
1. PnR fecha; área ≈ V75 (+ poucos FF/LUT).
2. Fmax principal/Geo3D acima das metas.
3. `RESET_WINDOW.txt`: lançamento do reset = u_dvi_quiet; caminho CE→DHCEN
   com slack positivo (ou ausente: ver `DHCEN_messages.txt`); caminhos
   para u_dvi latched em dvi_serial_clk/dvi_rgb_clk presentes (clock
   propagado pelo DHCEN) e sem slack negativo.
Validação em bancada (monitor HDMI, boots repetidos) continua pendente.
