# WonderTANG Trinity v0.46 — PrefetchSprites

Extraia e execute `bash medir.sh`. Envie
`RESULTADOS_TRINITY_V46.tar.gz` mesmo em falha. NÃO GRAVAR.

## Resultado medido v45
Todas as regressões RTL passaram. PnR completo, 18624/20736 Logic,
10047/10368 CLS, 9099/15915 registros, 43/46 BSRAM, 9/24 DSP.
Setup: 50 endpoints (v44:165; v43:305). Hold: 11 (v44:8).
Fmax principal 75.558 MHz (meta 85.5), Geo 48.804 MHz (meta 42.75).
Pior setup -1.539 ns no caminho group -> candidato de sprite.
Readback V9990 real com modelo funcional: 6 perfis, 71 comandos,
10368 bytes, 308 verificações P2, 0 erros de pixel.
Relatórios e RTL anteriores preservados em referencia.

## Alteração v46
Apenas compositor de sprites V9990: registra o payload, X dinâmico e
offset da próxima linha de cada banco no mesmo ciclo em que registra a
validade/freshness. Separa leitura das RAMs distribuídas do seletor de
janela de bits, posição, área e geração do candidato. O bypass de novas
cargas para linha zero é explícito, sem depender de read-during-write.
As linhas 1..3 continuam usando o snapshot; após a linha 3 a leitura
volta à linha zero. Nenhum ciclo adicional no dot: 4 ciclos, 16 slots,
mesmos clocks, prioridades, modos, transparência e wrap.
Mantém o contrato de escrita da v45 (intervalo de 16 clocks entre
cargas ao mesmo slot), assim como flag de conflito.
O incremento de registros pode elevar a pressão de CLS; só o PnR
determinará o custo real. Nenhuma função removida; nenhuma redução de
RAM ou frequência. Ponte Geo, reset HDMI, V9968 e arbitragem não
mudam nesta rodada. As violações nesses blocos continuam por tratar.

## Verificação
Modelo independente local da antecipação: PASS com 111036 ciclos,
15700 dots, 84073 cargas, 444144 verificações de alinhamento de
payload, posição e metadata. Compara os dots com referência paralela.
O script mantém todas as regressões RTL v45 (inclusive comparação
com v38 e integração frontend real de sprites) e o readback V9990.
Arquivo de vetores gerado durante a execução. Apenas após regressões
rápidas aprova execução do Gowin, e após PnR roda readback real.
Icarus, Verilator e Gowin indisponíveis na preparação local:
RTL novo, timing, área e comportamento físico ainda não validados.
Não se fornece firmware para gravação até fechamento de timing e
verificação de pinagem. NÃO GRAVAR.
