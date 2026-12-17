# WonderTANG Trinity v0.45 — TaggedSprites

Extraia e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V45.tar.gz` mesmo em falha. NÃO GRAVAR.

## Resultado medido v44
Todas as regressões RTL passaram, incluindo 110027 ciclos, 15644 dots,
83284 loads (46173 concorrentes) e 48 cenários de integração sprite,
9858 comparações sem divergência. Readback V9990 real (modelo funcional)
PASS. PnR completo, 19030/20736 Logic, 10100/10368 CLS,
9055/15915 registros, 43/46 BSRAM, 9/24 DSP.
Setup 165 endpoints (v43:305), hold 8, Fmax principal 65.967 MHz
(meta 85.5), Geo 48.481 MHz (meta 42.75).
Pior setup -3.463 ns: rst_ff -> launch -> index -> RAM -> candidatos
de pixel. Hold -0.193ns principalmente cmd_num_e/data_e da ponte.
Reset OSER10 continua com setup negativo. Relatórios em referencia.

## Alteração v45
Mantém Geo3D, VRAM, V9968, blit, mapa de portas, relógios e
arbitragem da v44. Altera apenas compositor de sprites V9990 e
retira o reset redundante no gate combinacional de load/launch.
As flags e o contador do produtor já são resetados para inativo;
u_dual protege seus registros e escritas por seu próprio reset.

- Dois padrões imutáveis por slot, selecionados por uma etiqueta de
  versão. Uma nova carga escreve na versão oposta. Snapshot no início
  de cada dot conserva versão, validade e indicação de posição nova.
- Guarda separadamente posição X e offset de bits consumidos;
  não recopia padrões na fase ociosa.
- O contador group fica em zero quando ocioso: elimina mux
  launch -> endereço da RAM. Os controles de leitura tag/fresh/valid
  são registrados no ciclo anterior com encaminhamento de cargas
  durante idle; as linhas 1..3 utilizam snapshot.
- Mesmos quatro grupos, quatro ciclos por pixel, dezesseis slots,
  modos sprite/cursor, prioridade, wrap, reset e transparência.
- Pressuposto: produtor não recarrega o mesmo slot em menos de 16
  clocks (já confirmado nos testes do frontend); uma carga não
  interfere no snapshot durante seus 4 clocks. A flag de diagnóstico
  indica tentativa de sobrescrever versão ainda em uso. Fora desse
  contrato, o comportamento de diagnóstico pode diferir da v44.
- Não modifica reset do HDMI ou crossings da ponte Geo: pendências
  intencionais desta rodada para isolar o gargalo sprite.

## Verificação
Modelo independente versionado PASS localmente: 111036 ciclos,
15700 dots, 84073 loads, 444144 verificações de alinhamento dos
controles registrados. Vetores incluem cargas concorrentes,
múltiplas substituições durante idle, troca de modo e wrap.
Mantém teste RTL contra modelo paralelo e referência v38 (igual ao
compositor pré-v44), teste real do frontend em 48 cenários e todas
regressões v44. Só sintetiza se todos os testes rápidos passarem.
Após PnR bem-sucedido roda readback do V9990 real em modelo funcional.

Icarus/Verilator/Gowin não disponíveis na preparação; novos RTL,
área, timing e hardware físico ainda não verificados. O objetivo
é preservar a compatibilidade integral; não se reduz clock, RAM
ou funções para fechar timing. NÃO GRAVAR.
