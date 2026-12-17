# WonderTANG Trinity v0.14 — AttrRAM
**PROVA DE OCUPAÇÃO. NÃO GRAVE NADA NA FPGA.**
Execute `bash medir.sh` nesta pasta e envie RESULTADOS_TRINITY_V14.tar.gz,
mesmo se houver falha. Icarus + Gowin; sem conexão JTAG.

## Resultado v0.13
Regressão do módulo integrado: 48/48, 9858 comparações, 0 diferenças de
pixels/estado/endereço, 309 pixels visíveis P1, 306 P2, 448 bitmap.
Porém PnR não atingiu placement: 182 LUTs equivalentes não posicionados
no cenário AREA; 178 no FIXO. O roteamento não iniciou.
| Métrica | v0.06 AREA | v0.13 AREA |
|---|---:|---:|
| Logic | 20207 | 20471 |
| FF (Register total) | 10779 | 9512 |
| CLS | 10312 | 10368 |
| BSRAM | 42 | 42 |
| SSRAM (RAM16) | 44 | 204 |

A troca de FF por SSRAM reduziu registradores, mas cresceu a ocupação
de lógica. O módulo de atributos de sprite ainda usa array em lógica
com leituras por índice; esta é a nova oportunidade.

## v0.14: armazenamento separado
Uma SDPB32 para todos os 16 atributos de 32 bits (nenhum atributo removido).
Aproveita a mesma configuração da RAM de padrões da v0.06.
A leitura síncrona usa antecipação do endereço durante a busca e cópia.
Encaminhamento quando leitura e escrita coincidem evita depender do
comportamento de colisão da primitiva. Preserva cálculo da linha do
sprite/cursor, inclusive Y não-zero. O modo de atribuição DPB que
existia no projeto upstream, mas estava desativado, foi adaptado.
O atributo baixo de cursor é acumulado até completar seus 32 bits.

Dois projetos de mesma base, mesmo clock/pinagem PNR_AREA e Geo1024:
- PNR_DUAL_ATTR_AREA: compositor DUAL testado na v0.13 + AttrRAM.
- PNR_PAR_ATTR_AREA: compositor paralelo da v0.06 + AttrRAM.
Ambos selecionam apenas um arquivo de módulo T9990_SPRITE no GPRJ.
Previsão: +1 BSRAM (43/46), a confirmar pelos relatórios. Não assume
que a economia de FF se traduzirá em CLS livres; mede o resultado.

Teste de regressão dos dois módulos contra v0.06 em 48 cenários cada,
VRAM e DCLK sintéticos, com VCNT/Y não-zero, cobertura de pixels
visíveis, busca e sobreposição. A memória de atributos na simulação usa
modelo síncrono com forwarding; a primitiva física não é simulada.
Nova implementação revisada estaticamente; Icarus e Gowin indisponíveis
neste ambiente. Uma diferença de endereço/pixel exige correção
antes de aceitar qualquer redução de recursos. Casos não cobertos
incluem mudanças dinâmicas de clock/modo, condições reais de SDRAM
e sobreposição arbitrária de fases de busca de linhas diferentes.

## Limitações mantidas da v0.13
Não altera os restantes RTLs, capacidade de Geo3D (MODEL_AW=10),
cache, planos, comandos, VRAM ou pinagem.
O casco completo ainda usa a sonda artificial de v0.06: V9990 em
clk85m, observação XOR no vermelho, sem interface MSX 60h, arbitragem
real de SDRAM, clock final de 108 MHz ou mux HDMI. Nenhum cenário é
firmware jogável. Mesmo com sucesso de PnR, ainda há integração
funcional e testes reais. O script não distribui bitstream.

Arquivos anteriores e créditos em referencia/README_v13.md e
referencia/README_v06.md. Tiny9990 (Shinobu Hashimoto, Albert Herranz,
BSD-3). Alterações de v0.14 restritas a atributos dos sprites.
