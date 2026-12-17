# WonderTANG Trinity v0.5 — orçamento com o casco real

**SOMENTE SÍNTESE. NÃO É FIRMWARE. NÃO GRAVE NA FPGA.**
Esta versão não altera o firmware V9968+Geo3D v0.5 que já funciona na placa.
Extraia a pasta do ZIP e rode:
```bash
bash medir.sh
```
Envie o arquivo RESULTADOS_TRINITY_V05.tar.gz mesmo se houver falha RP0006.
Não é necessário conectar JTAG ou MSX. Não roda place-and-route.

## Resultados Gowin confirmados

| Configuração | Logic | Reg | BSRAM |
|---|---:|---:|---:|
| Trinity v0.1 completo | 23024 | — | — |
| Trinity v0.2 completo | 21567 | — | — |
| Trinity v0.3 cache2 | 20030 | 11842 | 45 |
| Trinity v0.4 cache8 | 20373 | 10804 | 45 |
| Trinity v0.4 cache4 | 19777 | 10570 | 45 |
| Trinity v0.4 cache2 | 19503 | 10454 | 45 |
| Trinity v0.4 Geo512 cache4 | 19769 | 10546 | 36 |
| Limite síntese | 20736 | 15750 | 46 |

## Novas otimizações
1. V9990 blitter: quatro ROMs das máscaras 2/4/8/16 bpp condensadas
   em uma ROM 512×30 (15360 bits), com um bit por pixel da máscara
   e replicação por largura de pixel. As quatro máscaras continuam
   disponíveis simultaneamente, preservando a latência e as mudanças
   de modo entre ciclos. Nenhuma entrada original é eliminada, incluindo
   truncamentos, COUNT zero, DIX etc. Espera-se economizar três BSRAM
   se o Gowin mapear a ROM em 512×32; confirmar em relatório.
   Referência: Gowin UG285E (https://cdn.gowinsemi.com.cn/UG285E.pdf).
2. V9990 sprites: cada padrão de 64 bits deixa de ter limpeza em todos
   os bits. Um bit válido por sprite impede saída de padrão inválido.
   A prioridade, cursor, cores, deslocamentos e número de sprites
   são preservados. O comparador de sprites visíveis torna-se comum
   a todas as pistas. O restante do processamento não mudou.
3. Conserva todas as otimizações v0.2–v0.4, sem modificações da paleta.

## Quatro provas
- COMBINADO_CACHE4: três núcleos, 1024 entradas de geometria.
- COMBINADO_CACHE2: três núcleos, 1024 entradas de geometria.
- CASCO_REAL_CACHE2: inclui o circuito real da placa 1.01c usado no
  firmware anterior (slot MSX, PLLs, SDRAM, DVI e seus blocos), V9968+Geo
  com novas otimizações e V9990 em sonda independente.
- CASCO_REAL_GEO512_CACHE2: idem, porém 512 entradas de geometria.
  APENAS diagnóstico de ocupação; reduz capacidade e causa alias
  acima de 511, não recomendado para uso sem revisão da compatibilidade.

Nos dois CASCO, a V9990 ainda recebe estímulos artificiais e possui
saídas de observação artificiais, sem ligação com o MSX, SDRAM ou HDMI.
O V9968+Geo3D usa o casco original, exceto parâmetros de cache/modelo.
Não existe pinagem física para os pinos adicionais de prova.
Não inclui árbitro real de RAM, mux de vídeo, novos clocks ou seleção
autônoma. Mesmo se a síntese passar, não implica que o projeto completo
caiba em CLS, nem que o timing ou a pinagem passem. Em caso de falha,
o relatório/log é útil para dimensionar as otimizações.

## Validação
- Todas as 1024 combinações de entradas das quatro ROMs foram
  comparadas à tabela original; prova SAT do módulo completo com três
  passos, estados iniciais zero, comparação das saídas simultâneas,
  alterações arbitrárias de CLRM e WM: passou.
- Prova de base após reset e indução de um passo dos circuitos de
  armazenamento de duas pistas de sprite (com e sem cursor) passou.
  Equivalência das 64 posições mascaradas e atributos demonstrada
  no modelo de clock amostrado, não do sistema completo.
- Slang: quatro tops elaborados sem erros, ignorando as primitivas
  Gowin não disponíveis e o DVI criptografado original. O vendor tool
  precisa resolver estas primitivas e IP.
- Nenhuma síntese real da v0.5 feita aqui (Gowin indisponível).
- Não são testes de imagem, de desempenho, de hardware ou de timing.
- Fontes originais e provas anteriores preservadas com créditos.
  O código DVI protegido foi mantido sem alteração do material anterior.
- Ver README_v04.md em relatorios para detalhes das versões anteriores.

## Créditos
Geo3D Alex Moncks (MIT); V9968 Takayuki Hara (avisos e restrição de
uso comercial preservados); tiny9990 Shinobu Hashimoto, port de Albert
Herranz (BSD-3), https://github.com/herraa1/msx-vdpcartproto-v9990,
commit 88f686cb2ad21df621909793b797b0b2eb0d1c5d. Casco da WonderTANG
Albert Herranz, baseado no port de Shinobu Hashimoto do HRA! TangCartMSX.
