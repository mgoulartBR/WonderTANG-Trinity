# WonderTANG Trinity v0.26 — RealCoreTrace

bash medir.sh; envie RESULTADOS_TRINITY_V26.tar.gz mesmo se falhar.
Precisa Icarus e Verilator com --binary --timing (mais g++/make).
Não sintetiza, não gera firmware.

## v25 aprovada
4168 operações, 16 trocas, 8 clocks entre slots legado, max90=13;
672 barramento, 10306 adaptador, 2084 backend passaram. Todos mantidos.

## Dois novos diagnósticos com RTL dos VDPs
- V9968: instância completa do vdp (cache_bits=1, configuração da
  prova de área), escrita de registradores e 64 bytes via CPU, modos
  SCREEN 5 e 8, 600000 clocks cada. Conectado ao árbitro e controlador
  SDRAM v24, com modelo de comandos v24. Confere dados lidos e
  registra cadência, pedidos perdidos, refresh, sprite e background.
  Os contadores são cumulativos. Não renderiza imagem, Geo3D não
  conectado nesta rodada.
- V9990: instância completa do Tiny9990 com seu timing e RAM scheduler,
  adaptador v23 e backend abstrato de latência calibrada. Testa P1,
  P2, B1 e B3 com períodos 8, 12, 16 clocks, mais B4 (14 MHz) com
  períodos 12 e 18; cenário idealizado de latência 2 compara com 8
  (refresh 10). O estímulo de RAM_REQ é experimental, não reprodução
  do clock original da placa. Registra slots de vídeo ou refresh em
  que o scheduler ainda estava ocupado. Slots VC ocupados podem ser
  ociosos, portanto não equivalem necessariamente a perdas.
  Não altera motores e não ajusta o clock físico.
- PASS REAL*_TRACE indica diagnóstico concluído, NÃO aprovação de
  desempenho: verificar missed, busy_video, busy_refresh, WARN e
  max_refresh_gap. Não ocultar perdas atrasando os clocks de vídeo.
  Perfis com pouca cobertura ou slots perdidos motivam redesenho.

## Pendências
Ainda falta fechar timing físico da SDRAM, retenção/refresh conforme
memória real, sincronização e quiescência dos motores, seleção
automática sem falsos positivos, HDMI e recursos/PNR integrados.
Nenhuma conclusão sobre jogos reais. Sem simuladores locais, execute
na máquina do usuário. Não gravar.

## v26b: correção do ambiente de simulação
A v26 confirmou 16954 acessos V9968, todos aceitos após inicialização.
O sticky=1 é suspeita de refresh durante inicialização (não comprovado).
Verilator não encontrou SDPB e DPB. Adicionados modelos comportamentais
locais para os únicos modos utilizados (SDPB 32-bit, DPB 8-bit),
exclusivos para o diagnóstico. Não são modelos oficiais Gowin e não
validam colisões, reset ou temporização do hardware. Nenhum RTL de
produção alterado. Execute **bash medir90.sh** para rodar só V9990 e
envie RESULTADOS_TRINITY_V26B.tar.gz. Não precisa repetir V9968.
