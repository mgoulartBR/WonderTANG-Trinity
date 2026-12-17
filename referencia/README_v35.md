# WonderTANG Trinity v0.35 — Persistence

Execute bash medir.sh; envie RESULTADOS_TRINITY_V35.tar.gz, inclusive em falha.
Requer Verilator --binary --timing. Não sintetiza nem produz firmware.

## Evidência da v34
Realinhamento do refresh permitiu 4 RUN Geo3D completos:
- aramado: 4 LINE;
- sólido e iluminado: 17 LINE por RUN;
- texturizado: 17 LRMM.
30 amostras de pixels corretas; índices altos 300..303; 8 trocas
entre VDPs; zero perda de slot V9990 e nenhuma nova falha de slot V9968.
A verificação final de persistência falhou em x48,y48:
a escrita de teste 3000h..303Fh sobrepôs o pixel 3030h,
cujo valor observado F1h = C1h XOR 30h.
Este erro é explicado pela própria escrita do testbench.

## v35
Nenhuma mudança no RTL dos núcleos ou do controlador desde v34.
Move o padrão de teste Screen 8 para 5000h..503Fh (linha 80),
distinto do destino Geo (linhas 40..56) e da fonte (100..116).
Confere pixels da fonte/destino ao retornar ao V9968 e, ao final,
225 pixels interiores, 289 pixels da fonte e 34 pixels externos.
Mantém os demais critérios v34, acrescentando contagem total exata
de 582 pixels, 38 LINE, 17 LRMM, 4 RUNs e 8 alternâncias.
Meta: PASS GEO_SHARED_MEMORY com accepted=done.
O teste é novo e não foi executado localmente (sem Verilator).
A textura é uniforme, não valida toda a interpolação UV.
Seleção automática, timing elétrico, HDMI, capacidade da FPGA e
compatibilidade integral com jogos ainda não demonstrados.
Não gravar firmware. Licenças originais preservadas.
