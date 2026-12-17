# WonderTANG Trinity

Cartucho FPGA para MSX baseado no **Tang Nano 20K** (`GW2AR-LV18QN88C8/I7`) que integra **V9968 + Geo3D** e **V9990 (Tiny9990)** em uma única saída HDMI, com SDRAM física compartilhada e seleção automática de VDP.

## Estado atual — V84 (`DviStayAlive`)

- **Timing (`V84_R2`, `TIMING_OK`)**: `clk85m = 85,623 MHz` (meta ≥ 85,50 MHz), `clk42g = 63,799 MHz` (meta ≥ 42,75 MHz), Setup/Hold TNS = `0,000 ns` em todos os domínios.
- **Área**: CLS `10.101 / 10.368` (98%), BSRAM `43 / 46` (94%), DSP `9 / 24` (38%).
- **Principais correções recentes**:
  - **V82 (`VideoReg`)**: registro de saída de vídeo em `clk85m` antes dos codificadores TMDS.
  - **V83 (`MemSlot16`)**: correção do período de `RAM_REQ` (`mem_slot`) do V9990 de 12 para 16 ciclos de `clk85m` (5,34375 MHz) via `tick16`/`tick6`, corrigindo a renderização dos jogos V9990 em bancada.
  - **V84 (`DviStayAlive`)**: desacoplamento de `slot_reset_n` do `u_dvi_quiet`, mantendo o link HDMI/TMDS ativo durante o botão RESET do MSX.

## Arquitetura

- `projetos/PNR_INTEGRATED_AREA/board_probe.v`: top-level de integração (`tangnano20k_vdp_cartridge`), PLLs (`u_pll_base`, `u_pll_tmds`), reset silencioso TMDS (`u_dvi_quiet` + `DHCEN` + `CLKDIV`), mux de vídeo registrado e instanciação dos cores.
- `rtl/v9968/`: core V9968/V9958 e buffers de upscan compartilhados com o V9990.
- `rtl/geo3d/`: coprocessador Geo3D (`geo3d_bus.v`, `geo3d_core.v`, `geo3d_engine.v`).
- `rtl/tiny9990/`: core V9990 (Tiny9990) e sprites em BRAM.
- `integration_lab/`: interface de slot MSX (`msx_slot_trinity.v`), seleção automática (`trinity_auto_boot.v`), roteador CPU (`trinity_cpu_router.v`), adaptador VRAM V9990 (`vram90_refresh_adapter.v`), árbitro (`trinity_memory_arbiter.v`), controlador SDRAM burst (`trinity_sdram_burst.v`), ponte de vídeo V9990 (`trinity_v9990_video_ingress.v`, `trinity_v9990_scanbridge.v`) e testbenches.
- `tests/`: scripts de verificação (`provar_memslot16.py`, `avaliar_timing.py`, `resumir_reset_window.py`, `geo_bridge_tb.sv`, `geo_bus_mc_check.sv`).

## Requisitos para build e simulação

- **Gowin EDA** (`gw_sh`, padrão `/opt/Gowin/IDE/bin/gw_sh` ou variável `GW_SH`)
- **Icarus Verilog** (`iverilog` / `vvp`)
- **Verilator** (com suporte a `--binary --timing`)
- **Python 3**
- **openFPGALoader** (para gravação na Tang Nano 20K)

## Como compilar, testar e gravar

1. Rodar regressões e PnR (para automaticamente no 1º candidato `TIMING_OK` e salva o bitstream em `bancada/WonderTANG_Trinity_v84.fs`):
```bash
bash medir.sh
```
Opções úteis: `bash medir.sh --lab-only` (apenas simulações) ou `bash medir.sh --single` (apenas `V84_R1`).

2. Gravar na **flash externa** do Tang Nano 20K:
```bash
openFPGALoader -f -b tangnano20k --external-flash bancada/WonderTANG_Trinity_v84.fs
```

## Controles na placa

- **KEY1 (`button[0]`)**: rearma a seleção automática de VDP (`trinity_auto_boot`) para iniciar uma nova sessão sem desligar o MSX.
- **KEY2 (`button[1]`)**: diagnóstico visual (XOR no canal vermelho em modo V9990).

## Créditos e licenças

- **Tiny9990** (`rtl/tiny9990/`): BSD 3-Clause — Copyright (c) 2024 Shinobu Hashimoto, Copyright (c) 2026 Albert Herranz (ver `rtl/tiny9990/LICENSE`).
- Baseado nos projetos WonderTANG / V9968 / V9958 para Tang Nano 20K e IP DVI TX da Gowin.
