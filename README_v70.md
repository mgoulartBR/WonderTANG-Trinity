# WonderTANG Trinity v0.70 — ResetPhase0
Execute `bash medir.sh`; envie RESULTADOS_TRINITY_V70.tar.gz.
Uma rodada Gowin, sem Verilator por padrao. Nao gravar.

## Resultado medido v69
PnR aprovado, CLS 10071/10368, Logic 18627/20736, FF 9308,
BSRAM 43/46. Principal 87.540 MHz (meta 85.5), Geo 45.673
(meta 42.75). Zero violacoes internas dos dois dominios.
Clock auxiliar DVI reconhecido a 213.75 MHz, fase +45 graus.
O resumo TNS indica zero, mas as tabelas detalhadas ainda
reportam violacoes! Relatorio global/raw:
- clk85m -> FF de sincronizacao inicial: -1.929 ns.
- recovery FCLK descida: -2.583 ns nos quatro OSER10.
- recovery FCLK subida: -0.251 ns nos quatro OSER10.
- removal na janela apos descida: +0.836 ns nos quatro OSER10.
Nenhuma aprovacao fingida com base apenas no resumo.
A rota mudou em relacao a v66: o caminho reset tem delay de
2.000 ns slow igual nos quatro canais. A fase de 45 graus
foi excessiva para a nova implementacao.

## Mudancas
1. Mantem CLKOUTP separado do FCLK, mas fase estatica de 0 graus
   (PSDA_SEL 0000, DUTYDA_SEL 1000), sem modificar clocks dos VDPs
   ou frequencias de video. Se os atrasos v69 fossem mantidos,
   a liberacao ocorreria dentro da janela, com margem estimada
   de removal +0.251 ns e recovery +0.334 ns. Ainda precisa
   ser verificado fisicamente (inclusive tolerancia da PLL,
   jitter, corners, e os requisitos dos quatro OSER10).
2. Adiciona FF de pedido de reset no clk85m, com fanout apenas
   para o primeiro sincronizador DVI, para tentar reduzir o
   atraso observado a partir do FF global. Acrescenta um ciclo
   de 11.7 ns na propagacao do reset HDMI, sem alterar o reset
   do MSX, da SDRAM ou dos video engines.
3. Mantem as tabelas de timing e calculo de janela fisica;
   nenhuma excecao de timing acrescentada. Mesmo que a janela
   calculada passe, raw recovery e demais caminhos devem ser
   revisados. Nao e signoff completo.
Referencia PLL: Gowin UG286E, sec. rPLL, tabela PSDA_SEL.

## Validacao
RTL de todos os motores byte a byte identico a v66 (validada).
Log REAL90 v66 preservado: 71 comandos, 6 perfis, zero erros.
Gowin nao disponivel neste ambiente. A nova rota, FF de pedido
e janela de release nao foram validados fisicamente.
`bash medir.sh --full` repete todas as regressoes se desejado.
Ainda nao e firmware final, integra video e barramento somente
como probe de area/timing. Nao gravar.
