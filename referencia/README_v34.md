# WonderTANG Trinity v0.34 — RefreshAlignment

Execute bash medir.sh; envie RESULTADOS_TRINITY_V34.tar.gz mesmo em falha.
Verilator --binary --timing; sem síntese, sem firmware.

## Evidência v33
Compilou; 2 trocas, 16921 requisições V9990 atendidas, nenhum
slot V9990 perdido; Geo RUN 01: drawn=4 skipped=0 culled=0 LINE=4.
Falhou em legacy slot missed depois desse RUN, antes de concluir
todos os testes de pixels, sólidos e texturas.

## Hipótese e correção candidata
No código original, pre_vram_refresh dispara em half_count=384
e o pulso de refresh chega ao backend na fase horizontal 1.
Os acessos normais chegam nas fases 2 e 10; entre fase 10 e
fase 1 da próxima janela há apenas 7 clocks, mas o backend exige
8 clocks para acesso normal. Com carga do cache/Geo3D, esse
espaço pode ser ocupado, causando a perda de slot.
Alteração única de RTL: half_count=385 em vdp_timing_control_ssg.v,
alinhando o refresh à fase 2 e mantendo o bloqueio de acesso
CPU/comando durante a janela de refresh. Não modifica o período
de refresh, a quantidade de VRAM ou os comandos gráficos.

## Teste
Mantém os testes e todas as asserções da v33, registra fase, estado
SDRAM, dono e requisição anterior em caso de falha, além de verificar
a fase do refresh e registrar todos os pixels.
A compilação pode usar até 8 tarefas (JOBS=4 bash medir.sh para limitar).
Meta: PASS GEO_SHARED_MEMORY switches=8, geo_runs=4, accepted=done.

A hipótese foi verificada por leitura do RTL e modelo de fase,
não por nova simulação integral local (Verilator indisponível).
A falha também pode envolver outra condição de arbitragem; os
novos logs permitem confirmá-la. Mesmo um PASS não comprova
timing elétrico, ocupação, seleção automática, HDMI, nem todos
os jogos. Não gravar. Licença Hara preservada.
