# WonderTANG Trinity v0.40 — GeoBridge
Execute bash medir.sh e envie RESULTADOS_TRINITY_V40.tar.gz, mesmo em falha.
Requer Python3, Icarus, Verilator (com --binary --timing), g++ e Gowin.
NAO GRAVAR: projeto de medicao.

## Resultado v39
Todos os testes RTL passaram, PnR e bitstream experimental concluidos.
Logic 20223/20736 (v38 20033), CLS 10320/10368.
Fmax 64.916 MHz (v38 74.728) e Geo 40.955 MHz (v38 39.786).
549 setup / 5 hold (v38 368/6). Pior caminho: rptr -> bus_rdata,
21.518 ns vs relacao 11.696 ns; WNS -10.357 ns com incerteza.
O caminho SP_DISABLE -> work_x/work_pat piorou. Nao aprovar.

## v40
- Restaura EXATAMENTE o sprite_banked_dual da v38 (v39 preservada em referencia).
- Mantem comparacoes de recorte da Geo3D v39, comprovadas nos testes v39.
- Geo bridge: registra mux de leitura no clock do engine; registra sel/data
  na mesma borda em que o request e detectado. Mantem resposta de leitura
  na primeira borda de aceitacao e porta de status dedicada imediata.
  ACK do request passa a esperar mais um ciclo de engine para que o shadow
  corresponda ao ponteiro atualizado, antes de aceitar nova transferencia.
  Pode aumentar em 2 ciclos do clock rapido o intervalo minimo entre acessos;
  nao muda formato, enderecos, auto-incremento, contagem ou capacidade.
  O valor de dados autonomos pode refletir a amostra anterior do engine.
  O bridge fisico /WAIT ainda precisa ser implementado e validado.
- Nenhuma mudanca de clocks, capacidade, pinagem, SDC ou modos.
- Testes: regressao v39, modelo de ponte em duas fases (PASS local),
  teste Icarus dos registros e rajadas sem atraso extra (duas fases),
  regressao REAL V9968+Geo3D+V9990+SDRAM (Verilator, pode demorar),
  e somente se todos passarem, Gowin completo.
- Nao ha Icarus/Verilator/Gowin local; ainda nao sabemos a area/timing final.
  Ainda faltam setup/hold, HDMI real, WAIT e validacao no cartucho.
  Nao entrega bitstream; imagens da medicao sao removidas automaticamente.
