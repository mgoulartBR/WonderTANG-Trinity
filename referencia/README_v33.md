# WonderTANG Trinity v0.33 — GeoSharedMemory

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V33.tar.gz mesmo em falha.
Requer Verilator com --binary --timing. Não sintetiza nem gera firmware.

## Base aprovada
v32: 8 alternâncias controladas, 148853 transações aceitas e concluídas,
nenhum slot perdido no teste V9990, persistência e isolamento das VRAMs.
Log em referencia/dual_core_v32_aprovado.log.

## Teste v33
Mantém os dois VDPs reais, controlador SDRAM burst split, adaptador,
árbitro e os testes v32. Acrescenta o geo3d_bus e geo3d_engine reais
(MODEL_AW=10, 1024 entradas), relógio do motor dividido por dois,
e caminho de comandos externo do V9968.

- Ativa V9968 pelas portas de extensão e verifica ID Geo 20h, XCTRL A0h/A1h.
- Desenha quadrado aramado de quatro arestas por LINE e verifica pixels.
- Exercita modelo estendido com vértices 300..303 e face 300.
- Preenche a face e verifica cores com iluminação em dois sentidos.
- Texturiza a mesma face via LRMM, textura constante de 17x17.
- Verifica contadores DRAWN/SKIPPED/CULLED e tipos de comandos.
- Retorna ao V9968 após alternâncias e relê a textura e o resultado.
- Preserva os scoreboards v32 e impede troca enquanto Geo/CE ocupados.

Meta: PASS GEO_SHARED_MEMORY switches=8, geo_runs=4 e accepted=done.
Testbench novo, revisão estática local; Verilator indisponível neste
ambiente. O retorno pode revelar diferenças de protocolo ou de expectativa
dos pixels. Nenhum RTL de produção foi alterado nesta rodada.

## Limites
Textura uniforme não comprova exatidão da interpolação UV; nem todos os
índices, clipping, modos de rasterização ou jogos foram exercitados.
A alternância é controlada pelo testbench, com reset dos registros do
núcleo inativo e preservação da VRAM. Não valida seleção automática,
HDMI, temporização elétrica, utilização de FPGA nem pinagem.
Sem firmware: não grave nada. A integração física e a regressão de
funcionalidades dos jogos continuam pendentes.

Licença Hara: não permite uso comercial ou venda do código derivado sem
autorização escrita prévia.
