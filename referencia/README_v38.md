# WonderTANG Trinity v0.38 — BankedFIFO
Execute bash medir.sh e envie RESULTADOS_TRINITY_V38.tar.gz mesmo em falha.
Requer Python 3, Icarus Verilog e Gowin.
Não grave: projeto de medição, não firmware.

## Evidência v37
Síntese e placement concluídos. 20.342/20.736 Logic (98,1%),
10.337/10.368 CLS, 43/46 BSRAM, 9/24 DSP. Sete nets sem rota
(v21 tinha 229). AG0100/AG0101: ciclo req90_ready -> early_refresh
-> ack_n -> commit -> req90_ready. Não há timing aprovado.

## Modificações
- Árbitro: READY independente de commit; commit já exige ausência
  de requisições, então não existe aceitação durante a troca. Remove
  condicionamento redundante de valid/refresh. Sem mudar partições.
- FIFO blitter (941 LUTs locais na v37): rotação de 64 bits em anel
  substituída por rotação de 32 bits e seleção dos dois bancos de
  16 lanes de 2 bits. Preserva 32 lanes, capacidade, endereçamento,
  latência, máscaras, controle de reset, formatos e interface.
  Nenhuma redução de modos, comandos, modelos Geo3D ou VRAM.

## Testes e medição
Modelo Python: 512 posições e 100000 casos aleatórios, aprovado localmente.
Icarus: 100000 ciclos comparados à v37 incluindo todos os modos, reset,
clear, enqueue/dequeue simultâneos, ponteiros, conteúdo e saída; repete
com TEST (entrada com deslocamento). Regressões de árbitro/refresh
(v28) e AutoBoot (v36). Só executa Gowin se todos passarem.
Mantém o projeto e constraints da v37 para comparação controlada.
Icarus e Gowin indisponíveis localmente; RTL revisado, não executado.
Se a área diminuir e o roteamento fechar, ainda exige regressão dos
núcleos reais v31/v35 e correções de HDMI/WAIT/seleção antes de firmware.
Imagens geradas pelo Gowin são removidas; não serão entregues.
