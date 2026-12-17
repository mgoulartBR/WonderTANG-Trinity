# Trinity V71 — SlotWait / integração física (candidata de laboratório)

## Executar (Linux Mint)
```bash
bash medir.sh
```
Enviar RESULTADOS_TRINITY_V71.tar.gz mesmo se houver erro. São três testes
Icarus curtos antes do Gowin; só executa síntese/PnR se todos passarem.
Não repete Verilator/real90 por padrão. `bash medir.sh --full` é opcional.
O script não distribui bitstream e remove imagens de programação. NÃO GRAVAR.

## Mudanças
- Mantém a V70 como referência de reset HDMI e todos os arquivos de rtl/
  byte a byte. Manifesto referencia/rtl_v70.sha256 verifica identidade.
- Habilita WAIT no scanner multiplexado da 1.01c: após capturar
  endereço de I/O, registra pedido de espera antes de emitir VALID.
  Mantém a espera durante seleção/drain/commit/settle e atendimento.
  Em leituras aguarda a resposta chegar ao latch do slot, não somente READY.
- O pin slot_wait mantém a convenção ativa alta do projeto original
  (startup busy OR novo WAIT); sem mudanças de CST. A topologia elétrica
  e a janela real /WAIT em Z80/R800/turbo precisam ser validadas em bancada.
- Não captura portas de outro VDP durante sessão ativa e não dirige
  dados nem /WAIT para essas portas, 8Eh ou endereços estranhos.
  A política segue seleção exclusiva pelo primeiro acesso elegível, sem
  alternância arbitrária durante sessão.
- Inibe rearm do seletor durante transação física ainda pendente.
- Mantém scanner V22 em modo padrão WAIT_ENABLE=0 para teste de regressão.

## Testes exigidos
PASS BUS_INTEGRATION (regressão 672 transações)
PASS AUTO_BOOT (seletor e arbiter real, 10 transações)
PASS SLOT_WAIT (scanner físico modelado + seletor + router, respostas simuladas)
  1030 transações: 50 selecionadas (16 V9968/Geo3D, 34 V9990),
  980 ignoradas; primeira leitura e escrita em ambos, readback atrasado,
  quiescência atrasada, não duplicação, direção/tri-state e portas alheias.
  Host modelado mantém strobe pelo menos 10 clocks; não valida timing físico.
  Modelos de VDP não substituem testes dos núcleos reais.
Se algum teste falhar, PnR omitido e tar.gz gerado imediatamente.

## Pendências explícitas
- Não foi possível executar Icarus/Gowin no ambiente de preparação.
- A quiescência da troca ainda é parcial; a seleção que sonda ambos VDPs
  continua ambígua. A política de rearm não é detecção universal de jogos.
- V9990 ainda necessita conversão de vídeo e integração DVI definitiva.
- V70 tinha setup/hold reportados limpos mas recovery OSER10 negativo
  no relatório bruto. Diagnóstico físico da janela +0,251/+0,333 ns,
  não signoff. V71 requer conferência das novas margens após PnR.
- Não há superimpose, 4 MB lógicos no V9968 ou validação de hardware real.
