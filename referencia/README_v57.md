# WonderTANG Trinity v0.57 — WindowDecode

Execute `bash medir.sh`, envie `RESULTADOS_TRINITY_V57.tar.gz`.
NÃO GRAVAR. Candidato de medição de área e timing.

## Resultado medido v56
Todos os 14 processos de regressão/PnR retornaram zero. Os 16
testes extras de reset Geo3D foram aprovados. Real90: 6 perfis,
71 comandos, 10368 bytes, 308 verificações P2, zero erros de pixel
em modelo funcional. 18722/20736 Logic, 10074/10368 CLS,
9214/15915 FF, 43/46 BSRAM, 9/24 DSP.
Fmax principal 77.398 MHz, Geo 54.459 MHz.
STA: 37 endpoints setup no total, 32 principais e 4 DVI no resumo
por clock; tabela global 33 caminhos de setup negativos.
Zero hold; as violações de meia fase SDRAM e reset Geo não
reapareceram. Recovery DVI: quatro negativos.
O pior setup principal é -1.224 ns, de DCLK_EN via seleção de linha,
RAM work_off e mux de janela dos sprites V9990.

## Alteração v57
O deslocamento binário original de sete bits é mantido. Cada slot
ganha uma máscara one-hot de 16 bits, calculada na MESMA escrita
do próximo deslocamento. Na leitura de antecipação da janela,
seleciona os oito bits diretamente por AND/OR, sem calcular
seletor de deslocamento a partir do valor lido da RAM.
Os padrões completos de 64 bits, quatro bancos e 16 slots, X,
metadados, versão, prioridade, cursor, transparência, esgotamento
do padrão, bypass e quatro ciclos por dot são mantidos. Nenhum
clock, SDC, pinout ou outro bloco é alterado. A máscara é escrita
no mesmo evento que work_off; quando fresh, ambos são ignorados
na seleção da janela. Não depende de conteúdo inicial de RAM.
O custo extra nominal é de 256 bits de RAM distribuída; o custo
real em LUT/CLS e o efeito de timing dependem do mapeamento Gowin.
Pode introduzir novo gargalo na escrita do offset; verificar PnR.

## Validação
Modelo local: 108576 verificações de janela (todos os 128 offsets,
64 padrões de bit único, padrões extremos e misto, 100000 passos
de estado); aprovado. Mantém regressões RTL de sprites contra
as duas referências, integração de sprites, real90 readback,
reset Geo3D e todos os demais testes v56. RTL v57 e PnR ainda
não executados localmente; firmware não liberado.
