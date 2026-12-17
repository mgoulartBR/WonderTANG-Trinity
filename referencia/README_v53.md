# WonderTANG Trinity v0.53 — RowDecode

Execute `bash medir.sh` e envie `RESULTADOS_TRINITY_V53.tar.gz`
mesmo em falha. NÃO GRAVAR.

## Resultado medido v52
PnR completo, todas as regressões realizadas aprovadas, inclusive
real90: 6 perfis, 71 comandos, 10368 bytes, 308 verificações P2,
zero erros de pixel (modelo funcional).
18583/20736 Logic, 10057/10368 CLS, 9236/15915 FF, 43/46 BSRAM,
9/24 DSP. Fmax principal 76.442 MHz (meta 85.5), Geo 52.892 MHz
(meta 42.75). Resumo: 22 endpoints setup principais e 4 DVI.
Tabela global detalhada: 33 caminhos setup negativos (22 principal e
11 SDRAM clk85m_p -> clk85m), nenhum hold negativo. Recovery:
4 caminhos DVI negativos. Pior setup -1.386 ns, de SP_DISABLE para
cache dos sprites. Aviso PR1014 sobre roteamento genérico de clk27m_d
também requer revisão. Sem liberação para gravar.

## Alteração v53
Sprites: decodifica diretamente as próximas linhas 0,1,2,3 usando
busy, start e group. O invariante do sequenciador é grupo 0 quando
idle, grupo 1,2,3 quando busy. A seleção exclusiva de linhas alimenta
tag, freshness e mask; valores são live nas linhas 0/1 e snapshot
nas linhas 2/3. Bypass de cargas concorrentes para linha 0 preservado.
As mesmas decisões alimentam cache e metadados registrados, em
substituição a muxes encadeados/dinâmicos. Cache compacto de 29 bits
continua atualizado incondicionalmente como v49/v52, mantendo
quatro ciclos por dot, sem alterar armazenamento ou interface.
Objetivo: reduzir caminho crítico de start para endereço e minimizar
duplicação de lógica. Ganho físico depende de síntese e roteamento.

Única mudança RTL: sprite_banked_dual.v. Demais clocks, pinagem,
restrições e funções preservados. SDRAM, reset DVI e clock warning
ainda pendentes; nenhuma exceção de timing adicionada.

## Validação local
Modelo compara decodificação v53 e v52 em cada banco e ciclo,
incluindo tag/fresh/valid, bypass, endereço e estado do sequenciador.
PASS: 111036 clocks, 15700 dots, 84073 loads, 444144 verificações.
FIFO preservado: 149152 casos aprovados no modelo.
RTL novo não compilado localmente (sem Icarus, Verilator e Gowin).
A suíte completa do usuário continua obrigatória.
