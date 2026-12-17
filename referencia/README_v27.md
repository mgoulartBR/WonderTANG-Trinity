# WonderTANG Trinity v0.27 — FastVRAM

Execute bash medir.sh. Envie RESULTADOS_TRINITY_V27.tar.gz mesmo se falhar.
Requer Icarus e Verilator (ja instalados). Não gera firmware.

## v26b
19 perfis Tiny9990 executados. Com latência backend 8 ciclos, 8/12 slots
perdem acessos. Com 16 (21 MHz) e 18 (14 MHz) não houve perdas observadas,
mas a menor frequência de slots pode reduzir banda para CPU/comandos.
V9968 16954 solicitações aceitas, zero perdas após init. Sticky init
ainda precisa investigação. Não repetir a simulação longa da V9968.

## v27
Novo adaptador experimental com caminho direto da requisição quando
backend pronto e ACK/dados combinacionais durante done; captura o
payload quando backend não pronto e conserva o resultado ao término.
Preserva endereço, máscara, ordem de burst e partições.
Economiza até dois clocks no protocolo atual, sem alterar motor gráfico.
A nova lógica deverá passar timing físico; ainda não sintetizada.

- 10306 operações do teste de adaptador sob backpressure.
- 4168 operações + 16 trocas com árbitro e SDRAM v24, usando o novo
  adaptador. Comparar max90_cycles com v25 (13).
- 19 perfis com o Tiny9990 completo e adaptador novo, 8/12/16 ou 12/18,
  latência 8 e refresh 10: comparar busy_video e busy_refresh da v26b.
- Latência 5 é cenário hipotético para determinar meta de controlador,
  não uma realização de SDRAM física (inclusive refresh idealizado).
- Após a fase de vídeo, por perfil: escrever e reler 32 bytes via
  porta CPU P0 com WAIT, verificar dados e registrar total/max wait.
  Perfis que falham continuam para diagnóstico; PASS ...TRACE confirma
  conclusão da execução, não ausência de perdas ou desempenho.
- Modelos de RAM Gowin não oficiais, apenas funcionais. Mantidos.
- Não testa comandos gráficos completos, timing elétrico, HDMI nem
  execução de jogos; a meta é evitar reduzir capacidades e banda.

Nenhuma alteração na árvore rtl de produção. Não usar para gravação.
