# WonderTANG Trinity v0.49 — WindowPrefetch

Extraia e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V49.tar.gz` mesmo em falha. NÃO GRAVAR.

## Resultado medido v48
Todas as regressões RTL passaram, incluindo heap de sete faces (7
descidas, 7 movimentos, 42 escritas), ponte Geo (2565 leituras,
4106 escritas por fase, max_wait=6), V9968 (644096 verificações,
1737 ciclos overmap), SDRAM e sprite V9990. Síntese completou.
PnR falhou PR0004: 447 nets sem roteamento. 19182/20736 Logic,
10155/10368 CLS, 9489/15915 registros, 43/46 BSRAM, 9/24 DSP.
Não houve relatório de timing completo nem regressão real readback
V9990 após PnR. A ocupação de 98% CLS é um sinal de congestão, não
uma prova de que a única causa seja falta de recursos.
Preservados relatórios v48 e último PnR completo v47.

## Alteração v49
Mantém integralmente as alterações Geo3D/ponte da v48.
O compositor V9990 mantém RAM versionada com todos os 78 bits por
entrada e os 16 slots. Na v46..48 era registrado o payload completo
de 78 bits mais 17 bits de estado dinâmico por banco (95 bits).
Agora antecipa só a janela de 8 bits, X de 10 bits, offset de 7 bits
e os 4 bits de cor/prioridade (=29 bits por banco).
São 264 bits a menos de registros nominalmente; o ganho real de
LUT/CLS precisa ser medido. Bypass do payload reduzido a 22 bits.
Padrões completos permanecem na RAM e não são truncados. A janela
muda com a posição e preserva qualquer alinhamento cursor/sprite,
o fim do padrão, cargas simultâneas, metadados, prioridade e modo.
Sem alteração nos quatro ciclos por dot, contrato de cargas, clocks,
VDP V9968 ou demais módulos. O mux de janela foi movido antes
do registro, podendo afetar timing nessa etapa; medir sem relaxar SDC.
O objetivo imediato é restaurar roteabilidade, não mascarar falhas.

## Verificação
Modelo local: 111036 clocks, 15700 dots, 84073 cargas,
444144 comparações de janela/posição/metadata, PASS.
Conservadas todas as regressões v48, inclusive overmap e heap.
Icarus/Verilator/Gowin não disponíveis na preparação local:
RTL novo, timing e área ainda precisam ser medidos pelo usuário.
O resultado v47 segue como último desenho roteado, mas não
aprovado para hardware. Não gravar.
