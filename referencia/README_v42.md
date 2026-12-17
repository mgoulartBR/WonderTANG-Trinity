# WonderTANG Trinity v0.42 — GeoReuse

Na pasta extraída, execute `bash medir.sh` e envie
`RESULTADOS_TRINITY_V42.tar.gz` mesmo em falha. NÃO GRAVAR.
Python3, Icarus, Gowin e, se o PnR passar, Verilator/g++.

## Resultado da v41

Todos os testes RTL rápidos passaram (incluindo 200000 ciclos CompactBlit
e ponte Geo nas duas fases). Gowin: 20063/20736 Logic, 10299/10368 CLS,
669 redes sem rota. Não há timing final nem regressão real V9990 da v41.
O custo de roteamento ainda é alto. A v40 havia passado a regressão
real integrada de três núcleos, mas não o roteamento.

## Alterações v42

Mantém a v41 como base, incluindo seu blitter, FIFO, ponte Geo, SDRAM,
auto boot, mapa de portas e configuração de clocks.
- Geo3D: elimina a cópia integral da matriz 3x3 para iluminação: utiliza
  os mesmos registradores do transformador via leitura somente leitura.
- Usa o acumulador de sombreamento também no cálculo de luz no espaço
  do modelo; preserva o truncamento de 36 bits e sinal antes do shift.
- Clipper: compartilha comparadores dos vértices A/B e conserva códigos
  dos limites da bisseção durante E_SRCH. Mantém o algoritmo original,
  estados, 16 iterações, bounds 17 bits com sinal e códigos de rejeição.
- Heap: compara chave de profundidade com sinal e desempate por menor
  índice através de uma única comparação unsigned de chave ordenável.
- Texturas: compartilha a soma inicial U/V alternando o operando base;
  preserva precisão, largura do acumulador e ciclos D_T4/D_T5.

Não altera os formatos, capacidade de 1024 entradas, ID Geo, VRAM,
protocolo de CPU, frequências-alvo ou conjunto de comandos. A matriz
e as dimensões de tela devem permanecer estáveis durante RUN, conforme
a regra já documentada no RTL original (não escrever configuração nem
RAM de modelo durante RUN). Não se promete comportamento equivalente
para software que viole esse protocolo.

## Validação

- Modelo Python determinístico: 100000 casos PASS localmente para cada
  grupo de operações (300000 adições MAC e 200000 seleções UV).
- Testbench diferencial real Geo3D v42 versus v41: uploads completos,
  wrap de 1024, bursts/aborts, leitura de registradores, comandos LINE
  e LRMM, iluminação com matriz não diagonal, recorte de arestas
  cruzando limites e rejeição, comparação ciclo a ciclo.
- Mantém as regressões rápidas da v41; se alguma falhar, não sintetiza.
- Gowin mede área/roteamento/timing; somente se o PnR retornar sucesso
  compila e roda o teste de readback/comandos do núcleo V9990 real.
- A regressão integrada real dos três núcleos da v40 não valida a v42;
  deverá ser repetida antes de qualquer candidato para hardware.

Ferramentas RTL/Gowin não disponíveis localmente na preparação da v42;
o modelo Python não substitui simulação RTL, área ou timing medido.
A candidata é experimental. A integração física WAIT, vídeo HDMI,
timing e teste real no cartucho permanecem pendentes. O script remove
imagens de programação. Não usar esta versão para gravação.
