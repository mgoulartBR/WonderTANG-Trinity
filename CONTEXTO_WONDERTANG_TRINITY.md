# WonderTANG Trinity — contexto de continuidade (V75)

Documento de passagem para continuar o desenvolvimento em novas sessões.
Atualizado em 15/12/2026 (V75–V81 medidas, V82 enviada), a partir do pacote `WonderTANG_Trinity_v75_SharedVideo.zip`.

## 1. Objetivo do projeto

Cartucho MSX único ("WonderTANG Trinity") que reúne, em um FPGA:

- **V9968 (clone V9958, núcleo VDP68) + Geo3D** — `rtl/v9968/`, `rtl/geo3d/`
- **V9990 (núcleo tiny9990 / T9990, VDP90)** — `rtl/tiny9990/`
- Base de placa original em `rtl/board_shell/` (slot MSX, SDRAM, DVI/HDMI, LED WS2812)

Alvo: **Tang Nano 20K**, Gowin **GW2AR-18C** (`GW2AR-LV18QN88C8/I7`).
Top do projeto integrado: `tangnano20k_vdp_cartridge` em
`projetos/PNR_INTEGRATED_AREA/board_probe.v` (projeto `budget.gprj`, script `synth.tcl`).

Clocks-alvo: principal **85,5 MHz** (`clk85m`), Geo3D **42,75 MHz**, auxiliar DVI 213,75 MHz.

Os dois VDPs não rodam ao mesmo tempo: um seletor automático (`trinity_auto_boot.v`,
`trinity_cpu_router.v`, `trinity_memory_arbiter.v`) escolhe o VDP pelo primeiro acesso
elegível às portas de I/O e dá a ele a SDRAM e a saída de vídeo. O VDP inativo fica em reset.

## 2. Regras de trabalho (convenções das rodadas)

- Cada versão é um pacote `WonderTANG_Trinity_vNN_<Nome>.zip` com `medir.sh` na raiz.
- Na máquina do Marcelo (Linux Mint): `bash medir.sh` → enviar `RESULTADOS_TRINITY_VNN.tar.gz`,
  mesmo se falhar.
- Ordem do `medir.sh`: identidade SHA-256 dos RTLs não alterados → testes Icarus/Verilator
  curtos → **uma única** rodada Gowin, só se tudo passar. `--lab-only` omite o Gowin.
- Gowin: `GW_SH` (padrão `/opt/Gowin/IDE/bin/gw_sh`).
- **NÃO GRAVAR.** Os scripts apagam `.fs/.bit/.bin`. Nada é firmware final ainda.
- Mudanças mínimas e rastreáveis: manifestos `referencia/rtl_*.sha256` comprovam que só os
  arquivos declarados mudaram. Nenhuma função dos núcleos é removida para caber.
- Sem "aprovação por resumo": o relatório bruto de timing (`.tr`) vale mais que o resumo TNS.
- Histórico de cada versão: `README_vNN.md` na raiz (v64+) e em `referencia/` (v06–v57).

## 3. Linha do tempo resumida

| Faixa | Marco |
|---|---|
| v06–v13 | Prova de ocupação e primeiro PnR dual |
| v22–v27 | Laboratórios: barramento, adaptador de VRAM, SDRAM em burst, árbitro de memória, VRAM rápida |
| v32–v37 | Memória dual-core, Geo3D compartilhando memória, refresh, AutoBoot, área integrada |
| v38–v57 | Otimização de área/timing (FIFO em bancos, sprites marcados/paralelos, blit compacto, retiming) |
| v58–v66 | Janela de sprites, CommandMath; v66 = referência validada do REAL90 (71 comandos, 6 perfis, 0 erro) |
| v68–v70 | Diagnóstico e correção da janela de reset HDMI (OSER10); v70 = referência de reset |
| v71 | SlotWait: /WAIT no scanner do slot (BUS 672, AUTO_BOOT 10, SLOT_WAIT 1030 PASS); roteamento falhou |
| v72 | Só troca de placement: 417/258 redes não roteadas — não resolveu |
| **v73** | SingleCapture: scanner enxuto, equivalente à V71 (SLOT_GOLD 26.637 ciclos). **PnR fechou** |
| v74 | VideoBridgeLab: conversor de vídeo V9990 (laboratório isolado) — PASS |
| **v75** | SharedVideo: conversor integrado ao top, reaproveitando os buffers de linha do V9968. PnR fechou (88,08 MHz) |
| v76 | QuietReset: liberação do reset TMDS com HCLK parado por DHCEN. Lab PASS; PnR falhou (48 redes não roteadas) |
| v77 | QuietRoute: mesmo RTL + `CLOCK_LOC "dclk_en" BUFS = CE;`. Roteou: 89,98 / 48,97 MHz; CE→DHCEN −1,295 ns |
| v78 | QuietCE: CE na descida. CE→DHCEN +1,312 ns; mas Geo3D 40,45 MHz (placement) |
| v79 | PlaceSweep: P2 = P1 (Geo 40,45); P0 985 redes; P3/P4 não existem no Gowin. Placement esgotado |
| **v80** | GeoPipe: decisão de D_EDGE registrada em D_EDGE0; leituras do heap um estado antes e comparações registradas. Lockstep idêntico à V78. PnR: Geo motor 40→4 endpoints (pior −0,904), mas clk85m 70,03 MHz por rota de 6,9 ns no barramento do Geo (a_data→data_half, meio ciclo) |
| **v81** | BusMC: `req_t` um ciclo após o pacote + multiciclo documentado no SDC (única exceção); varredura. Fmax atingido em todos; sobra 1 endpoint (scanbridge DE → TMDS sel_xnor) |
| **v82** | VideoReg: pacote de vídeo registrado em clk85m antes do IP DVI (em medição) |

### Baseline física anterior: V73

- Logic 18.642/20.736 · CLS 10.077/10.368 · BSRAM 43/46
- Principal **85,560 MHz** (meta 85,5 — margem de apenas 0,06 MHz)
- Geo3D 53,895 MHz (meta 42,75)
- Setup/hold zero no resumo, mas **recovery do reset HDMI nos 4 OSER10 ainda negativo**
  no relatório bruto (pendente desde a V69/V70)

## 4. Estado atual: V75 — SharedVideo

### O que mudou (apenas 3 arquivos de interface de vídeo em `rtl/`; demais com SHA idêntico)

- T9990 expõe `HD&&VD` e `TG_EN`, sem mudar renderização nem comandos.
- `integration_lab/trinity_v9990_video_ingress.v`: alinha DE e CE ao RGB registrado pelo
  selector, detecta a borda de HS, mantém VS. Ys não é usado como DE.
- `integration_lab/trinity_v9990_scanbridge.v` (da V74): captura a linha nativa num banco
  enquanto lê a anterior duas vezes no outro; DDA inteiro converte a largura visível para
  800 pixels (nearest-neighbor). 5.472 clocks por linha nativa a 85,5 MHz.
- `vdp_upscan` ganhou parâmetro `SHARED_VIDEO`. Com 0, comportamento original. No top
  integrado, `SHARED_VIDEO=1` e `shared_mode=mode90`: os dois bancos 1024×24 do upscan
  do V9968 passam a ser usados pelo V9990 quando ele é o VDP ativo. **Nenhuma RAM nova.**
- No top, `video90_enable = core_reset_n && tg90 && !hscn && !il`: só o modo
  **progressivo low-scan** do V9990 usa o conversor. High-scan e interlace caem no caminho
  antigo (`fallback90`), que é só observação, **não HDMI válido**.
- PLL, reset HDMI, scanner do slot, comandos, SDRAM e pinagem inalterados.

### Testes da V75 — rodados também no ambiente do Claude (15/12/2026)

Icarus Verilog 12.0 e Verilator 5.020, `bash medir.sh --lab-only`:

| Teste | Resultado |
|---|---|
| Identidade SHA-256 (57 arquivos RTL) | OK |
| VIDEO_BRIDGE | PASS — 4 perfis, 28 linhas nativas, 19.200 pixels, 6.012 escritas |
| UPSCAN_GOLD | PASS — 32.832 ciclos V9968 contra o `vdp_upscan` da V74 (26.718 conhecidos) |
| VIDEO_NATIVE | PASS — larguras 284/384/568/768, 262 linhas, 240 visíveis, 1.536.000 pixels |

Avisos do Verilator: só largura/timescale no `t9990_timing.sv` original e pinos de saída
não usados no testbench (`upscan_r/g/b` ficam sem uso porque o teste verifica a saída do bridge).
Nenhum relevante.

### PnR Gowin da V75 (máquina do Marcelo, 15/12/2026) — fechou

| Métrica | V73 | V75 |
|---|---|---|
| Logic | 18.642 | 18.800 (+158) |
| CLS | 10.077/10.368 | 10.084/10.368 |
| FF | 9.238 | 9.297 |
| BSRAM | 43/46 | 43/46 (nenhuma RAM nova) |
| Fmax principal (meta 85,5) | 85,560 | **88,077 MHz** |
| Fmax Geo3D (meta 42,75) | 53,895 | 44,000 MHz |
| TNS setup/hold (todos os clocks) | 0 | 0 |
| Recovery OSER10, borda de descida | −2,423 ns | −1,743 ns |
| Recovery OSER10, próxima subida | −0,092 ns | **+0,588 ns** |
| Removal pós-descida (diagnóstico) | — | +0,113 ns |

Pior caminho principal: `ff_reset_n2_1 → u_sdram/ff_write` (slack 0,342 ns), seguido de
`u_v9958/u_command/reg_nx → ff_next_state`. Pior Geo3D: travessia `clk85m[F] → clk42g`.
Os 4 "setup violated endpoints" são as 4 recoveries OSER10 na descida (mesmo quadro da V73).
A melhora do reset HDMI veio de rota (atraso 2,425 → 1,745 ns), não de mudança de RTL: não é estável
entre rodadas.

## 5. V76 — QuietReset / V77 — QuietRoute

Causa de fundo identificada: até a V75 o `CLKDIV` (PCLK) saía do reset no lock da PLL e os
4 OSER10 saíam depois, numa borda arbitrária do FCLK — fase de carga do serializador vs PCLK
potencialmente diferente a cada boot. Além disso, recovery na descida do FCLK é inatingível
a partir da malha.

Solução: `integration_lab/trinity_dvi_quiet_reset.v` + `DHCEN u_dhcen_tmds` (Gowin UG286 §4.1).
Sequência HOLD → STOP (HCLK parado) → RELEASE (reset de CLKDIV + IP DVI soltos sem clock) →
RUN (clock volta para todos na mesma borda). CLKDIV.RESETN agora = `dvi_reset_n`.
rtl/, PLLs, SDC, CST inalterados; nenhuma exceção de timing. O STA ainda listará recovery dos
OSER10 (sem significado físico); o requisito real é CE→DHCEN, separado no `RESET_WINDOW.txt`.

Lab (Icarus): DVI_QUIET_RESET PASS (400 ensaios, 2195 liberações, folga mínima 175 ns,
alinhamento 100%); mutação sem gate detectada; esquema V75 desalinha 318/400 no modelo.
Modelos comportamentais (DHCEN sem glitch; OSER10/CLKDIV como contadores mod 5).

**Resultado V76:** síntese OK, DHCEN aceito (1/16), área ≈ V75 (Logic +18). Roteamento falhou:
PR0004, 48 redes. Causa provável: redistribuição dos recursos globais — `dclk_en` foi de LW para
PRIMARY e as redes `u_v9990/u_pb/u_gen/n5097_5` (PRIMARY na V75) e `u_pa/u_gen/n5096_5` (LW na V75)
ficaram sem recurso global. **V77**: mesmo RTL; tentativa 1 força `dclk_en` em long wire
(`CLOCK_LOC ... BUFS = CE`, SUG935 A.8); se falhar, varre place 2 com/sem a restrição.

**Resultado V77:** roteou na 1ª tentativa. Logic 18.818, CLS 10.084, principal 89,984 MHz, Geo3D
48,972 MHz. Clock propagado pelo DHCEN (322 caminhos até u_dvi, nenhum negativo). Violações: 4
recoveries OSER10 (esperadas, gated) e CE→DHCEN −1,295 ns: o DHCEN amostra CE na descida do CLKIN,
e o lançamento pela árvore global tem 2,271 ns de inserção contra 0 no HCLK.
**V78:** `stop_ce` clocado na descida de `dvi_reset_clk` (relação F→F 4,678 ns; folga estimada +1,05 ns).
CLOCK_LOC agora permanente no probe.cst.

**Resultado V78:** CE→DHCEN fechou (+1,312 setup, +1,896 hold); principal 89,14 MHz; Geo3D 40,454 MHz
(< 42,75) com 40 endpoints internos de `u_geo3d/u_engine` (eyb_0→mp_35, smem→swd_*), rota de 4,9 ns —
placement. Fmax do Geo3D sem mudança de RTL: 53,9 (V73), 44,0 (V75), 48,97 (V77), 40,45 (V78).
**V79:** mesmo RTL; varredura de placement com critério automático (`tests/avaliar_timing.py`:
Fmax das duas metas e só as 4 recoveries gated como negativas). Se nenhuma fechar: registrar
caminhos do Geo3D (mudança estrutural com regressão Geo).

**Resultado V79:** placement esgotado (P2 idêntico a P1; P0 985 redes; P3/P4 inválidos).
**V80 (GeoPipe):** mudança estrutural sem alterar comportamento: em `geo3d_engine.v`, (1) a decisão
de `D_EDGE` (eya==eyb, ycur==eya, ylo≤ycur≤yhi) é calculada e registrada em `D_EDGE0` a partir de
`vy[ek]/vy[ek1]`; (2) as leituras de `smem` são emitidas um estado antes e as comparações de chave
registradas em H_UP1/H_DN1/H_DN2. Prova: `integration_lab/geo_engine_lockstep_tb.sv` (motor V78 vs V80
lado a lado, saídas/estado/escritas do heap comparados a cada ciclo); 1.200 cenas, ~358 M ciclos,
4,3 M comandos idênticos; mutantes detectados.

**Resultado V80:** lab PASS (lockstep, mutante, reset). Roteou; Logic 19.045, CLS 10.107/10.368.
CE→DHCEN +1,539. Geo3D 41,159 MHz (4 endpoints: st_5→crossing_sum→cu/cx com rota de 8,47 ns;
ur→ma −0,126) e clk85m 70,03 MHz: `u_geo3d/a_data_6 → data_half_6` (R→F, meio ciclo, só rota 6,876 ns).
Diagnóstico: chip saturado (CLS 98%); cada mudança desloca o pior caminho (CE na V77, Geo na V78,
barramento na V80). Área por núcleo (síntese V80): V9990 5,6k LUT, Geo3D 4,5k LUT + 1k ALU,
V9958 4,6k LUT; debug e LED já removidos pela síntese. Opções de PnR em uso: place 1, route 1,
opt_goal area, replicate_resources 1. Decisão (16/12): tentar a opção barata (V81) e, se não fechar, decidir entre cortar função ou FPGA maior.
**V81:** `geo3d_bus.v` alterna `req_t` um ciclo depois de carregar {a_sel,a_wr,a_data} (`req_go`);
`probe.sdc` ganha o único multiciclo do projeto (setup 2 / hold 1 em a_*→*_half), justificado e checado
por `tests/geo_bus_mc_check.sv` (V80 FAIL 5.243/6.794; V81 PASS). Varredura: R1, R2, R0, opt_goal timing.
**Resultado V81:** multiciclo aplicado; Fmax OK nos 4 (R2 88,95/60,13; R0 85,60/62,67; R1 86,00/46,05).
Único negativo em todos: `u_video_bridge/read_width → TMDS8b10b_inst_r/sel_xnor` (clk85m→dvi_rgb_clk,
11,696 ns), −0,588 a −1,801: DE combinacional + mux de modo + codificador do IP.
**V82:** pacote de vídeo (hs,vs,de,r,g,b) registrado em clk85m antes do IP DVI (+27 FF).

A conferir no retorno (próxima): PnR fecha; Fmax; launch do reset = `u_dvi_quiet`; CE→DHCEN com slack
positivo; clocks propagados pelo DHCEN até `u_dvi`. Depois: checklist de bancada.

## 6. Pendências abertas

- Geo3D: Fmax sensível a placement; V80 encurta os dois caminhos críticos.
- Reset HDMI: V76+ (liberação com clock parado); comportamento interno do OSER10 não documentado.
- V9990 high-scan e interlace sem conversão HDMI válida; B5/B6 não suportados no tiny9990.
- Troca de modo no meio do quadro não verificada.
- Nada validado em bancada: /WAIT elétrico (Z80/R800/turbo), TMDS físico, monitor HDMI,
  quiescência da troca de VDP, compatibilidade com jogos.
- A política de seleção do VDP ainda é ambígua para software que sonda os dois.

## 7. Mapa de pastas

- `rtl/` — núcleos e casca da placa (fonte de verdade)
- `integration_lab/` — módulos de integração Trinity e testbenches
- `projetos/PNR_INTEGRATED_AREA/` — top `board_probe.v`, `.gprj`, `.cst`, `.sdc`, `synth.tcl`
- `referencia/` — READMEs, relatórios de PnR/timing e versões anteriores de módulos
- `relatorios/` — equivalências formais, lint, logs validados (ex.: `real90_v66_validated.log`)
- `tests/` — scripts auxiliares (ex.: `resumir_reset_window.py`)
