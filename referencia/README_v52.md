# WonderTANG Trinity v0.52 — RouteRecovery

Extraia e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V52.tar.gz` mesmo em falha. NÃO GRAVAR.

## Resultado v51
Todos os testes RTL realizados passaram, incluindo 100000 ciclos do
FIFO com e sem TEST, com cobertura de 512 pares ponteiro/deslocamento.
Modelo FIFO passou 149152 casos. PnR não concluiu: 339 redes não
roteadas. Readback real90 não foi executado.
18681/20736 Logic, 10110/10368 CLS, 9236/15915 FF, 43/46 BSRAM,
9/24 DSP. Redução versus v50: 315 Logic e 46 CLS.
Utilização CLS 97,51%. v49 teve PnR completo, mas timing insuficiente.

## Estratégia v52: recombinação das revisões aprovadas
- Sprites V9990: restabelece exatamente a cache compacta v49
  (fonte já validada RTL e roteada naquela versão). Reverte apenas a
  especulação de endereço/enable v50, não a função dos sprites.
  O sinal launch foi alocado em LW no relatório v49, e em PRIMARY nos
  relatórios v50 e v51; isto é um indício de mudança no mapeamento,
  não prova de causalidade quanto às falhas de roteamento.
- Preserva FIFO fundido v51, com todos os modos, latência e capacidade.
- Preserva ponte Geo3D v50, validada nas duas fases com os 11 bytes
  de comando.
- Não altera nenhuma outra fonte RTL, clocks, pinagem, memória ou SDC.
- Reexecuta a suíte inteira. Ao concluir PnR, realiza readback real90.
  Sem timing final não há liberação para testar firmware físico.

## Validação local
Modelos: 111036 clocks, 15700 dots, 84073 loads, 444144 verificações
de prefetch de sprites; FIFO 149152 casos. Passaram.
RTL v51 tem regressões aprovadas, e fonte dos sprites v49 previamente
validada, mas a recombinação v52 ainda precisa de validação conjunta
no ambiente do usuário (Icarus, Verilator e Gowin indisponíveis aqui).
Relatórios e fontes de referência preservados.
