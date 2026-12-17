# WonderTANG Trinity v0.55 — ReadRetiming

Execute `bash medir.sh` e envie `RESULTADOS_TRINITY_V55.tar.gz`.
NÃO GRAVAR.

## Resultado medido v54
PnR e regressões funcionais completas (incluindo real90) aprovados.
18603/20736 Logic, 10060/10368 CLS, 9213/15915 FF, 43/46 BSRAM,
9/24 DSP. Fmax principal 75.741 MHz, Geo 42.344 MHz. Resumo:
84 endpoints setup principal, 1 Geo, 4 DVI. Tabela global 104
caminhos setup negativos (84 principal, 19 SDRAM, 1 Geo); zero hold.
Recovery DVI: 4 negativos; PR1014 clk27m_d ainda presente.
Gargalo anterior do cálculo de visibilidade não aparece entre os
104 negativos, e hold Geo resolvido. Porém a distribuição física
piorou outros caminhos. v53 permanece melhor referência de timing.

## Alteração v55
Adaptador V9990: o backend não-pipelined atual garante READY
um ciclo antes de DONE e captura os dois beats SDRAM antes da
subida de DONE. Reutiliza-se o registrador held já existente para
capturar o dado decodificado nessa borda, em vez de combinar
dout diretamente com os dados da SDRAM durante DONE.
Assim a saída está registrada durante todo o ciclo de conclusão.
Não se altera ACK, número de ciclos de acesso, pedidos, refresh,
escritas, endereços, mapeamento ou profundidade de memória.
A V9968 mantém o caminho de leitura direta e seus slots de 8 clocks.
Somente funciona com o contrato READY->DONE do backend atual;
não é adaptador genérico para backends com filas/pipeline.

## Validação
Modelo local: 100000 transações de leitura/escrita/refresh, com
comparação antiga/nova por etapa, aprovado. A suíte de memória
agora instancia em paralelo a versão v54, comparando dados,
ACK, pedido, endereço, máscaras e sinais ciclo a ciclo no mesmo
backend físico simulado e exige captura antecipada para cada DONE
de leitura. Mantém verificação de latência e readback real90.
RTL e Gowin novos não foram executados localmente.
Não modifica clocks, pinagem ou SDC. DVI, caminhos residuais de
setup e validação física MSX ainda pendentes.
