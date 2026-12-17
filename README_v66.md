# WonderTANG Trinity v0.66 — SplitWindow

Execute `bash medir.sh`. Envie RESULTADOS_TRINITY_V66.tar.gz.
Medicao de area e timing, sem firmware para gravar. Base v65.
Preserve v58, v63, v64 e v65 como referencias.

## Resultado aferido v65
Todos os 13 testes RTL, PnR e real90 voltaram exit 0.
STOP_PREDECODE: 12 pulsos, incluindo interrupcao de transferencia P2.
REAL90: 6 perfis, 71 comandos concluidos, 12672 bytes conferidos,
308 bytes P2, zero erros de pixel (modelo funcional de SDRAM).
Logic 18615/20736; FF 9216/15915; CLS 10003/10368; BSRAM 43/46.
Clock principal 77.166 MHz (meta 85.5); Geo 44.592 (meta 42.75).
TNS principal -12.802 ns, 22 endpoints; DVI -5.131 ns, 4 endpoints.
Hold zero. Pior slack principal -1.263 ns.
Todos os 22 endpoints principais negativos sao DCLK_EN -> janela de
sprites. O decodificador STOP deixou de aparecer nas violacoes.
Nao aceitar v65 como firmware: area melhor, mas timing pior que v64.

## Mudanca v66: reparticao do pipeline de janela
O antigo caminho combinacional era:
DCLK_EN -> escolha de linha -> RAM distribuida -> selecao coarse
-> selecao fine -> bypass fresh/load -> FF de janela.
Agora o FF existente separa as selecoes coarse e fine.
A etapa de prefetch captura em paralelo:
- bloco coarse de 20 bits (cinco nibbles, ultimo pode ser padding zero);
- mascara fine de 4 bits;
- byte inicial de 8 bits (payload direto se bypass de carga).
O bit selected_fresh ja existente diferencia o byte inicial da janela
normal na fase de renderizacao. Assim fresh/bypass nao esta no caminho
coarse. O resultado fine alimenta a selecao sub-nibble e prioridade
no mesmo ciclo de renderizacao anterior.
Nenhum ciclo novo, nenhum clock reduzido. Quatro ciclos por dot,
mesmos enderecos RAM, snapshots, tags, paletas, transparencias,
cursores e prioridades. Custo nominal de 24 FF por banco (96 no total)
em troca de um caminho combinacional menor. O ganho fisico depende
de packing/roteamento; a nova etapa fine tambem precisa fechar timing.

## Regressao
Modelo Python da janela repartida: 234304 comparacoes PASS.
Modelo STOP: 32768 casos PASS. Bash syntax e ZIP verificados.
Icarus, Verilator e Gowin indisponiveis neste ambiente; os testes RTL
do novo pipeline e PnR devem ser executados localmente.
Reexecuta todos os testes existentes, incluindo real90 com STOP
porque houve alteracao RTL V9990. Sem excecoes SDC novas.
DVI recovery, video final, quiescencia de troca e WAIT fisico ainda
precisam ser validados. Nao gravar v66.
