# WonderTANG Trinity v0.50 — LateEnable

Extraia e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V50.tar.gz` mesmo em falha. NÃO GRAVAR.

## Resultado medido v49
Todas as regressões passaram e PnR voltou a concluir. Readback
V9990 em modelo funcional: 6 perfis, 71 comandos, 10368 bytes e
308 verificações P2, zero erros de pixel.
18862/20736 Logic, 10121/10368 CLS, 9221/15915 FF, 43/46 BSRAM,
9/24 DSP. Fmax principal 75.373 MHz; Geo 52.468 MHz.
Resumo Gowin 40 endpoints setup (36 principal, 4 DVI), zero hold.
Tabela global detalhada 42 caminhos setup e 1 hold (Geo -> VDP),
mais verificações DVI de reset. Pior setup principal -1.571 ns:
DCLK_EN -> launch -> leitura RAM/seleção de janela -> window D.
Relatórios e fonte v49 preservados.

## Alterações v50
1. V9990: leitura especulativa do próximo grupo (group+1 mod 4)
   independe de START. Em idle a janela da linha zero fica retida;
   uma nova carga para essa linha é encaminhada diretamente.
   Ao iniciar um dot, a janela do grupo 1 já foi calculada. O grupo
   3 antecipa a linha zero e respeita o bypass concorrente.
   START controla atualização e seleção final de bypass, não
   endereço da RAM nem seleção da janela. Os 29 bits do cache
   permanecem, sem aumentar os quatro ciclos por dot, sem truncar
   padrões, sem alterar prioridade, modos ou contrato de carga.
2. Geo3D -> VDP: retiming de toggle, número e dado do comando
   na borda de descida do clock rápido. Preserva a latência ideal
   do hardware com bordas de subida alinhadas. Fase diferente
   pode mudar a latência da ponte em um clock rápido.
   Assegura separação temporal da transferência sem false path.
3. Teste ponte Geo inclui comparação da sequência real de 11 bytes
   de comando de linha, com duas fases do clock. Mantém regressões
   v49, incluindo V9968 overmap e heap de sete faces.

## Verificação
Modelo local dos sprites PASS: 111036 clocks, 15700 dots,
84073 loads e 444144 verificações. Modelos locais de comandos
passaram em quatro relações de fase sem perda/duplicação.
RTL novo e PnR ainda não validados localmente (Icarus, Verilator
e Gowin indisponíveis). Não muda clocks, pinagem, RAM disponível,
ou SDC. FIFO, SDRAM e reset DVI ainda necessitam análise.
NÃO GRAVAR.
