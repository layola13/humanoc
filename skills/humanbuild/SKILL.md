# humanbuild skill

Build parametric humans on Bob. Entry point is the OCaml driver
(Rattle std cannot spawn bob; the driver is process/file glue only,
all semantics stay in Rattle behind hb_cli's internal stdin protocol
doctor-check/spec-argv/build-pipe/verify-check):

    ocaml tools/build.ml            # build build/hb_cli (--unproved)
    ocaml tools/humanoc.ml doctor   # bob version + spec drift check
    ocaml tools/humanoc.ml spec rig # bob spec passthrough
    ocaml tools/humanoc.ml build --project examples/smoke.humanoc --out build/human
    ocaml tools/humanoc.ml render --project examples/smoke.humanoc --out build/human --fast
    ocaml tools/humanoc.ml render --project <cornell.humanoc> --out build/cornell --size 854x480 --frames 150 --fps 30 --spp 32 --render cornell.gif
    ocaml tools/humanoc.ml selftest
    ocaml tools/humanoc.ml mcp      # MCP stdio server

bob resolves via --bob > $BOB > ~/workspace/slabob/build-daxiong/bob
> PATH; hb_cli via --hb-cli > $HB_CLI > build/hb_cli. MCP tools/list
and human_spec share one source: human_spec really returns the tool
catalog (15), part kinds (11; eye parts must bind a bone), the
.humanoc project format (keys/part shape/mesh extensions/defaults),
the Inspector seed parameters (4; domain parameters not merged yet,
stated in the summary) and the bob primitive ledger (149 = 14 used /
106 known / 29 never), all rendered from the same tables the code
enforces; other App-dependent tools still fail loudly as
not-implemented. Build today is
the declared-parts smoke shape: a .humanoc project (schema
humanoc-project/1, line key=value, one
part=name:file:preset:r,g,b[:bones[:kind]] line per part; bones is
bone[+bone...] or - for whole-pose bind, kind is body/eye/... and
eye parts must bind a bone; the smoke project is body+eye_l+eye_r)
names baked mesh files, plus optional
camera=ax,ay,az:lx,ly,lz:fov and repeated
light=sun:dx,dy,dz:r,g,b:power /
light=point:ax,ay,az:r,g,b:power:radius /
light=area:ax,ay,az:lx,ly,lz:r,g,b:power:w,h lines (ceiling
panel, Cornell shape); rig=none is a plain unbound scene (no
skeleton/clips, clip absent or none, bind bones fail loudly).
Unknown/out-of-range camera/light values fail loudly. The driver
stages parts, runs `bob eval --json --strict --scene` on the
pipe_writer script (real load/bind/mat/skeleton/cycle|pose/
clips/light/camera/render lines), and only exports the final +
mount.pipe after Rattle Verify passes (watertight, all parts,
volume > 0, zero warnings, bob's reported lights count equals
the declared count, written lists the final); failure exports
nothing. render is the same pipeline really rendering in bob:
single-frame render.png by default, --fast|--preview / --spp N /
--size WxH optional (conflicting combos fail loudly; bob would
silently accept them), --frames N>1 with --render NAME.gif|.y4m
and --fps F (default 30) is video (854x480, 150 frames, 30 fps
= 5 s). The driver always passes --frames, else bob renders a
clip project's whole cycle as a numbered png sequence. The
parametric human build (Extract from
ECS/params) is not wired yet; do not claim it. A character archive
is a parameter vector, not a baked mesh: edit parameters, rebuild,
check bob's report (watertight/volume/bbox), render with photo() for
a studio shot. Body data is mpfb2 CC0; eye system follows
humanoit-style algorithms reimplemented plugin-side. Engine is stock
bob; never patch bob for human.

## Iron rules (AGENTS.md is authoritative)

- All Rattle, no Python/JS. Helper/scripting language is
  **OCaml 4.14.1**, synced with the other projects. **No `.py` files anywhere in this repo's
  own tree** (the `bob/` submodule is upstream, untouched). Entry point
  is the OCaml driver `tools/humanoc.ml` spawning bob + the
  Rattle-compiled `hb_cli` binary.
- Every new source file and every function: **≤1000 lines**. Split by
  semantic module name, never serial-number filenames.
- No reflection anywhere: registration only via X-macro list macros
  (`components!` / `systems!` / `params!` / `loaders!`), single data
  source. Entity is a pure id; the human is an id-bearing Character
  entity with part child entities.
- Rattle compilation always `--unproved`: never verify, never check
  proofs. Low concurrency (`-j 2` or below).
- bob is a git submodule of official `bndrwe/bob`, zero changes;
  mpfb2 CC0 data only (no GPL code); humanoit algorithms only
  (no assets). Plugin crates are flat: `crates/hb_plugins_<name>/`.
- **All commits are pre-approved: commit + push without asking again**
  (push key `~/.ssh/humanoc_ed25519`, `layola13/humanoc` main).
- Per-track counts stay separate, never summed across tracks;
  copied ≠ consistent ≠ runnable. Loud failure, no silent downgrade.
