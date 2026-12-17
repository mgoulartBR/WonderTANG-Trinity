# WonderTANG Trinity v0.39 — TimingPaths
Execute bash medir.sh; envie RESULTADOS_TRINITY_V39.tar.gz mesmo em falha.
Requer Python 3, Icarus Verilog e Gowin. NAO GRAVAR.

## Marco v38
Todos os testes passaram: FIFO (duas configuracoes, 100000 ciclos cada),
arbitro/refresh, AutoBoot. Gowin completou PnR e gerou bitstream de medicao.
Logic 20033/20736, CLS 10302/10368, BSRAM 43/46, DSP 9/24.
Sem loop AG0100/AG0101. Timing ainda falha: 368 endpoints setup, 6 hold,
Fmax clk85m=74.728 vs 85.5MHz; clk42g=39.786 vs 42.75MHz.
Ainda ha problemas de meia fase SDRAM, cruzamento Geo/VDP e reset DVI.
O shell usa mux de video experimental e nao representa firmware final.

## v39: sem reduzir clock, capacidade ou modos
- Sprite V9990: separa work_mem em metadados (4), X (10) e padrao (64).
  Escreve meta apenas ao salvar copia; X apenas se avanca ou salva copia;
  padrao apenas se desloca ou salva copia. Em todos os outros casos o
  campo ja estava no destino. Mesma ordem, 16 sprites, 4 clocks/dot,
  mascara de visibilidade, cursor, regras de snapshot e prioridades.
- Geo3D: comparacoes de inclusao da aresta sem mux min/max e intervalo
  vertical vazio com quatro comparacoes paralelas, preservando limites
  assinados, inclusive negativos. Mesmo FSM, latencia, geometria e comandos.
- Mantem clocks, SDC, pinout e demais RTL da v38. Sem falsos caminhos novos.
- Regressao: modelo de campos (testado localmente); modelo Geo em 2197 casos
  de fronteira e 100000 sorteados (PASS local); Icarus compara declaracoes
  extraidas das fontes reais (200000 casos); sprites contra v38 e referencia
  paralela usando 105807 ciclos; compara front end com upstream; repete
  FIFO, refresh, AutoBoot. Gowin apenas se todos passarem.
- HDL e Gowin nao disponiveis localmente; PnR e equivalencia RTL aguardam
  resultado do usuario. A alteracao de area/timing nao e garantida.
- Ainda faltam regressao de nucleos reais apos as mudancas, fechamento
  de timing, saida HDMI correta e integracao final do barramento/WAIT.
  Remove imagens FPGA do projeto de medicao, sem bitstream para gravar.
