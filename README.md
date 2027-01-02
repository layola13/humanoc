# rtaengine

Rattle RT -> SLA -> SA -> JS + HTML. PlayCanvas examples.
0 wrapper: logic only in RT, JS host only registers externs.
No custom generator, no py generator.

## Chain (welcome, verified 2027-01-02)

    host/pc.rt + examples/demos/welcome/main.rt --cat--> assembled.rt
    assembled.rt --rt2sla_rt --p0--> main.sla
    main.sla --xiaomao-sla frontend build --dump-sa--> main.sa
    main.sa --sa_utf8--> main.sa --sa build-js --lib--> logic.mjs

    ./build.sh examples/demos/welcome
    node test/mock.mjs        # fake pc + real host + real logic, init+120 ticks

## Coordinates

- rt2sa: layola13/ocaml-sci branch rt2sa-handover @ f3b6b700
  (rt2sla_rt / sa_utf8 prebuilt binaries from that branch)
- SLA frontend: layola13/ocaml-sci branch xiaomao-sla.
  Pinned 3bcdffe has no `build --dump-sa` CLI for rattle_compat
  input, so built epoch125 @ 75e9f52d (dune build bin/main.exe).
- sa build-js: kit-sart-js (0466e2a, base 8ef0e09) rebased onto
  sart @ 41d6418 (next14) -> b3091ea1, one conflict in
  sa_sla/p07.rt (need_io + need_global both kept), cold build
  17/17, bin 11,119,728B.
- welcome main.rt: static mut globals (rt2sa/xiaomao shape),
  extern declarations in host/pc.rt (210 pc_*, one PlayCanvas
  API expression each), host/pc_host.mjs registers them via
  sa_set_host (+ __rt2sa_bits alias for f64 externs).

Toolchain paths in build.sh are env-overridable
(RT2SLA / SA_UTF8 / SLA_FRONTEND / SA).
vendor/ (playcanvas.mjs) and assets/ are not in git.
