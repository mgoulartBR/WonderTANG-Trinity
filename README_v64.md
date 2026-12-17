# WonderTANG Trinity v0.64 — GroupedWindow
Base v0.63, mantendo v0.58 como referência independente.
Execute `bash medir.sh`; envie `RESULTADOS_TRINITY_V64.tar.gz`.
Uma rodada Gowin, mais regressões Icarus e real90 (Verilator após
roteamento bem-sucedido, porque a V9990 foi alterada). NÃO GRAVAR.
 
## Medição v63
Todos os 13 processos RTL mais PnR retornaram zero. CommandMath:
182399 ciclos, 7141 ciclos com requisições do cache, 12/12 avanços
de linha, 60/60 de pixel em ambos os perfis XHR, sem divergência.
u_command: ALU 235 -> 166, LUT 1198 -> 1229, FF 431 -> 431.
CLS 10011/10368 (v58 10040/10368), 18698/20736 Logic,
9214/15915 registradores, 43/46 BSRAM.
Fmax 80.188 MHz principal (alvo 85.5), Geo 46.224 (alvo 42.75);
19 endpoints principais, TNS -5.414 ns; 4 DVI, hold zero.
Pior principal -0.775 ns SP_DISABLE -> janela do sprite.
Outros caminhos: group -> janela, SDRAM ff_sdr_ready -> CE da RAM
V9990, estado blitter. DVI ainda apresenta recovery negativo.
 
## Implementação v64
1. Janela de sprites: explora sobreposição entre janelas consecutivas
de 8 bits. Quatro grupos de 5 nibbles cobrem os 16 offsets possíveis.
Seleciona bloco de 20 bits com máscara coarse de 4 bits, depois
janela de 8 bits com máscara fine de 4 bits. O nibble adicional no
último bloco continua zero. A RAM guarda duas máscaras de quatro
bits no lugar da máscara de 16 bits: 128 bits nominais a menos
nos 16 slots. Todos os padrões 64-bit, slots, offset binário,
metadados, bypass, transparência, cursores, prioridades, snapshots e
4 ciclos/dot continuam. Nenhum retiming de pixels.
A estrutura troca uma árvore larga por duas menores, ganho físico
depende de Gowin; não há garantia de melhora.
2. Registra o sinal de inicialização SDRAM antes da seleção automática
do VDP, isolando a saída do controlador da memória do fanout de
reset dos cores. Somente boot inicial ganha um ciclo de espera
(11.7 ns), sem mudanças de clock, acesso VRAM ou fases de troca.
O sinal de busy do SDRAM é síncrono ao clock principal e apenas
permanece ativo na inicialização, retornando a ativo no reset.
 
## Verificação
Modelo Python passou com 234304 comparações de janela, todos os
offsets, padrões unitários, fresh, bypass e aleatórios.
Testes RTL copy e sprite integration mantidos, auto_boot verifica
registro de inicialização no módulo real e sequência de trocas;
command_math preservado. Real90 deve ser repetido.
Icarus/Gowin não disponíveis localmente: RTL novo e ganho físico
ainda precisam dos relatórios. Não há remoção de funcionalidades.
SDC/pinos/frequências não alterados.
 
## Pendências
DVI recovery, fechamento timing, quiescência completa, interface
MSX e conversão de vídeo real continuam pendentes; isto é aferição
de área e timing, não firmware para teste físico. Não promover
v64 sem comparar com v63 e v58.
