# WonderTANG Trinity v0.22 — BusIntegration Lab
**NÃO GRAVAR.** Esta rodada é simulação rápida, sem síntese ou PnR.
Execute na pasta extraída:
    bash medir.sh
Envie RESULTADOS_TRINITY_V22.tar.gz mesmo que haja falha.

## Por que mudar a estratégia?
A v21 passou em TODOS os testes funcionais, mas teve 229 nets sem rota,
19898 Logic, 10280 CLS, 43 BSRAM. A v14 continua a referência com PnR
completo, 19856 Logic, 10225 CLS, 43 BSRAM, timing ainda negativo.
Até agora, os probes são apenas cargas sintéticas. Antes de otimizar
mais, precisamos desenvolver os blocos que substituirão esse estímulo.

## Barramento MSX
O frontend do Hara já captura A0..A7 pelo buffer físico, depois reduzia
o endereço a três bits. O derivado msx_slot_trinity.v preserva o scanner
de sinais e endereço, mas entrega oito bits e aceita duas janelas:
- 88h–8Dh e 8Fh: V9968 + Geo3D, com interface local de três bits original.
- 60h–6Fh: V9990, com MODE de quatro bits; funções individuais são as do core.
- 8Eh: não é capturado, evitando disputa com MegaRAM.
- Demais portas: não dirige o barramento.
Lab fixo no WonderTANG 1.01c e base 88h (DIP=0); não é suporte à base 98h.

O trinity_cpu_router.v separa o tráfego e oferece o handshake local:
um único pulso CSW_n/CSR_n por requisição, um ciclo de observação após
o pulso (WAIT_n pode cair na própria borda), espera pela conclusão e
retorno de CD_OUT. Porta, dado e tipo de acesso permanecem registrados.
O legado conserva a interface original; sem mudança nos RTL dos motores.
O frontend do lab tem a mesma lógica de direção física do original.

## Escopo da simulação
O testbench exercita o frontend derivado, não apenas um decodificador
abstrato, com um modelo dos buffers físicos e dois *mocks* de periféricos.
O modelo V9990 reproduz WAIT_n tardio nos acessos a VRAM/paleta.
- 512 transações (leitura e escrita de cada um dos 256 endereços).
- 160 operações alternadas e esperas variáveis.
- Checagem de strobe único, porta, dado, direção, ACK, readback, alta
  impedância nas portas alheias e liberação ao fim do ciclo.
Esperado: 672 transações; 78 legado, 96 V9990, 498 não selecionadas.
Não prova timing Z80 real: o host simulado mantém a operação por 48
ciclos da FPGA e deixa 24 ciclos de intervalo.
Icarus não disponível no ambiente de preparação; aguarda execução local.

## Próximas etapas obrigatórias
1. Validar esta interface, depois conectar ao core Tiny9990 real.
2. Desenvolver /WAIT físico: não basta busy90. É preciso verificar
   polaridade, latência da captura multiplexada, prazo do Z80 e o
   comportamento elétrico da 1.01c. Ainda não implementado.
3. Um controlador SDRAM comum com isolamento de endereços, mapeamento
   de lanes e arbitragem que não perca slots de vídeo. O core V9990
   tem protocolos próprios de pedido, ACK e tamanhos de escrita.
4. Seleção automática por escrita de inicialização efetivamente aceita
   (não por mera leitura), interrupções e fluxo HDMI apropriado.
5. Reavaliar a área/timing com os blocos reais, sem XOR artificial de
   observação ou estímulo artificial de CPU. Se não couber, redesenho
   estrutural, não redução de recursos funcionais.

O RTL da v14 está intacto. Os antigos projetos de sonda e gerador
foram preservados como referência, não são executados por medir.sh.
Nenhum arquivo .fs é gerado. Não existe ainda firmware Trinity funcional.
Créditos/licenças originais preservados. Hara: condições incluem restrição
ao uso comercial sem autorização prévia; Tiny9990: BSD 3-Clause.
