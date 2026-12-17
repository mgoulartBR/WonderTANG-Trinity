# WonderTANG Trinity v0.23 — VramAdapter Lab
**NÃO GRAVAR.** Simulação somente. Execute bash medir.sh na pasta.
Envie RESULTADOS_TRINITY_V23.tar.gz mesmo em caso de falha.

## v0.22 aprovado
672 transações RTL: 78 legado, 96 V9990, 498 alheias. Inclui a correção
de compatibilidade Icarus com o pacote BOARD_ID (lab fixo 1.01c).
Os motores v14 permanecem intactos.

## Memória
Tiny9990 apresenta endereços de byte de 19 bits já mapeados pelo
t9990_ram.sv e tamanhos DIN_SIZE de 3 bits. O controlador original
Tiny9990 usa SDRAM de 32 bits com burst de dois words. O controlador
WonderTANG original tem interface de um word sem ACK explícito de
escrita; não é possível simplesmente ligar ambos por mux.
O adaptador vram90_adapter.v preserva o protocolo e organiza:
- 8 bits (0): byte endereçado, data replicado, máscara DQM.
- 16 bits (1): metade alinhada do word segundo addr[1].
- 32 bits (2): word completo.
- 32_E (3) e 32_O (7): dois words contíguos no mesmo par, com
  lanes pares/ímpares intercalados, conforme SDRAM original.
- 4,5,6: comportamento default 8 bits de escrita do original.
- Leituras normais retornam word deslocado por addr[1:0] e zeros no topo,
  não apenas os bytes da largura solicitada, conforme original.
- Burst sequencial de 2 words: segundo word = primeiro XOR 1,
  inclusive se o primeiro estiver no índice ímpar.

Disposição proposta: V9968 bytes 000000–03FFFF; V9990 080000–0FFFFF.
Não divide a capacidade de 512 KiB do V9990 nem 256 KiB do V9968.
O teste usa RAM independente de 512 KiB e verifica endereços globais.
ACK_n desce na captura (core solta os strobes), sobe após done.
A interface abstrata exige done depois de accepted, e dados estáveis.
Refresh é encaminhado como pedido; prioridade e deadline ainda não
foram implementados.

## Testes
- 672 transações de barramento da v22 repetidas.
- 10306 operações de VRAM previstas: 256 dirigidas (modos, extremos
  de endereço e alinhamentos), 10000 aleatórias (escrita e readback),
  50 refresh. Backpressure e latência variáveis. Comparação de todos os
  bytes com um modelo independente ao final.
Icarus não instalado no ambiente de preparação; RTL aguarda seu teste.
Não é medição de throughput, nem prova de compatibilidade com jogos.

## Próximo
É necessário projetar um backend SDRAM que suporte burst de dois words
com DQM independentes, além do legado com seus prazos fixos. Fazer isso
com dois acessos independentes pode atrasar o V9990; não assumimos que
essa alternativa preservaria desempenho. A arbitragem de memória deve
manter deadlines de ambos e refresh; depois clock enables e seleção HDMI,
com nova medida de área e timing. Ainda não há bitstream Trinity válido.
