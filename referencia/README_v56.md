# WonderTANG Trinity v0.56 — LocalReset

Execute `bash medir.sh` e envie `RESULTADOS_TRINITY_V56.tar.gz`.
NÃO GRAVAR. Candidato de medição, não firmware de uso.

## Resultado medido v55
Todos os 14 processos de teste terminaram com código zero. Adaptador
de memória: 65227 verificações e 1032 leituras antecipadas, equivalência
RTL aprovada. Regressão real90: 6 perfis, 71 comandos, 10368 bytes,
308 verificações P2, zero erros de pixel em simulação.
18570/20736 Logic, 10075/10368 CLS, 9213/15915 FF, 43/46 BSRAM,
9/24 DSP. Fmax principal 75.998 MHz, Geo 48.756 MHz.
Resumo: 75 endpoints de setup principal e 4 DVI, zero hold.
Tabela global: 76 caminhos negativos setup, nenhum entre as fases
da SDRAM (19 na v54). Permanecem 4 recovery DVI e PR1014.
v53 ainda é a melhor referência de timing principal (79.509 MHz).

## Alteração v56
Os 27 caminhos de setup de mode90 até os resets dos registradores
de meia fase do Geo3D passam pela combinação global de reset.
A v56 registra o reset no domínio rápido, antes dos três toggles
de meia fase (req, ack, cmd). Remove exclusivamente 24 controles
de reset redundantes dos registradores de payload: seus dados
só são consumidos quando o toggle correspondente sinaliza evento.
Os próprios toggles e receptores continuam resetados. O pipeline,
protocolo, latência durante operação normal, geometria, comandos,
memória, clocks, SDC e pinagem permanecem iguais.
Contrato: reset sustentado por ao menos quatro clocks rápidos,
sem tráfego durante reset e durante a estabilização (32 clocks
rápidos na FSM atual). Não pretende suportar pulsos arbitrariamente
curtos ou troca de modo com transação em voo.

## Validação
Mantém todos os testes anteriores. Acrescenta oito ciclos de reset
partindo de paridade não zero req/ack e inicialmente cmd. Exercita
diferentes fases de asserção/desasserção, duração 4 a 7 clocks,
verifica toggles zerados, nenhuma escrita fantasma no VDP, leitura
de ID/XCTRL e escrita/leitura após cada reset. Exige aprovação nas
duas fases de clock do teste Geo.
RTL e Gowin v56 ainda não executados localmente. Os resultados
determinarão se o novo reset local realmente melhora o timing.
DVI, demais caminhos de setup, integração elétrica com MSX e
compatibilidade física dos jogos continuam pendentes.
