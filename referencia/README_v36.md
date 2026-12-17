# WonderTANG Trinity v0.36 — AutoBoot (laboratório)
Execute bash medir.sh; envie RESULTADOS_TRINITY_V36.tar.gz.
Requer Icarus Verilog (iverilog e vvp); rodada rápida, sem Gowin,
sem recompilar os três núcleos pelo Verilator e sem firmware.

## Base v35 APROVADA
154793 transações completas, 582 pixels corretos, oito trocas,
quatro RUNs Geo3D, nenhum slot perdido. Log em referencia/geo_v35_aprovado.log.
Os RTL dos núcleos e memória permanecem intactos.

## Experimento de seleção e transição
Novo controlador de seleção no barramento lógico. O primeiro acesso
I/O endereçado a um VDP após reset ou rearmamento explícito escolhe
o proprietário da sessão. Antes de encaminhar a transação:
aguarda quiescência externa, reseta os dois VDPs, espera o árbitro
confirmar a troca e aguarda 32 clocks de estabilização. O árbitro
real v25 e o roteador real v22 são usados; VDPs e backend são modelos
simples nesta rodada, não os núcleos completos.
Teste: leitura/escrita de início, seleção V9990 e V9968/Geo3D,
portas alheias e MegaRAM 8Eh, rearmamento, atraso artificial de
quiescência e backend, sem transações antes do dono estar ativo,
sem duplicação, três mudanças efetivas e dez transferências.
Acesso ao outro VDP após a seleção gera conflict, sem ACK ou
mudança destrutiva; isso é diagnóstico no laboratório, não um
comportamento aceitável em firmware final.

## Limitações essenciais
A regra do primeiro acesso não identifica todos os jogos: sondagem
dos dois VDPs pode escolher o errado. Rearmamento é estímulo de
teste e não existe ainda no barramento físico. O host simulado segura
o pedido até ACK; a WonderTANG v1.01c não tem /WAIT implementado nesta
integração, portanto é preciso verificar a janela de resposta física
e a estratégia de detecção sem perder o primeiro acesso.
Quiescência é uma entrada externa; a integração física ainda precisa
derivá-la de cache/Geo/VDP/SDRAM e tratar IRQ/HDMI e resets.
Este teste não certifica compatibilidade de jogos nem cabe na FPGA
sem medição de área e timing. Não gravar. Sem remoção de recursos.
Testbench revisado estaticamente, não executado localmente.
