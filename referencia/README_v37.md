# WonderTANG Trinity v0.37 — IntegratedArea
## Não grave esta versão. Sonda de recursos, não firmware.
Execute bash medir.sh (Gowin em /opt/Gowin/IDE/bin/gw_sh).
Se necessário: GW_SH=/caminho/absoluto/gw_sh bash medir.sh.
Envie RESULTADOS_TRINITY_V37.tar.gz, mesmo se falhar.
A rodada não repete a compilação Verilator. Executa síntese/PnR no Gowin
e recolhe relatórios. Imagens de configuração geradas pela ferramenta
são removidas do diretório de construção e não entram nos resultados.

## Base aprovada
v35: 154793 transações completas, 582 amostras corretas, 8 trocas.
v36: PASS AUTO_BOOT transfers=10 owner_changes=3 legacy=5 v9990=5 conflicts=2.
O teste de v36 valida a política inicial no barramento lógico com modelos
simplificados; não comprova classificação de todos os jogos.

## Sonda integrada
Mantém os núcleos reais aprovados em v35, Geo3D AW10, cache de 2 linhas,
V9990 sprite serial otimizado utilizado nos testes reais, todas as fontes
de comandos; v36 controlador, roteador, árbitro, adaptador e um único
controlador SDRAM burst físico. Utiliza a pinagem original v1.01c e
restrições de clocks existentes, sem LOCs internos manuais.
Ao contrário das sondas antigas, conecta os caminhos de dados reais,
não uma entrada de estímulo por shift register para o V9990.
Objetivo: observar Logic, BSRAM, DSP, nets sem rota, setup/hold,
comparar com v21 (96% lógica, 94% BSRAM, 229 nets sem rota).
Nenhuma restrição de tamanho do Geo3D adicionada.

## Limites explícitos
Instância de síntese nova e não validada localmente no Gowin.
Mux RGB e sinais de resolução V9990 são somente observação para manter
os recursos sintetizados; não converte todos os modos de vídeo para HDMI.
A entrada de 25MHz e rearme usam botões como estímulo de medição;
quiescência é aproximação sem todos os estados internos do cache/blitter.
WAIT continua a indicação de inicialização original; não há implementação
física da retenção de primeira transação. Não garante compatibilidade.
Mesmo que PnR complete, não é firmware funcional, nem autorizado a gravar.
Licenças originais preservadas.
