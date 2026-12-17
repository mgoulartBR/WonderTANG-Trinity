# WonderTANG Trinity v0.48 — HeapParallel

Extraia e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V48.tar.gz` mesmo em falha. NÃO GRAVAR.

## Resultado medido v47
Todas as regressões passaram: V9968 640000 comparações, SDRAM READY
65226 consultas, incluindo readback real V9990 em modelo funcional.
PnR completo: 19063/20736 Logic, 10146/10368 CLS, 9477/15915 FF,
43/46 BSRAM e 9/24 DSP. Fmax principal 80.690 MHz, Geo 40.341 MHz.
Resumo do Gowin: 28 endpoints setup (11 principal, 13 Geo, 4 DVI),
zero hold. IMPORTANTE: relatório detalhado global inclui 35 caminhos
setup (não inclui todos os checks DVI) e 2 hold de clk85m para clk42g.
v46 tinha 69 setup e 6 hold nas mesmas tabelas globais, apesar de
resumo de hold zerado. A decisão precisa considerar todos os checks,
inclusive reset OSER10 e SDRAM de meia fase, não apenas o resumo.
O principal gargalo passou para smem -> comparação heap -> st/hole.
Referências e relatórios v47 preservados.

## Alterações v48
- Geo3D: ordenação do heap por profundidade/id. Durante H_DN2,
  calcula se o primeiro filho precede a entrada; em H_DN3, compara
  o segundo diretamente com a entrada e com o primeiro, em paralelo.
  O melhor filho precede a entrada quando pelo menos um filho
  existente a precede. Elimina a cadeia de comparação -> mux ->
  comparação. Preserva desempate, memória, estados, ciclos,
  comandos e número de faces; nenhuma redução de capacidade.
- Ponte CPU -> Geo3D: bundle de dados/seleção/req é registrado
  na borda de descida do clock rápido antes da amostragem Geo.
  Mantém busy/ack e resposta de leitura no ciclo de aceitação.
  Com as bordas de subida alinhadas do PLL não acrescenta ciclo
  de destino à semântica ideal. A espera da ponte pode variar na
  simulação com fase distinta; mede-se max_wait nos dois ensaios.
  Nenhum false path acrescentado. A ponte de comandos Geo -> VDP
  permanece igual: zero hold nessa direção na v47.
- Reforço de testes: comparação de todas as escritas no heap e
  cenário de sete faces (desempate, profundidades diferentes,
  filhos existentes e movimento). V9968 inclui cenário dirigido
  de overflow de sprites que não ocorreu no estímulo v47.

## Verificação
Modelos locais PASS: 500000 decisões exatas do heap, inclusive
empates/limites, 2500 requisições em cada fase testada, sem perda
ou duplicação. Mantém regressões anteriores e exige cobertura
dos novos cenários. Novos RTL e PnR ainda não validados localmente
(Icarus, Verilator e Gowin indisponíveis).
HDMI OSER10, caminhos SDRAM de meia fase e gargalos residuais
dos núcleos permanecem a avaliar. Nenhuma alteração de clock ou
pinagem, nem relaxamento de SDC. NÃO GRAVAR.
