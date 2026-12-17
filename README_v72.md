# WonderTANG Trinity V72 — RouteSlotWait

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V72.tar.gz.
NÃO GRAVAR. Apenas PnR de laboratório.

## Resultado V71
- BUS_INTEGRATION PASS 672, AUTO_BOOT PASS 10, SLOT_WAIT PASS 1030.
- Primeiro acesso preservado no modelo, WAIT assert após 7 clocks;
  primeira transação até 100 clocks no cenário simulado.
- Síntese passou; placement terminou; routing PR0004 (417 redes).
- 18700/20736 Logic, 10057/10368 CLS, 43/46 BSRAM.
- Não há relatório de timing porque routing falhou.
Os logs da execução V71 do usuário estão em relatorios/v71.

## Experimento V72
Nenhuma mudança no RTL, pinos, SDC, clocks ou projeto de V71.
Todos os arquivos de entrada são conferidos contra SHA-256 da V71.
Em cópias temporárias roda inicialmente P2/R1; em caso específico
de falha por redes não roteadas, tenta P0/R1. Para ao primeiro sucesso
de PnR ou erro de outro tipo. Algoritmos já aceitos pelo Gowin do
usuário na V60; não há garantia de resultado para este netlist.
`bash medir.sh --single` faz apenas a primeira tentativa.
Sem simulações repetidas, pois nenhuma fonte mudou.
`bash medir.sh --dry-run` valida arquivos de projeto sem Gowin.
Cada tentativa tem logs, relatórios e diagnóstico próprio de reset.
Nenhuma imagem de programação é retida nas cópias temporárias.
A V70 continua referência física anterior; V71 referência de barramento.

## Pendências
V71 ainda não foi testada em hardware real. A latência elétrica
de /WAIT, quiescência, reset HDMI e conversão de vídeo V9990
permanecem abertas. Não sacrifica funções; ainda não certifica
compatibilidade de jogos. Roteamento bem-sucedido não é signoff.
