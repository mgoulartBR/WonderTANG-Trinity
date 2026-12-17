# WonderTANG Trinity v0.65 — EarlyStop

Execute `bash medir.sh` e envie o relatório RESULTADOS_TRINITY_V65.tar.gz.
Rodada de diagnóstico, sem bitstream para gravação. Base v64; preserve v58/v63/v64.
Não reduz clocks, capacidades, modos gráficos ou comandos.

## Resultado v64 (hardware alvo GW2AR-18C, Gowin PnR)
- Todos os 13 testes RTL, PnR, e real90 concluídos com exit 0.
- REAL90: 6 perfis P1/P2/bitmap, 71 comandos, 10368 bytes e 308 bytes P2,
  zero erros de pixel. Modelo SDRAM funcional, não validação elétrica.
- Logic 18600/20736, FF 9215/15915, CLS 10025/10368, BSRAM 43/46.
- Fmax clk85m 79.989 MHz (alvo 85.5); Geo 46.748 (alvo 42.75).
- Principal: 17 endpoints negativos, TNS -6.005 ns; DVI 4 endpoints, -5.459 ns;
  hold sem violações. Ainda não é candidata para gravação.
- Os 14 CLS adicionais em relação a v63 apesar de 98 elementos Logic
  economizados ilustram a dificuldade de packing físico.
- Pior slack -0.806 ns: SP_DISABLE -> janela. R52.OP -> work.CE
  responde por 8 dos 17 endpoints principais; SP_DISABLE -> janela por 7.

## Mudanças v65
1. O pulso STOP_START é registrado no exato mesmo evento de escrita R52
   que CMD_START e o opcode. Preserva STOP em qualquer estado, incluindo
   durante uma operação em curso, sem ciclo extra. O caminho global de
   STOP não precisa mais decodificar os quatro bits de R52.OP após o FF.
   Demais campos e opcodes permanecem como antes. A condição global
   também respeita CONFIG::ENABLE_V9990_CMD, como no circuito anterior.
2. A seleção de janela de sprites mantém coarse/fine v64, mas o caso
   fresh usa diretamente o primeiro byte do padrão depois da árvore
   de seleção. Evita propagar fresh pelos dois seletores da RAM.
   Prioridade do bypass de carga concorrente continua máxima.
   A prefetch mantém o mesmo relógio, endereços e latência (4 clocks/dot).
3. Regressão acrescida de monitor de equivalência STOP em cada ciclo
   do core real e 12 pulsos STOP (6 ociosos e 6 para interromper LMMC
   aguardando dados P2). Confere CE/TR e conteúdo dos retângulos VRAM.
   Os testes existentes permanecem.

## Validação e próximas etapas
Modelos Python: janela 234304 comparações, STOP 32768 casos.
Sintaxe bash conferida. Icarus, Verilator e Gowin não estão disponíveis
neste ambiente, portanto os testes RTL novos e o ganho físico precisam
ser confirmados localmente. Sem alteração de restrições de timing.
A v65 ainda é um probe de área e timing, não firmware integrado final.
DVI recovery em quatro serializadores, saída de vídeo final, quiescência
e WAIT físico ainda exigem validação. Não gravar a v65.
