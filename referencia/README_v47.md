# WonderTANG Trinity v0.47 — ParallelVisibility

Extraia e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V47.tar.gz` mesmo em falha. NÃO GRAVAR.

## Resultado medido v46
Todas as regressões RTL, integração e readback real V9990 (modelo
funcional) passaram. PnR completo. 18937/20736 Logic, 10096/10368 CLS,
9475/15915 registros, 43/46 BSRAM, 9/24 DSP.
Fmax principal 79.075 MHz (meta 85.5), Geo 45.960 MHz (meta 42.75).
Setup: 60 endpoints (56 clk85m, 4 serial DVI); hold: zero.
Pior setup principal -0.950 ns, posição horizontal -> seleção de
sprites V9968. Outros caminhos: SDRAM-ready -> boot/adaptador,
sprite V9990, FIFO, readback SDRAM de meia fase e reset DVI.
Relatórios e fontes v46 preservados em referencia.

## Alteração v47
1. V9968: seleção de planos visíveis com dois cálculos paralelos de
   deslocamento Y, invisibilidade e fim de lista. O decode de fase
   seleciona o resultado final em vez de selecionar os atributos
   antes da subtração. Nos eventos de fase 3/5 usa explicitamente
   o candidato correspondente. Mantém os mesmos estados, clocks,
   saídas, coordenadas, modos, flags, contagens e ciclos.
2. SDRAM: READY registrado mediante os mesmos eventos de transição
   do estado interno, sem alterar o ciclo de aceitação, término,
   init, refresh ou throughput. Não altera leitura de meia fase,
   parâmetros físicos nem os comandos SDRAM.
3. Nenhuma alteração no Geo3D, V9990, árbitro, portas ou reset HDMI.
   As pendências restantes serão avaliadas após novo PnR.
   Nenhuma frequência ou funcionalidade deliberadamente reduzida.

## Verificação
Modelo local: 300000 comparações aritméticas bit-exatas, incluindo
wrap, magificação, modo 3 e marcador de fim; 23 estados alcançáveis
e 368 transições abstratas verificadas do READY.
Novo teste RTL compara todas as saídas da seleção V9968 contra v46,
antes e após a borda, por 320000 ciclos com fases, atributos, resets
e registros variados; verifica atividade de seleção e leitura.
Teste do árbitro/SDRAM conserva modelo SDRAM e verifica também a
equivalência do READY com o decode original em cada ciclo.
Mantém todas as regressões v46 e readback real V9990.
A duplicação aritmética pode custar área; verificar CLS e timing.
Icarus, Verilator e Gowin indisponíveis na preparação local; RTL
novo, PnR e hardware físico ainda não validados. Não gravar.
