# WonderTANG Trinity v0.43 — StreamGeometry

Extraia e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V43.tar.gz` mesmo em falha. NÃO GRAVAR.

## v42: resultado medido

- Todos os testes RTL passaram: Geo3D diferencial (135164 ciclos,
  7275 bytes de comandos, zero divergências); CompactBlit (200000),
  FIFO nas duas variantes, árbitro, auto boot e ponte Geo em duas fases.
- Gowin: 19587/20736 Logic, 10211/10368 CLS, 9112/15915 registradores,
  43/46 BSRAM, 9/24 DSP. Redução de 476 Logic e 88 CLS frente à v41.
- Roteamento falhou (1047 nets). Não há timing final nem regressão
  real V9990 desta revisão. Roteamento depende também da topologia,
  não somente de quantos LUTs foram usados.

## v43

Mantém a v42 como base. Reorganiza a redução da profundidade, flags de
rejeição e extremos Y de cada face para coincidir com as quatro leituras
de vértices já existentes, em vez de manter todas as profundidades/flags
e calcular quatro vértices simultaneamente. A soma continua em 18 bits
com sinal, suficiente para quatro profundidades signed de 16 bits.
Mantém o estado D_YR0 e a mesma quantidade de ciclos.
Compartilha as três somas mutuamente exclusivas de interseção X/U/V
num somador de 20 bits, sem mudança de precisão.
No transformador, compartilha a soma/subtração e saturação de X/Y
e aproveita o bit de empréstimo da subtração para a comparação
do divisor. Preserva o algoritmo, etapas e largura dos operandos.

Nenhuma mudança intencional nos modos, comandos, capacidade da RAM de
modelo, VRAM, clock, desempenho em ciclos, protocolo ou mapa de portas.
Continua valendo a regra original de não escrever configuração/modelo
Geo durante RUN.

## Validação

- Modelo Python local: 100000 casos de redução e comparação, 400000
  combinações de projeção; PASS.
- Teste RTL diferencial Geo completo contra a referência v41: mantido e
  ampliado com verificação intermediária de profundidade, limites Y e
  flags, faces de diferentes profundidades e rejeição no plano próximo.
- Novo teste RTL diferencial do transformador com 1200 configurações e
  vértices, incluindo casos extremos, comparação de saídas/estado por
  ciclo e do comparador/subtrator no divisor.
- Mantém todos os testes rápidos aprovados na v42. Só sintetiza se
  todos passarem. Após PnR bem-sucedido, roda regressão do V9990 real.
- O arquivo de retorno contém logs e relatórios, sem firmware.
- Icarus, Verilator e Gowin não disponíveis localmente: os novos testes
  RTL e economia real de área/roteamento/timing ainda não foram medidos.
  Não se deve confundir aprovação matemática com aprovação de hardware.
- Ainda pendentes regressão integrada da candidata, validação física
  WAIT, vídeo, timing e cartucho real. NÃO GRAVAR.
