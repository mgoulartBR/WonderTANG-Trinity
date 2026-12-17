# WonderTANG Trinity v0.68 — ResetWindow (diagnostico)

Execute `bash medir.sh`; envie RESULTADOS_TRINITY_V68.tar.gz.
Uma unica execucao Gowin, sem repetir testes longos. NAO GRAVAR.

## v67
DVI_GUARD PASS, 5151 ciclos, 42 aberturas/fechamentos, 61 liberacoes/
asserts; todos os testes RTL passaram. PnR falhou PR0004: 85 redes
sem rota. Reprovada fisicamente, sem relatorio STA. CLS 10072/10368,
BSRAM 43/46, DHCEN 1/16. A causa precisa das redes nao foi reportada.

## Base v66 preservada
RTL e board_probe.v byte a byte identicos a v66; mesmos clocks, CST e
opcoes de sintese. v66 Fmax principal 91.733 MHz, Geo 47.807 MHz,
zero violacoes internas destes dominios, CLS 10071/10368.
REAL90 6 perfis, 71 comandos, 12672 bytes, 308 P2, zero erros.
Log real90 v66 preservado. v66 nao e firmware final.

## Objetivo da medicao
Em v66 a pior chegada de reset OSER10 ocorre em 3.741 ns, tomada
a partir da borda de subida nominal do PLL. Recovery para a borda
de descida de 2.339 ns nominal foi -1.433 ns, enquanto a checagem
para a subida seguinte de 4.678 ns teve +0.899 ns.
O atraso fisico da rede de clock para o FF foi 2.271 ns e para FCLK
0.120 ns, explicando skew aproximado de 2.15 ns.
Isso sugere investigar uma liberacao apos a descida e antes da
subida seguinte. Nao basta recovery positivo na subida: e necessario
demonstrar removal/min na descida, margem fisica em todos os
serializadores, todos os corners e alinhamento com PCLK. Ausencia
de arcos no relatorio nao e prova de seguranca.

Adicionamos somente comandos report_timing para recovery/removal
de FCLK e PCLK, com limite de caminhos expandido. Nao alteramos
nenhuma restricao de timing existente; nenhum false-path, nenhuma
excecao ou multicycle. A ferramenta pode relatar a mesma violacao:
esta rodada e coleta de evidencia, nao alegacao de correcao.

Referencia: Gowin SUG940E, secao report_timing.
https://cdn.gowinsemi.com.cn/SUG940E.pdf

O script acrescenta RESET_WINDOW.txt e conserva budget.tr integral.
Se a rota falhar novamente, envie o tar mesmo assim.
Opcional: `bash medir.sh --full` repete regressao v66 completa.
Gowin indisponivel no ambiente de preparacao; comandos report_timing
novos ainda precisam de execucao na sua instalacao.
