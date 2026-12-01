#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="${CAD_BIN:-$HOME/gitPackages/digital-logic-design-tools/oss-cad-suite-2026-07-24/bin}:$PATH"
D=${DIV_BITS:-8}; [[ $D =~ ^([1-9]|1[0-6])$ ]] || exit 2
mkdir -p build
for B in 2 "$D"; do
  iverilog -g2012 -s tb -Ptb.DIV_BITS="$B" -o build/tb tb.sv rtl/*.v
  vvp build/tb | tee "build/sim_$B.log"
done
yosys -Q -ql build/synth.log -p "read_verilog rtl/serial_endpoint.v rtl/sala_transport.v rtl/link32_tx.v; chparam -set DIV_BITS $D link32_tx; hierarchy -check -top link32_tx; synth_gowin -top link32_tx -json build/link32_tx.json; check -assert"
nextpnr-himbaechel --device GW2AR-LV18EQ144PC8/I7 --vopt family=GW2A-18C --vopt cst=board.cst --json build/link32_tx.json --write build/routed.json --report build/timing.json --freq 40 --seed 1 > build/route.log 2>&1
gowin_pack -d GW2A-18C -o build/link32_tx.fs build/routed.json >build/pack.log 2>&1
test -s build/link32_tx.fs
sha256sum build/link32_tx.fs build/routed.json build/timing.json rtl/*.v board.cst tb.sv build.sh | tee build/SHA256SUMS
