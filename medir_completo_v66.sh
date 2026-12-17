#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
run_test() {
 local name="$1" pattern="$2"; shift 2
 iverilog -g2012 "$@" -o "resultados/${name}_simv" 2>&1 | tee "resultados/${name}_compile.log"
 local status=${PIPESTATUS[0]}
 if [[ "$status" == 0 ]]; then
  vvp "resultados/${name}_simv" 2>&1 | tee "resultados/${name}_rtl.log"
  status=${PIPESTATUS[0]}
 fi
 echo "$status" > "resultados/${name}.exit"
 [[ "$status" == 0 ]] && grep -q "^PASS $pattern" "resultados/${name}_rtl.log"
}
regression=0
sha256sum -c referencia/rtl_v70.sha256 > resultados/rtl_identity.log 2>&1 || regression=1
run_test bus BUS_INTEGRATION -s bus_tb integration_lab/msx_slot_trinity.v integration_lab/trinity_cpu_router.v integration_lab/bus_tb.sv || regression=1
run_test slot_wait SLOT_WAIT -s slot_wait_tb integration_lab/msx_slot_trinity.v integration_lab/trinity_auto_boot.v integration_lab/trinity_cpu_router.v integration_lab/slot_wait_tb.sv || regression=1
python3 tests/provar_stop_decode.py | tee resultados/stop_decode_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
python3 tests/provar_grouped_window.py | tee resultados/grouped_window_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
python3 tests/provar_command_math.py | tee resultados/command_math_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
sed 's/^module vdp_command (/module vdp_command_gold (/' referencia/vdp_command_v58.v > resultados/vdp_command_gold.v
run_test command_math COMMAND_MATH_RTL -s command_math_tb rtl/v9968/vdp_command.v resultados/vdp_command_gold.v tests/command_math_tb.sv || regression=1
python3 tests/provar_heap_parallel.py | tee resultados/heap_parallel_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
python3 tests/provar_visibility.py | tee resultados/visibility_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
sed 's/^module vdp_sprite_select_visible_planes (/module vdp_sprite_select_visible_planes_gold (/' referencia/vdp_sprite_select_visible_planes_v46.v > resultados/visibility_gold.v
run_test visibility V9968_VISIBILITY -s visibility_tb rtl/v9968/vdp_sprite_select_visible_planes.v resultados/visibility_gold.v tests/visibility_tb.sv || regression=1
python3 tests/provar_fifo_banks.py | tee resultados/fifo_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
python3 tests/provar_fused_fifo.py | tee resultados/fused_fifo_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
if python3 tests/preparar_fifo_v38.py > resultados/fifo_prepare.log 2>&1; then
 run_test fifo_banks FIFO_BANK_RTL -s fifo_banks_tb resultados/fifo_v37.sv resultados/fifo_v38.sv tests/fifo_banks_tb.sv || regression=1
 run_test fifo_banks_test FIFO_BANK_RTL -DTEST -s fifo_banks_tb resultados/fifo_v37.sv resultados/fifo_v38.sv tests/fifo_banks_tb.sv || regression=1
else regression=1; fi
python3 tests/provar_read_retiming.py | tee resultados/read_retiming_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
sed 's/^module vram90_refresh_adapter(/module vram90_refresh_adapter_gold(/' referencia/vram90_refresh_adapter_v54.v > resultados/adapter_gold.v
run_test arbiter MEMORY_ARBITER_REFRESH -s memory_arbiter_refresh_tb integration_lab/trinity_memory_arbiter.v integration_lab/vram90_refresh_adapter.v integration_lab/trinity_sdram_burst.v resultados/adapter_gold.v integration_lab/memory_arbiter_refresh_tb.sv || regression=1
run_test auto_boot AUTO_BOOT -s auto_boot_tb integration_lab/trinity_auto_boot.v integration_lab/trinity_memory_arbiter.v integration_lab/trinity_cpu_router.v integration_lab/auto_boot_tb.sv || regression=1
python3 tests/provar_compact_blit.py | tee resultados/compact_blit_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
if python3 tests/preparar_compact_blit.py > resultados/compact_blit_prepare.log 2>&1; then
 run_test compact_blit COMPACT_BLIT_RTL -s compact_blit_tb resultados/compact_blit_tb.sv || regression=1
else regression=1; fi
python3 tests/provar_ack_phase.py | tee resultados/ack_phase_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
run_test geo_bridge GEO_BRIDGE -s geo_bridge_tb rtl/geo3d/geo3d_core.v rtl/geo3d/geo3d_engine.v rtl/geo3d/geo3d_bus.v tests/geo_bridge_tb.sv || regression=1
run_test geo_bridge_phase GEO_BRIDGE -DPHASE_NEG -s geo_bridge_tb rtl/geo3d/geo3d_core.v rtl/geo3d/geo3d_engine.v rtl/geo3d/geo3d_bus.v tests/geo_bridge_tb.sv || regression=1
grep -q '^PASS GEO_MODE_RESET cases=8' resultados/geo_bridge_rtl.log || regression=1
grep -q '^PASS GEO_MODE_RESET cases=8' resultados/geo_bridge_phase_rtl.log || regression=1
python3 tests/provar_geo_reuse.py | tee resultados/geo_reuse_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
sed -e 's/^module geo3d_engine #(/module geo3d_engine_gold #(/' -e 's/geo3d_core u_core/geo3d_core_gold u_core/' referencia/geo3d_engine_v41.v > resultados/geo3d_engine_gold.v
sed 's/^module geo3d_core (/module geo3d_core_gold (/' referencia/geo3d_core_v41.v > resultados/geo3d_core_gold.v
run_test geo_equivalence GEO_INGRESS -s geo_ingress_tb rtl/geo3d/geo3d_core.v rtl/geo3d/geo3d_engine.v resultados/geo3d_engine_gold.v resultados/geo3d_core_gold.v tests/geo_ingress_tb.sv || regression=1
python3 tests/provar_stream_geometry.py | tee resultados/stream_geometry_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
run_test geo_projection GEO_PROJECTION -s geo_projection_tb rtl/geo3d/geo3d_core.v resultados/geo3d_core_gold.v tests/geo_projection_tb.sv || regression=1
python3 tests/provar_static_patterns.py | tee resultados/static_patterns_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
python3 tests/provar_window_decode.py | tee resultados/window_decode_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
python3 tests/provar_head_select.py | tee resultados/head_select_model.log
[[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
if python3 tests/copy_vectors.py 2>&1 | tee resultados/sprite_vectors.log; then
  python3 tests/provar_tagged_sprites.py | tee resultados/row_decode_model.log
  [[ "${PIPESTATUS[0]}" == 0 ]] || regression=1
  if iverilog -g2012 -s copy_tb -o resultados/sprite_copy_simv rtl/tiny9990/sprite_slot_math.v rtl/tiny9990/sprite_banked_dual.v tests/sprite_parallel_copy.v tests/sprite_banked_dual_v38_sim.v tests/copy_tb.sv 2>&1 | tee resultados/sprite_copy_compile.log; then
    vvp resultados/sprite_copy_simv "+cycles=$(wc -l < tests/copy_vectors.txt)" 2>&1 | tee resultados/sprite_copy_rtl.log
    status=${PIPESTATUS[0]}
    echo "$status" > resultados/sprite_copy.exit
    [[ "$status" == 0 ]] && grep -q '^PASS RTL copy:' resultados/sprite_copy_rtl.log || regression=1
  else regression=1; fi
else regression=1; fi
if python3 tests/flatten_sprite.py DUAL > resultados/sprite_flatten.log 2>&1; then
 run_test sprite_integration 'in tested' -s integration_tb rtl/tiny9990/sprite_slot_math.v rtl/tiny9990/sprite_banked_dual.v tests/sprite_integration_sim.sv tests/integration_tb.sv || regression=1
else regression=1; fi
if [[ "$regression" != 0 ]]; then
 tar --exclude='*_simv' --exclude='obj90' -czf RESULTADOS_TRINITY_V71.tar.gz resultados
 echo "Regressao falhou. Envie RESULTADOS_TRINITY_V71.tar.gz. Gowin omitido."
 exit 1
fi
p=PNR_INTEGRATED_AREA
GW_SH="${GW_SH:-/opt/Gowin/IDE/bin/gw_sh}"
limpar_imagens() {
 find "projetos/$p/impl" -type f \( -iname '*.fs' -o -iname '*.bit' -o -iname '*.bin' -o -iname '*.fs.gz' \) -delete 2>/dev/null || true
}
trap limpar_imagens EXIT
if [[ ! -x "$GW_SH" ]]; then
 echo "Defina GW_SH com caminho absoluto de gw_sh" | tee "resultados/$p.log"
 status=127
else
 export LD_LIBRARY_PATH="$(dirname "$(dirname "$GW_SH")")/lib"
 limpar_imagens
 echo "=== $p: medicao de area e timing; NAO GRAVAR ==="
 (cd "projetos/$p"; "$GW_SH" synth.tcl) 2>&1 | tee "resultados/$p.log"
 status=${PIPESTATUS[0]}
fi
echo "$status" > "resultados/$p.exit"
limpar_imagens
find "projetos/$p/impl" -type f \( -iname '*.rpt*' -o -iname '*.log' -o -iname '*.html' -o -iname '*.tr' -o -iname '*.json' \) -print0 2>/dev/null | while IFS= read -r -d '' f; do
 sub="${f#projetos/$p/}"
 mkdir -p "resultados/$p/$(dirname "$sub")"
 cp "$f" "resultados/$p/$sub"
done
# Only spend time compiling the real core if routing finished.
if [[ "$status" == 0 ]]; then
 echo "=== Regressao real V9990, comandos e readback (Verilator) ==="
 bash integration_lab/run_real90_readback.sh 2>&1 | tee resultados/real90_readback_compile.log
 real_status=${PIPESTATUS[0]}
 if [[ "$real_status" == 0 ]]; then
  resultados/obj90/Vreal90_readback_tb 2>&1 | tee resultados/real90_readback_rtl.log
  real_status=${PIPESTATUS[0]}
 fi
 echo "$real_status" > resultados/real90_readback.exit
 [[ "$real_status" == 0 ]] && grep -q '^PASS REAL90_READBACK ' resultados/real90_readback_rtl.log && grep -q '^PASS STOP_PREDECODE strobes=12' resultados/real90_readback_rtl.log || status=1
fi
tar --exclude='*_simv' --exclude='obj90' -czf RESULTADOS_TRINITY_V71.tar.gz resultados
echo "Envie RESULTADOS_TRINITY_V71.tar.gz mesmo em falha. NAO GRAVAR."
exit "$status"
