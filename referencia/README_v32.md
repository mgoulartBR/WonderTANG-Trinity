# WonderTANG Trinity v0.32 — DualCoreMemory

Execute `bash medir.sh` e envie RESULTADOS_TRINITY_V32.tar.gz mesmo em falha.
Requer Verilator --binary --timing. Não sintetiza nem gera firmware.

## v31 aprovada
71 comandos, 10368 bytes P0, 308 verificações P2 adicionais (17
originais): zero erros. Zero slots de vídeo/refresh perdidos.
Log em referencia/real90_v31_aprovado.log.

## v32
Primeiro teste simultâneo de instanciação dos dois VDPs reais no
mesmo árbitro v25 e controlador SDRAM burst v24 (variante split de
simulação). Tiny9990 com correção de readback v31 e adaptador v28.
V9968 com cache de 2 linhas (CACHE_BITS=1, como na v26).
Somente um núcleo consome memória por vez. Nenhuma mudança de RTL
de produção: orquestração de troca exclusivamente no testbench.

8 alternâncias controladas, sem reset da SDRAM. Ambos núcleos
mantidos em reset durante a transição. A espera de quiescência exige
backend pronto, nenhum done pendente, nenhum pedido VRAM, nenhuma
leitura pendente e, no V9990, scheduler e blitter ociosos. Verifica
que o árbitro não troca enquanto switch_safe=0.

- V9968: Screen 5 e Screen 8; P0 escrita/leitura com bus_ready e
  bus_rdata_en; padrões independentes em 0x2000 e 0x3000.
- V9990: B1 16bpp; P0 escrita/leitura com WAIT, padrão em 0x02000.
- Confere persistência dos padrões ao retornar a cada VDP.
- Scoreboard de todas as transações e memória física modelada
  (1 MiB) após cada alternância. Verifica nenhum erro no roteamento,
  nenhum slot de vídeo/refresh perdido e nenhuma transação perdida.
- Conta refreshes durante alternância e intervalo máximo global
  (diagnóstico, não garantia de retenção SDRAM).

Meta: PASS DUAL_CORE_MEMORY switches=8 e accepted=done.
O testbench é novo e ainda não executado localmente (sem simuladores).
Pode revelar diferenças entre Icarus (v26 legado) e Verilator.

## Limites
Troca controlada de jogo, não troca a quente de dois programas.
Reset do núcleo inativo limpa registros internos; somente conteúdo
VRAM é preservado. Não comprova transparência de sondagem, seleção
automática por I/O, saída HDMI, Geo3D, retenção elétrica nem área/timing.
O controle definitivo precisará tratar inicialização dos jogos,
acesso aos registros, interrupções, refresh e mux de vídeo.
A licença Hara não permite uso comercial ou venda do código derivado
sem autorização escrita prévia.
