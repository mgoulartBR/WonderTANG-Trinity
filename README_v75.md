# Trinity V75 — SharedVideo

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V75.tar.gz.
Primeiro simula; executa Gowin uma vez somente se todos os testes passarem.
Opcional `bash medir.sh --lab-only` omite Gowin. NÃO GRAVAR.

## V74
PASS VIDEO_BRIDGE profiles=4 native_lines=28 pixels=19200 writes=6012.

## V75
- T9990 expõe HD&&VD e TG_EN, sem mudar renderização/comandos.
- Ingress alinha DE e CE ao RGB registrado pelo selector; detecta entrada
  de HS e mantém VS. Ys não é DE.
- VDP68 oferece portas de acesso aos dois bancos existentes de upscan.
  SHARED_VIDEO=0 mantém o modo original dos outros projetos.
  No top integrado SHARED_VIDEO=1; os bancos são exclusivos do modo ativo.
- V9990 progressivo low-scan usa bridge da V74; nenhum novo RAM de linha.
  High-scan/interlace mantém o antigo caminho de observação, não uma
  implementação HDMI válida. Ainda precisam desenvolvimento separado.
- PLL, reset HDMI, scanner do slot, comandos, SDRAM e pinagem inalterados.
  Identidade SHA-256 dos outros RTLs; apenas três arquivos de interface
  de vídeo alterados no diretório rtl/.
## Testes
VIDEO_BRIDGE (19200 pixels), UPSCAN_GOLD (32832 ciclos V9968,
comparado ao RTL original), VIDEO_NATIVE (4 geometrias, 262 linhas
nativas por perfil, 240 visíveis; objetivo 1536000 pixels). O último
usa clock/timing/selector reais do T9990, fontes de cor sintéticas e
os buffers reais compartilhados; Verilator pequeno, não core completo.
O laboratório não verifica renderização completa nem mudança de modo
durante quadro, clock físico TMDS, /WAIT elétrico ou monitor HDMI.
Não executamos Icarus/Gowin/Verilator localmente: todos os testes
devem passar na máquina do usuário antes de considerar os resultados.
V73 permanece baseline física, com recovery HDMI pendente.
