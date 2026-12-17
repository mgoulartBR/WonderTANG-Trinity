#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
root="$PWD"
p=PNR_INTEGRATED_AREA
GW_SH="${GW_SH:-/opt/Gowin/IDE/bin/gw_sh}"
mode="${1:-}"
case "$mode" in ""|--single|--dry-run) ;; *) echo "Uso: bash medir.sh [--single|--dry-run]"; exit 2;; esac
if [[ -d resultados ]]; then mv resultados "resultados_anterior_$(date +%Y%m%d_%H%M%S)_$$"; fi
mkdir resultados
cp -a relatorios/v71 resultados/validated_v71
cp relatorios/real90_v66_validated.log resultados/
finish() {
 tar -czf RESULTADOS_TRINITY_V72.tar.gz resultados
 echo "Envie RESULTADOS_TRINITY_V72.tar.gz. NAO GRAVAR."
}
if ! sha256sum -c referencia/inputs_v71.sha256 > resultados/input_identity.log 2>&1; then
 echo "ERRO: fontes/configuracao diferentes da V71 validada. PnR omitido." | tee resultados/RESUMO.txt
 finish; exit 1
fi
echo "SKIPPED: RTL e projeto identicos a V71 validada (1712 transacoes); apenas placement alterado em copias temporarias." > resultados/regressao_skipped.log
if [[ "$mode" != --dry-run && ! -x "$GW_SH" ]]; then
 echo "Defina GW_SH com caminho absoluto de gw_sh" | tee resultados/RESUMO.txt
 finish; exit 127
fi
work=$(mktemp -d "$root/.v72.XXXXXX") || exit 1
trap 'rm -rf -- "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
export LD_LIBRARY_PATH="$(dirname "$(dirname "$GW_SH")")/lib"
places=(2 0)
if [[ "$mode" == --single ]]; then places=(2); fi
status=1
printf 'Candidato | status | redes nao roteadas\n' > resultados/RESUMO.txt
for place in "${places[@]}"; do
 name="V71_P${place}_R1"
 dest="$root/resultados/$name"
 d="$work/$name"
 mkdir -p "$dest" "$d/projetos"
 cp -a rtl integration_lab "$d/"
 cp -a "projetos/$p" "$d/projetos/"
 proj="$d/projetos/$p"
 sed -i "s/^set_option -place_option .*/set_option -place_option $place/" "$proj/synth.tcl"
 cp "$proj/synth.tcl" "$dest/"
 echo "=== $name: RTL V71 inalterado; NAO GRAVAR ==="
 if [[ "$mode" == --dry-run ]]; then
  python3 - "$proj/budget.gprj" "$place" <<'PY'
import pathlib,sys,xml.etree.ElementTree as ET
p=pathlib.Path(sys.argv[1])
files=ET.parse(p).findall('.//File')
assert all((p.parent/f.attrib['path']).is_file() for f in files)
assert f'set_option -place_option {sys.argv[2]}' in (p.parent/'synth.tcl').read_text()
print('PASS PROJECT_FILES',len(files))
PY
  status=$?
  echo "$status" > "$dest/status.exit"
  [[ "$status" == 0 ]] || exit "$status"
  continue
 fi
 (cd "$proj" && "$GW_SH" synth.tcl) 2>&1 | tee "$dest/gowin.log"
 status=${PIPESTATUS[0]}
 echo "$status" > "$dest/status.exit"
 find "$proj/impl" -type f \( -iname '*.rpt*' -o -iname '*.log' -o -iname '*.html' -o -iname '*.tr' -o -iname '*.json' \) -print0 | while IFS= read -r -d '' f; do
  rel="${f#"$proj"/}"
  mkdir -p "$dest/$(dirname "$rel")"
  cp "$f" "$dest/$rel"
 done
 python3 tests/resumir_reset_window.py "$dest" > "$dest/RESET_WINDOW.txt" 2>&1
 nets=$(sed -n 's/.*There are total \([0-9][0-9]*\) unrouted nets.*/\1/p' "$dest/gowin.log" | tail -1)
 echo "$name | $status | ${nets:-nao informado}" | tee -a resultados/RESUMO.txt
 rm -rf -- "$d"
 # Stop on success or a different error (do not mask synthesis/configuration errors).
 if [[ "$status" == 0 ]]; then
  echo "Roteamento concluido; timing ainda deve ser revisado." | tee -a resultados/RESUMO.txt
  break
 fi
 if [[ -z "$nets" ]]; then break; fi
done
if [[ "$mode" == --dry-run ]]; then
 echo "Dry-run OK, sem Gowin, sem bitstream."
 exit 0
fi
finish
exit "$status"
