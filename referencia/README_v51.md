# WonderTANG Trinity v0.51 — FusedFIFO

Extraia o ZIP e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V51.tar.gz` mesmo em falha. NÃO GRAVAR.

## Resultado medido v50
Regressões RTL isoladas e modelos aprovados, incluindo Geo3D -> VDP
(11 bytes corretos em ambas as fases), sprites V9990, FIFO, projeção,
visibilidade e árbitro. PnR falhou com 98 redes não roteadas;
18996/20736 Logic, 10156/10368 CLS, 9236/15915 FF, 43/46 BSRAM, 9/24 DSP.
Sem relatório de timing final; readback real90 não foi executado.
Relatórios e código anterior preservados. v49 permanece referência
física roteada (75.373 MHz principal, 52.468 MHz Geo), sem timing fechado.

## Alteração única de RTL
FIFO V9990: funde a rotação de leitura de 32 bits e o deslocamento
de alinhamento em um único rotador. A seleção do banco continua
dependendo de r_ptr original. A rotação efetiva de quatro bits é
(r_ptr[3:0] - DEQUEUE_SHIFT) mod 16.
Os campos fora do alcance do deslocamento continuam retidos pelos
enables originais. Não se altera o armazenamento, os contadores,
o caminho de escrita, os modos de cor, a ordem dos 32 slots ou a
latência da FIFO. Espera-se eliminar uma rede de deslocamento variável
de 32 bits em troca de um subtrator de 4 bits.
O ganho real de área/timing depende do mapeamento Gowin.

Mantidas as mudanças de sprites e ponte Geo da v50. Sem alterações
nos clocks, restrições SDC, pinagem, capacidade de memória ou seleção
de VDP. Não é firmware liberado.

## Verificações
- Modelo independente: 149152 casos aprovados: 512 pares
  ponteiro/deslocamento x 96 bits de base e 100000 casos aleatórios.
- Teste RTL FIFO mantém comparação com v37 em 100000 ciclos,
  tanto com quanto sem TEST; agora exige cobertura dos 512 pares
  ponteiro/deslocamento em leituras habilitadas. Modelo da sequência
  pseudoaleatória confirmou que essa cobertura é atingível.
- Restante da suíte v50 preservado, inclusive readback completo quando
  PnR concluir. Não foi compilado RTL nesta máquina (Icarus, Verilator
  e Gowin indisponíveis). Não se afirma fechamento de timing.
