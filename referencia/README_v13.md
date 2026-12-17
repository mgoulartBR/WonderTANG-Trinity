# WonderTANG Trinity v0.13 — Integration / PnR
**PROVA DE OCUPAÇÃO, NÃO É FIRMWARE. NÃO GRAVE NADA NA FPGA.**

## Executar
Na pasta descompactada, apenas:
```bash
bash medir.sh
```
O script executa regressão no Icarus (já utilizado na v0.12) e dois
projetos no Gowin, por padrão em /opt/Gowin/IDE/bin/gw_sh.
Não precisa conectar o cartucho nem o MSX.
Envie RESULTADOS_TRINITY_V13.tar.gz, mesmo se houver falhas.
O script apaga imagens de programação dos diretórios experimentais;
o tar contém somente logs e relatórios, não bitstreams.

## Resultados confirmados das etapas anteriores
A v0.06 posicionou o projeto completo de prova, mas não conseguiu
roteá-lo. FULL_AREA: 10312/10368 CLS (56 livres), FULL_FIXO:
10280/10368 CLS (88 livres). Ambos usam 42/46 BSRAM.
Os números de ocupação são do relatório após placement, não de um
projeto roteado. DUAL v0.11 e v0.12:
- 1148 CLS no compositor isolado, versus 1519 paralelo v0.10;
- timing a 108 MHz no laboratório isolado: setup +0,369 ns;
- v0.12: 48/48 casos, 9858 comparações, 6528 DCLK ativos,
  768 cópias, 232 sobreposições, 0 divergências/conflitos.
  Os modelos de VRAM e de clock são sintéticos.

## Alterações desta etapa
A base continua a Trinity v0.06, incluindo o V9968, Geo3D, V9990,
casco original da WonderTANG 1.01c, HDMI e SDRAM.
A diferença nos RTLs é exclusivamente:
- rtl/tiny9990/t9990_sprite.sv: substitui o estágio de renderização de
  16 slots em paralelo por instância do compositor DUAL; conserva FSM,
  clipping, busca dos atributos/padrões, contador de cópia e flags de saída;
- rtl/tiny9990/sprite_banked_dual.v e sprite_slot_math.v: idênticos aos
  arquivos da v0.11/v0.12.
O estágio T9990_PRIORITY consome PA/PRI na borda de DCLK_EN seguinte.
O novo compositor produz a saída antes dessa borda (4 ciclos mínimos);
PA/PRI/EOR podem variar durante o processamento. Não se introduz um novo
registro que acrescentaria um pixel de atraso.
O EOR permanece disponível na saída do módulo, mas a conexão dele
ao compositor geral continua como na base Tiny9990 (não conectada).
Nenhuma capacidade Geo3D foi reduzida (MODEL_AW=10, 1024 entradas).
Mantém também o cache2 da base v0.06. Não desabilita modos gráficos,
planos, sprites, cursores, comandos, ou endereços de VRAM.

## Regressão da integração real do módulo
Compara T9990_SPRITE de v0.06 com o próprio T9990_SPRITE integrado
de v0.13, adaptados apenas para simulação no Icarus (interfaces portadas,
SDPB substituída por modelo síncrono e ajustes de largura/acesso que
não mudam caminhos alcançáveis). Ao contrário da v0.12, os dois
módulos têm FSMs independentes. Compara pixels e endereços/estados
de busca; monitora conflitos e cobertura de pixels com prioridade visível
nos três modos. Os 48 cenários continuam com VRAM/clock sintéticos.
Não prova equivalência de todos os estados, mudanças dinâmicas de clock
ou o comportamento real da SDRAM. O novo teste não foi executado no
ambiente de preparação (sem Icarus); será executado no seu PC primeiro.

## Experimentos PnR
- PNR_DUAL_AREA: Geo1024, cache2, otimização area, posicionamento livre;
  comparável diretamente a PNR_FULL_AREA v0.06.
- PNR_DUAL_FIXO: Geo1024, cache2, otimização auto, mesmas restrições
  de instâncias e pinagem do PNR_FULL_FIXO v0.06.

Preserva o clock artificial clk85m e estímulo/observação artificiais da
sonda v0.06, inclusive XOR do vídeo. Isso serve exclusivamente para
medir ocupação/packing/rota sem adicionar novos pinos. **Não implementa
ainda o decodificador MSX 60h–6Fh, a arbitragem real de VRAM/SDRAM, clock
108 MHz do V9990 ou seleção de HDMI.** O circuito de prova não é jogável
nem mesmo após PnR bem-sucedido, e não comprova timing do projeto final.

O objetivo é confirmar se a redução observada isoladamente se traduz em
redução de CLS e vias roteadas no conjunto. Não se deve subtrair 371 CLS
diretamente da v0.06: o packing e os muxes do circuito integrado podem
alterar esse ganho. Se houver rota, verificaremos também timing e folga
antes de implementar a integração funcional. Se não houver, os logs
orientarão novas mudanças sem sacrificar funcionalidade.

## Validação e créditos
Geradores executados, integridade e lista de arquivos do projeto
conferidas, RTL não relacionado comparado byte a byte com a base v0.06.
Gowin e Icarus indisponíveis no ambiente que montou este pacote.
Projeto base e créditos/licenças inalterados (referencia/README_v06.md).
Tiny9990: Shinobu Hashimoto, port Albert Herranz, BSD-3.
