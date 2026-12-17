# WonderTANG Trinity v0.69 — ResetPhase45
Execute `bash medir.sh`; envie RESULTADOS_TRINITY_V69.tar.gz.
Uma rodada de sintese e PnR, sem novo bitstream para gravacao.
Todos os motores graficos continuam identicos a v66.

## Evidencia v68
Roteamento aprovado, clock principal 91.733 MHz, Geo 47.807 MHz.
Design exatamente igual a v66, mesmos resultados.
O relatorio completo confirma que a janela original de reset
atravessa a borda de descida, considerando os corners fast/slow.
Calculo: removal para a descida imediatamente posterior a subida
de lancamento = removal para descida anterior - 4.678 ns.
Canal | removal deslocado (fast) | recovery subida seguinte (slow)
CLK       -0.162 ns              +0.899 ns
B         -0.313 ns              +1.181 ns
G         -0.461 ns              +1.353 ns
R         -0.452 ns              +1.440 ns
Nao e seguro ignorar recovery, pois a transicao pode cair perto
da descida. v67 com DHCEN nao roteou; abandonado nesta revisao.

## Mudanca v69
A saida CLKOUTP do rPLL TMDS existente gera clock de reset de
213.75 MHz com +45 graus (aprox. 0.585 ns). Os 3 FF de reset
mudam para essa saida; FCLK, CLKDIV PCLK, VDP/Geo, SDRAM e MSX
permanecem com os clocks anteriores. Sem gating de FCLK.
Pelo guia oficial UG286E, PSDA_SEL 0010 e DUTYDA_SEL 1010
configuram fase de 45 graus e duty-cycle de 50% na saida ajustada.
DYN_DA_EN false usa configuracao estatica.
https://cdn.gowinsemi.com.cn/UG286E.pdf

Estimativa se os atrasos fisicos anteriores fossem preservados:
pior margem removal no intervalo posterior a descida +0.124 ns;
pior recovery antes da subida seguinte +0.314 ns. E apenas
uma estimativa, nao um signoff; novas rotas e jitter podem piorar.
Novas restricoes descrevem o clock de reset real, sem excecoes.
Relatorio inclui recovery/removal brutos e calcula margens de
janela fisica. STA pode continuar a marcar recovery na borda
nominal anterior; nao declararemos sucesso sem verificar ambas
as bordas, todos os dominios, tolerancia de fase e margem efetiva.
O cruzamento para o primeiro FF sincronizador tambem permanece
visivel. Nao ha mudanca de velocidade dos clocks de video.

## Validacao
Comparacao byte a byte confirma RTL dos motores identico a v66.
Script de diagnostico testado no relatorio v68; sintaxe e ZIP
verificados. Novo clock e PnR ainda nao testados localmente.
Apenas Gowin por padrao; `bash medir.sh --full` repete todos os
testes, inclusive Verilator, se desejado.
Nao gravar. Integracao de video/barramento e hardware pendentes.
