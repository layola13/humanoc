#!/bin/bash
# Benchmark every example and regenerate its preview PNG, recording
# per-example timings (compile, extract, image, render stats).
#
#   tools/preview/bench_examples.sh [name...]
#
# For each name (default: every line of preview/examples_list.txt):
#   1. compile  ocaml examples_rattle/build_example.ml <name>
#               (Rattle compile main.rt + Extract + gen.ml + bob verify)
#   2. image    bob eval --fast --frames 1 --render <name>.png on the
#               extracted mount.pipe (the preview PNG of the gallery)
# Timings come from the clock around each step; render stats
# (resolution, spp, triangles, bvh/trace/denoise ms) are parsed from
# bob's own "render ... drawn" line. Results are appended to
# build/bench/<name>.tsv and summarized by tools/preview/bench_report.ml.
# Resumable: an example with a recorded ok row is skipped unless FORCE=1.
cd "$(dirname "$0")/../.." || exit 1
root=$PWD
hb_cli="$root/build/hb_cli"
bob="$root/build/bob"
outdir=build/bench
mkdir -p "$outdir" preview/png

now() { date +%s%N; }
ms() { echo $(( ($2 - $1) / 1000000 )); }

names=("$@")
if [ ${#names[@]} -eq 0 ]; then
  mapfile -t names < preview/examples_list.txt
fi

for name in "${names[@]}"; do
  row="$outdir/$name.tsv"
  if [ "${FORCE:-0}" != 1 ] && [ -s "$row" ] && grep -q $'\tok' "$row"; then
    echo "skip $name (recorded)"; continue
  fi
  dir="build/examples_rattle/$name"
  work="build/bench_tmp/$name"
  rm -rf "$work" "$dir"; mkdir -p "$work"

  # 1. compile + extract + verify (build_example.ml, one chain)
  t0=$(now)
  if ! ocaml examples_rattle/build_example.ml "$name" --hb-cli "$hb_cli" --bob "$bob" \
       > "$work/build.log" 2>&1; then
    t1=$(now)
    printf '%s\tfail-build\t-\t-\t-\t-\t-\t%s\n' "$name" "$(ms $t0 $t1)" >> "$row"
    echo "$name FAIL(build) $(ms $t0 $t1)ms"; continue
  fi
  t1=$(now)
  proj=$(ls "$dir"/*.humanoc 2>/dev/null | head -1)
  if [ -z "$proj" ] || [ ! -s "$dir/mount.pipe" ]; then
    printf '%s\tfail-extract\t-\t-\t-\t-\t-\t%s\n' "$name" "$(ms $t0 $t1)" >> "$row"
    echo "$name FAIL(extract) $(ms $t0 $t1)ms"; continue
  fi

  # 2. image: one --fast frame with the project's own camera/size
  t2=$(now)
  if (cd "$dir" && "$bob" eval --fast --frames 1 --render "$root/$work/$name.png" mount.pipe \
        > "$root/$work/png.log" 2>&1) && [ -s "$work/$name.png" ]; then
    t3=$(now)
    mv "$work/$name.png" "preview/png/$name.png"
    stats=$(grep -o 'render [0-9x]* drawn.*' "$work/png.log" | tail -1)
    size=$(printf '%s' "$stats" | awk '{print $2}')
    spp=$(printf '%s' "$stats" | grep -o 'spp=[0-9]*' | cut -d= -f2)
    tris=$(printf '%s' "$stats" | grep -o 'tris=[0-9]*' | cut -d= -f2)
    bvh=$(printf '%s' "$stats" | grep -o 'bvh=[0-9.]*ms' | cut -d= -f2)
    trace=$(printf '%s' "$stats" | grep -o 'trace=[0-9.]*ms' | cut -d= -f2)
    den=$(printf '%s' "$stats" | grep -o 'denoise=[0-9.]*ms' | cut -d= -f2)
    printf '%s\tok\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
      "$name" "${spp:--}" "${tris:--}" "${bvh:--}" "${trace:--}" "${den:--}" \
      "$(ms $t0 $t1)" "$(ms $t2 $t3)" >> "$row"
    echo "$name ok compile=$(ms $t0 $t1)ms image=$(ms $t2 $t3)ms size=$size trace=$trace"
  else
    t3=$(now)
    printf '%s\tfail-image\t-\t-\t-\t-\t-\t%s\t%s\n' "$name" "$(ms $t0 $t1)" "$(ms $t2 $t3)" >> "$row"
    echo "$name FAIL(image) $(ms $t2 $t3)ms"
  fi
  rm -rf "$work"
done
