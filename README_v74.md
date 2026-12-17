# Trinity V74 — VideoBridgeLab

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V74.tar.gz.
Teste de simulação curto, independente do Gowin; não gera firmware.

V73: BUS_INTEGRATION, AUTO_BOOT, SLOT_WAIT e SLOT_GOLD (26637 ciclos)
passaram. PnR completo: 18642/20736 Logic, 10077/10368 CLS,
43/46 BSRAM, 85.560 MHz principal, 53.895 MHz Geo. Setup/hold
resumo zero, porém reset OSER10 ainda com recovery negativo.
Relatórios preservados em referencia/ e relatorios/v73.

## Escopo desta rodada
Novo controlador de buffers para converter a saída nativa de baixa
varredura progressiva do T9990. Usa externamente o mesmo RTL de RAM
de linha do V9968 (dois bancos 1024x24, duas etapas de leitura).
Controlador captura uma linha no banco A enquanto lê a anterior duas
vezes no B, alternando os bancos. Um DDA inteiro converte a largura
visível para 800 pixels (nearest-neighbor, nenhum pixel fonte perdido).
Com 85.5MHz: 5472 clocks/linha nativa, duas meias-linhas de 2736 clocks,
1368 pulsos de pixel cada. HS negativo, VS negativo atrasado uma linha.
São 4 geometrias do t9990_timing, incluindo bordas: 284,384,568,768.
A saída DE vem da região de imagem convertida, nunca do Ys.
Teste sintético: 28 linhas, 19200 pixels comparados, 6012 escritas,
incluindo linhas em branco, troca de bancos, sync e cada pixel.
Modelo DDA executado localmente; Icarus indisponível neste ambiente.

## Limites / próximo passo
Isto é um laboratório, não mudança no board_probe nem no VDP.
Os estímulos reproduzem geometrias do timing RTL, mas não são o
T9990 real. O próximo passo é alinhar DCLK_EN/RGB/HD/VD/HS/VS
do seletor real e implementar a multiplexação dos buffers existentes.
Interlace, B5/B6 (já marcados unsupported no tiny9990 de origem),
timing de modos especiais e tolerâncias do HDMI não estão aprovados.
Não se remove nenhuma função dos núcleos. V73 preservada byte a byte
em rtl/ e no top; nada gravar. O modelo de vídeo não valida /WAIT elétrico.
