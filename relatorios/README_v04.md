# WonderTANG Trinity — v0.4: otimização do armazenamento de sprites V9968

**Somente síntese. NÃO é firmware. NÃO grave na FPGA.**
O firmware V9968+Geo3D v0.5 funcional não é alterado.
Extraia numa pasta nova e execute apenas:
```bash
bash medir.sh
```
Envie o arquivo de resultados RESULTADOS_TRINITY_V04.tar.gz.
O script usa /opt/Gowin/IDE/bin/gw_sh e suas bibliotecas Qt; não precisa conectar o MSX ou JTAG.

## Resultados confirmados das versões anteriores (Gowin)

| Configuração | Logic | BSRAM |
|---|---:|---:|
| Combinado v0.1 | 23024 (RP0006) | — |
| Combinado v0.2 Geo1024 | 21567 (RP0006) | — |
| Combinado v0.2 Geo512 | 20876 (RP0006) | — |
| V9990 v0.3 isolada | 7837 | 15 |
| Combinado v0.3 cache4 Geo1024 | 20517 | 45 |
| Combinado v0.3 cache2 Geo1024 | 20030 | 45 |
| Combinado v0.3 cache4 Geo512 | 20264 | 36 |
| Limite | 20736 | 46 |

A v0.3 foi a primeira em que todos os projetos passaram na síntese. Como os
tops ainda não implementam o circuito físico, 706 unidades lógicas e 1 BSRAM
na melhor configuração Geo1024 não bastam para declarar a integração viável.
A ocupação de CLS após place-and-route é uma restrição adicional.

## Mudança v0.4

O módulo vdp_sprite_makeup_pixel do V9968 mantinha 16 padrões de 64 bits,
16 cores de 12 bits, 16 coordenadas de 10 bits e 16 magnitudes de 8 bits em
registradores com grandes multiplexadores. A v0.4 substitui esse armazenamento
por 5 bancos de RAM distribuída 16 entradas (8, 8, 16, 32 e 30 bits).
Os bancos preservam as escritas parciais nos modos 1/2/3, a prioridade
left sobre right, o endereço de leitura combinacional e a leitura de
zero após reset mediante máscaras de validade por endereço.
Não muda o pipeline, o renderizador, a capacidade dos sprites ou os
mapas de portas. Não altera o número de entradas do Geo3D.
Atributo syn_ramstyle="distributed_ram": GowinSynthesis User Guide SUG550E
(https://cdn.gowinsemi.com.cn/SUG550E.pdf).
SSRAM utiliza recursos de lógica; não é BSRAM nem SDRAM.

Mapeamento local Yosys para GW2A até antes de ABC/LUT:
- Original: 5342 células genéricas, 36 ALU.
- Novo: 1181 células genéricas, 24 RAM16SDP4, 41 ALU.
Esses números NÃO são unidades Logic do Gowin e não são comparáveis
diretamente com a tabela. A implementação pelo Gowin precisa ser medida.
A v0.4 conserva as otimizações da FIFO V9990, dos BSRAMs SDPB e a cache
parametrizável v0.3. Os três primeiros projetos usam Geo3D de 1024 entradas.

## Provas a executar

- COMBINADO_CACHE8: cache original de 8 linhas de 32 bits, Geo1024.
- COMBINADO_CACHE4: quatro linhas; Geo1024.
- COMBINADO_CACHE2: duas linhas; Geo1024.
- COMBINADO_GEO512_CACHE4: diagnóstico com modelo reduzido para 512 entradas,
  não recomendado sem analisar compatibilidade (alias acima de 511).
A cache menor pode reduzir desempenho, mas não reduz a capacidade de VRAM.

## Validação e limites

- Prova SAT do módulo de sprites completo com 8 passos, reset inicial,
  estados iniciais zero e demais entradas arbitrárias: passou. Inclui
  saídas públicas e sondas dos 94 bits lidos de padrões e atributos.
- Teste separado de equivalência de todo o armazenamento após reset:
  compara todas as 16 entradas a cada passo; fontes de teste derivadas
  diretamente dos blocos RTL originais e novos. A base após reset e a
  indução de um passo passaram, estabelecendo equivalência do armazenamento
  lógico para qualquer sequência de escritas após o reset (modelo 2-state).
- Slang elaborou os quatro projetos sem erros ignorando as primitivas
  Gowin ausentes neste ambiente.
- Mapeamento local de SSRAM no Yosys não substitui síntese e timing Gowin.
- Nenhuma verificação física ou simulação de primitivas.
- Os tops são sondas de orçamento, sem barramento físico MSX/WAIT/INT,
  controlador/arbitragem SDRAM, PLL ou HDMI. Não geram bitstream.
- Após medir a v0.4 será necessário reservar margem suficiente de lógica,
  SSRAM, BSRAM e CLS, integrar o circuito real e validar pinagem/timing.
- A v0.1 já contém um seletor de intenção de vídeo separado da sonda; a
  troca física de HDMI ainda não foi implementada.
- Relatórios antigos incluidos são evidências de versões anteriores.

## Créditos
Geo3D Alex Moncks (MIT); V9968 Takayuki Hara (preservar avisos e
restrição de uso comercial); tiny9990 Shinobu Hashimoto, port de Albert
Herranz (BSD-3), https://github.com/herraa1/msx-vdpcartproto-v9990,
commit 88f686cb2ad21df621909793b797b0b2eb0d1c5d.
