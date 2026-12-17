# WonderTANG Trinity v0.41 — CompactBlit
Execute bash medir.sh; envie RESULTADOS_TRINITY_V41.tar.gz mesmo em falha.
Requer Python3, Icarus, Gowin e, se o PnR passar, Verilator/g++.
NAO GRAVAR.

## v40
Regressao completa dos tres nucleos reais PASS (154793 accepted=done,
8 trocas, 582 amostras Geo, 4 RUNs); ponte Geo PASS em duas fases
(2565 reads + 4106 writes por fase). PnR falhou com 133 nets sem rota;
20185/20736 Logic, 10308/10368 CLS, 43/46 BSRAM, 9/24 DSP.
Nao existe timing final da v40.

## v41
- Mantem a ponte Geo v40 e a FIFO/arb/auto boot aprovadas.
- Restaura o recorte original Geo v38 (equivalente ao v39 em todos os
  testes, mas o aumento de comparadores deixou a area comprometida).
  Sem mudar model RAM, atributos, texturas, registradores ou comandos.
- V9990 blitter: calcula uma mascara de escolha por pixel antes do mux
  de 32 bits, em vez de replicar mux de dados para os quatro formatos.
  Mantem transparencia com SRC mascarado, LOGOP integral por pixel
  no modo TP e WM por bit no modo opaco; nenhuma mudanca de estado.
- Shift ENQUEUE: barrel shift em unidades de dois bits, equivalente aos
  16 casos anteriores, mesma borda.
- Bitmap V9990: uma arvore de selecao de pixels compartilhada entre 2,
  4, 8, 16 bpp; mesmo endereco da RAM, clock, latencia e DISABLE.
- Modelo Python: 20480 casos PASS localmente; testbench Icarus compara
  os blocos extraidos do RTL original e o RTL atual (200000 ciclos).
  Mantem testes FIFO, arbitro, auto boot e ponte Geo em duas fases.
- Apos testes rapidos, mede Gowin. SOMENTE se PnR passar, compila a
  regressao do V9990 real (readback, comandos e perfis anteriores).
  Assim evitamos repetir compilacao longa quando ainda nao cabe.
- Nao ha Gowin/Icarus/Verilator locais. A economia de area e timing e
  uma hipotese de engenharia, nao resultado medido. Ainda falta testar
  regressao integrada do candidato, HDMI, WAIT e cartucho.
- Sem reducao de frequencia, modo, memoria ou comandos. Imagens de
  programacao sao removidas do projeto de medicao.
