# WonderTANG Trinity v0.54 — ParallelRange

Extraia, execute `bash medir.sh` e envie `RESULTADOS_TRINITY_V54.tar.gz`
mesmo em falha. NÃO GRAVAR.

## Resultado v53
PnR completo e todas as regressões realizadas passaram; readback real90:
6 perfis, 71 comandos, 10368 bytes, 308 verificações P2, zero erros
de pixel (modelo funcional). 18641/20736 Logic, 10072/10368 CLS,
9212/15915 FF, 43/46 BSRAM e 9/24 DSP.
Fmax principal 79.509 MHz; Geo 52.373 MHz. Resumo 6 endpoints setup
principal + 4 DVI. Tabela global: 16 caminhos setup negativos
(6 principal, 9 SDRAM, 1 reset DVI), 1 hold Geo ACK (-0.059 ns).
Recovery: 4 caminhos de reset OSER10. PR1014 clk27m_d ainda presente.
Pior setup principal -0.881 ns (V9968 seleção de sprites/overmap).

## Alterações v54
1. V9968, visibilidade em modo 3: substitui subtração seguida de
   comparação de altura por intervalo circular de 10 bits. A altura
   zero continua significando 256. Calcula-se fim=Y+altura, com carry
   de 11 bits; o pixel é comparado simultaneamente a Y e ao fim.
   Sem wrap: pixel>=Y && pixel<fim. Com wrap: pixel>=Y || pixel<fim.
   Os modos clássicos, delta para atributo Y, contagem, prioridades,
   registradores e latências permanecem intactos. Objetivo: encurtar
   caminho screen_pos_y -> enable de overmap; possível custo de área.
2. Geo3D: ACK estável é capturado na borda de descida rápida,
   tal como os comandos da v50. Não altera o protocolo toggle;
   nas fases desalinhadas pode adicionar um clock rápido à resposta.
   Corrige estruturalmente a transferência de bordas coincidentes,
   sem false path. STA deve confirmar setup/hold.

Clocks, pinagem, capacidade e SDC não foram alterados. V9990 v53
preservada. SDRAM, reset DVI e aviso de clock ainda pendentes.

## Validação local
300000 comparações da função completa e 1572864 testes de fronteira
do intervalo circular para todos os pares origem/altura passaram.
Modelo de toggle: quatro relações de fase, 2499 eventos por fase,
sem perda/duplicação e máximo um ciclo rápido adicional.
RTL/PnR novos não executados aqui (Icarus, Verilator e Gowin
indisponíveis). Suíte do usuário preservada, inclusive aproximação
funcional da V9990. Não é firmware liberado.
