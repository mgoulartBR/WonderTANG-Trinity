# WonderTANG Trinity v0.44 — StaticPatterns

Extraia e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V44.tar.gz` mesmo em falha. NÃO GRAVAR.

## Resultado da v43 (medido)

Todos os testes RTL passaram: Geo diferencial 149656 ciclos, 10175
bytes de comando sem erro; projeção 1200 vértices; V9990 real em
modelo funcional, 6 perfis, 71 comandos, 10368 bytes e 308 pixels P2
sem divergências; FIFO, CompactBlit, árbitro, auto boot e ponte.

PnR completo: 19297/20736 Logic, 10144/10368 CLS,
9055/15915 registradores, 43/46 BSRAM, 9/24 DSP. Nenhuma rede sem rota.
Fmax clk85m 71.824 de 85.5 MHz; clk42g 47.056 de 42.75 MHz;
dvi_rgb_clk 94.343 de 42.75 MHz. 305 endpoints setup e 4 hold violados.
O principal caminho é busy -> work_mem dos sprites V9990, slack -2.227ns.
Também há caminho de reset OSER10 (-2.242ns) e hold na ponte Geo
(-0.193ns pior). Não ignorar, reduzir clock ou mascarar constraints.
O arquivo de timing original está em referencia.

## Alteração v44

Conserva toda a v43 e muda somente sprite_banked_dual:
- Em vez de deslocar e reescrever 64 bits do padrão a cada pixel,
  conserva o padrão original, o atributo e um índice de bits consumidos.
- O índice avança de 1 bit (cursor) ou 4 bits (sprite) quando o padrão
  original teria sido deslocado. Ao atingir 64, o padrão permanece
  esgotado, inclusive após wrap de X e alternância de modos.
- Escolhe o nibble e o bit de cursor através de uma janela de 8 bits.
- O padrão estático e seus atributos são copiados apenas quando
  necessário; as coordenadas e índice têm suas próprias memórias.
- Conserva divisão em 4 bancos, quatro grupos, 16 slots, cópia
  independente, snapshot, prioridade, wrap e protocolo de conflito.
- Mantém throughput de um dot a cada 4 ciclos. Sem redução de clock
  ou remoção intencional de funcionalidades.
- Não modifica reset HDMI nem ponte Geo nesta rodada; os caminhos
  restantes ainda precisarão de correção antes de usar no MSX.

## Verificação

Modelo Python passou localmente 224624 testes aritméticos/estado
incluindo todos offsets, alternância sprite/cursor, cópia, wrap de X.
Gerador de vetores passou no modelo: 110027 ciclos, 15644 dots,
83284 cargas (46173 concorrentes). O teste RTL usa estes vetores,
compara com implementação paralela e a referência v38 (idêntica à
v43 salvo nome), além dos 48 cenários de integração do sprite V9990
com memória sintética. Mantém toda a regressão v43. Se qualquer
regressão falhar, não sintetiza; se PnR passar, roda readback V9990 real.

Nenhum simulador Icarus/Verilator nem Gowin disponível localmente;
a equivalência RTL e o ganho em timing/área da v44 ainda não foram
medidos. O PnR bem-sucedido da v43 tampouco prova funcionamento físico.
A regressão integrada completa dos três núcleos deverá ser repetida
após fechamento de timing e integração do cartucho. NÃO GRAVAR.
