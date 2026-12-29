# humanbuild skill

Build parametric humans on Bob. Read `hb_cli spec` for parameters,
`doctor` for bob/asset status. A character archive is a parameter vector
(JSON), not a baked mesh: edit parameters, rebuild, check bob's report
(watertight/volume/bbox), render with photo() for a studio shot.
Body data is mpfb2 CC0; eye system follows humanoit-style algorithms
reimplemented plugin-side. Engine is stock bob; never patch bob for human.

## Iron rules (AGENTS.md is authoritative)

- All Rattle, no Python/JS. Helper/scripting language is
  **OCaml 4.14.1**, synced with the other projects. **No `.py` files anywhere in this repo's
  own tree** (the `bob/` submodule is upstream, untouched). Entry point
  is the Rattle-compiled `hb_cli` binary.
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
