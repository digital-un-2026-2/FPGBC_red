#!/usr/bin/env bash
set -eu -o pipefail
cd "$(dirname "$0")/.."
export PATH="${CAD_BIN:-$HOME/gitPackages/digital-logic-design-tools/oss-cad-suite-2026-07-24/bin}:$PATH"
b=build/placa_eco
mkdir -p "$b"
src=(rtl/*.v placa_eco/eco_modular.v)
for d in 2 8; do
  iverilog -g2012 -Irtl -s tb -Ptb.DIV_BITS=$d -o "$b/tb" placa_eco/tb.sv "${src[@]}"
  vvp "$b/tb" > "$b/sim_$d.log"
done
yosys -Q -ql "$b/synth.log" -p "read_verilog -Irtl ${src[*]}; hierarchy -check -top eco_modular; select -assert-count 1 eco_modular/t:link32_top; synth_gowin -top eco_modular -json $b/net.json; check -assert"
for seed in {2..18}; do
 if nextpnr-himbaechel --device GW2AR-LV18EQ144PC8/I7 --vopt family=GW2A-18C --vopt cst=placa_eco/board.cst --json "$b/net.json" --write "$b/routed.json" --report "$b/timing.json" --freq 40 --seed "$seed" >"$b/route.log" 2>&1 && ! grep -Ei '(hold violation|negative slack|\(FAIL at)' "$b/route.log"; then
  gowin_pack -d GW2A-18C -o "$b/eco_modular.fs" "$b/routed.json" >"$b/pack.log" 2>&1
  sha256sum "$b/eco_modular.fs" "$b/timing.json" placa_eco/* rtl/*.v rtl/*.vh > "$b/SHA256SUMS"
  printf 'Packed seed %s\n' "$seed"; exit 0
 fi
done
exit 1
