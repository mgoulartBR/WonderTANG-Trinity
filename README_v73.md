# Trinity V73 — SingleCapture

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V73.tar.gz.
Esta rodada não fornece firmware para gravação.

## V72
P2/R1: 417 redes não roteadas; P0/R1: 258. Não houve timing.
Apenas trocar placement não resolveu. V71 continua sendo a referência
funcional do barramento (1712 transações simuladas sem erros).

## V73
Em WAIT_ENABLE=1, registra o endereço aceito diretamente ao fim da
varredura, e a escrita diretamente ao início da varredura. Reutiliza
o latch WAIT como confirmação de que a porta foi selecionada. Assim
evita a cópia intermediária de 16 bits de endereço/dados e a segunda
decodificação de porta. O sintetizador deverá eliminar os registros
intermediários; economia física ainda não medida. As fases de VALID,
WAIT e readback permanecem as mesmas. Espera-se menos lógica de
seleção e interligações; não há garantia de PnR.
O modo WAIT_ENABLE=0 continua com a sequência original V22.

## Testes
- BUS_INTEGRATION 672
- AUTO_BOOT 10
- SLOT_WAIT 1030
- SLOT_GOLD: compara a V73 contra o scanner original da V71 em paralelo
  nos 1030 ciclos de I/O/memória do cenário, observando a cada clock
  WAIT, direção, leitura, chip-select, VALID, I/O e endereço/dado
  quando válidos. Endereço e dados enquanto inválidos não precisam
  coincidir; dados de entrada de operações de leitura são irrelevantes.
- Identidade SHA-256 de todos os arquivos rtl/ contra a V70.
Se algum teste falhar, Gowin omitido e arquivo de diagnóstico entregue.
Só uma execução Gowin P1/R1 se todos os testes passarem.
Não repete Verilator nem altera os motores gráficos, PLL, constraints
ou pinagem. Icarus/Gowin indisponíveis no ambiente de preparação;
a equivalência RTL e a economia física dependem da execução do usuário.
Validação elétrica de WAIT, HDMI, quiescência e vídeo V9990 pendentes.
NÃO GRAVAR.
