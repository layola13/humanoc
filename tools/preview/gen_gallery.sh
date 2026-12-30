#!/bin/bash
# Regenerate the preview gallery (examples_list.txt, gallery.html,
# index.html stats/list) from examples/ + preview/png/ presence.
# Implementation is OCaml (gen_gallery.ml, AGENTS.md helper
# language; no Python in the own tree); this wrapper only fixes
# the working directory to the repo root. Idempotent.
# Traced examples need no special casing here: gallery status is
# png presence only; render mode lives in traced_examples.txt and
# render_png.sh. A traced example whose png is still a stale
# --fast frame is registered in preview/README.md, not hidden here.
cd "$(dirname "$0")/../.." || exit 1
exec ocaml tools/preview/gen_gallery.ml "$@"
