# WonderTANG Trinity v0.24 — BurstSDRAM Lab
Simulação apenas, NÃO GRAVAR. Execute bash medir.sh na pasta extraída.
Envie RESULTADOS_TRINITY_V24.tar.gz mesmo em caso de falha.

## v0.23 aprovada
672 transações de barramento e 10306 do adaptador V9990, 50 refresh,
524288 bytes verificados. Nenhum erro.

## Variante do controlador SDRAM
Derivada de ip_sdram_tangnano20k_c.v (gerar_sdram_burst.py, código e
licença originais preservados). Não modifica o RTL dos motores.
O mode register passa de burst 1, write single, para burst 2,
write burst, CAS latency 2. As transações de word único mascaram
todo o segundo word nas escritas e descartam a segunda leitura.
As de dois words têm dados e DQM independentes. O segundo endereço
é o primeiro com bit 0 invertido (wrap do burst de tamanho 2).
A estrutura de estados, inicialização e comandos ACT/READ/WRITE/REF
e o primeiro bus_rdata_en permanecem nos ciclos do original.
O segundo word é capturado na meia fase seguinte; done é emitido
no próximo clock. req_ready sinaliza controlador livre.

O modelo funcional de SDRAM observa comandos, endereços, máscaras,
controle e DQ e simula dados antes das bordas de captura. Não é um
modelo de fabricante; não comprova tAC, tOH, tRP, tWR, tRFC,
latência real de DQM, timings de auto-precharge ou fase da placa.
Burst 2 pode afetar o intervalo real de recuperação/precharge mesmo
em operações de um word, e exige verificação antes de uso físico.
Não alterar o clock nem as constraints para ocultar falhas.

## Testes
- Regressões v22 (672) e v23 (10306).
- 2084 transações do backend: 64 dirigidas, 2000 aleatórias, 20 refresh.
  Dados/máscaras independentes, extremos e wrap, integridade de
  262144 words de memória simulada, sequência de inicialização,
  contagem de comandos e entrega do primeiro word a 7 ciclos.
- O modelo de SDRAM do lab não comprova a performance quando os
  dois VDPs requisitam slots simultaneamente.
- Icarus não disponível no ambiente de preparação; validar na máquina
  do usuário. Gowin não executado. Nenhum bitstream.

## Próximos passos
Conectar os adaptadores e arbitrar acesso ao controlador sem perder
pulsos de solicitação do V9968. O V9968 usa prazos rígidos; o Tiny9990
também depende do ritmo de memória para vídeo. É necessário medir
demanda e latência, projetar arbitragem e clock enables, cumprir os
prazos de refresh e validar a SDRAM real antes de gravar.
A capacidade permanece 256 KiB + 512 KiB; nenhuma redução de motores.
