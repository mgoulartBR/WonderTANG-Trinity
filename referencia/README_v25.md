# WonderTANG Trinity v0.25 — MemoryArbiter Lab

Execute bash medir.sh e envie RESULTADOS_TRINITY_V25.tar.gz, mesmo se falhar.
Simulação apenas; não sintetizar ou gravar.

## v0.24 aprovada
672 operações de barramento, 10306 VRAM, 2084 SDRAM.
Primeiro read em 7 ciclos, conclusão até 10 ciclos no modelo.

## v0.25
Liga o adaptador V9990 v23 e o controlador SDRAM v24 através de um
árbitro de proprietário exclusivo. A V9968 não tem backpressure no
barramento VRAM e pode emitir pulsos com distância de oito clocks de
85.5 MHz; uma fila genérica poderia causar atrasos e corrupção visual.
O árbitro não adiciona registro à requisição ou resposta da V9968.
Distingue o proprietário da primeira leitura do proprietário do done
atrasado, inclusive quando o próximo acesso começa junto do done anterior.
A troca exige pedido de modo, autorização externa de fronteira segura,
adaptador V9990 ocioso, nenhum pedido corrente e SDRAM sem operação
pendente. O modo de reset é V9968. Um pulso legado perdido enquanto
ativo aciona erro persistente; não é ocultado nem repetido tardiamente.
O modo inativo não recebe serviço VRAM. Não há ainda congelamento dos
motores ou detecção automática real; a fronteira segura é simulada.
Não é uma solução para uso dos dois VDPs simultaneamente.

Partições preservadas: V9968 000000–03FFFF; V9990 080000–0FFFFF em bytes.
Testa 2080 solicitações legado (1024 writes, 1024 reads, 32 refresh),
2088 V9990 (1024 writes, 1032 reads, 32 refresh), 16 trocas de modo,
máscaras, 262144 words comparados, 8 clocks entre slots legado sem refresh,
16 clocks no refresh. O teste é de integração com o modelo funcional de
SDRAM v24, não modelo de fabricante; não comprova timing elétrico,
desempenho de vídeo do Tiny9990, preservação de estado de motor inativo
ou compatibilidade de jogos. Mantém regressões v22–v24.
Icarus não disponível localmente; aguarda execução na máquina do usuário.

## Próximos passos
Se passar, validar o padrão de requisições dos motores reais, refresh
periódico e quiescência/retomada segura; só então integração do seletor
automático no top físico, timing e testes reais de jogos.
