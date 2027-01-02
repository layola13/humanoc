#!/bin/sh
# rtaengine chain (no custom generator, no py):
#   crates/hb_pc_bevy/src/lib.rt --rt2sla_rt --p0--> lib.sla (bevy rt->sla, viewable)
#   host/pc.rt + crates/hb_pc_bevy/src/lib.rt + main.rt --cat--> assembled.rt
#   assembled.rt --rt2sla_rt (rt2sa-handover f3b6b700)--> main.sla
#   main.sla --xiaomao-sla frontend build --dump-sa--> main.sa
#   main.sa --sa_utf8--> main.sa --sa build-js --lib--> logic.mjs
# sa = kit-sart-js rebased on sart 41d6418 (next14).
# Toolchain locations (env-overridable):
set -eu
ROOT=$(cd "$(dirname "$0")" && pwd)
DIR=${1:-examples/demos/welcome}
RT2SLA=${RT2SLA:-$HOME/workspace/.rta-build/test/rt2sa/rt2sla_rt/rt2sla_rt}
SA_UTF8=${SA_UTF8:-$HOME/workspace/.rta-build/test/rt2sa/rt2sla_rt/sa_utf8}
SLA_FRONTEND=${SLA_FRONTEND:-$HOME/workspace/.rta-build/xiaomao/_build/default/bin/main.exe}
SA=${SA:-$HOME/workspace/.rta-build/sart-next14/sart/canonical/bin/sa-cold}
cd "$ROOT/$DIR"
"$RT2SLA" "$ROOT/crates/hb_pc_bevy/src/lib.rt" "$ROOT/crates/hb_pc_bevy/src/lib.sla" --p0
cat "$ROOT/host/pc.rt" "$ROOT/crates/hb_pc_bevy/src/lib.rt" main.rt > assembled.rt
"$RT2SLA" assembled.rt main.sla --p0
"$SLA_FRONTEND" build main.sla --dump-sa -o main.frontend_bin
"$SA_UTF8" main.sa main.sa.esc && mv main.sa.esc main.sa
"$SA" build-js main.sa --lib -o logic.mjs
echo "built $DIR/logic.mjs via rt2sa -> xiaomao-sla -> sa build-js"
