#!/bin/bash
# Render one static preview PNG per example with bob, for the
# no-WebGL fallback of the gallery: preview/png/<example>.png,
# project camera, animation frame 0. Size is forced 854x480
# (AGENTS.md preview spec, matching the bevy.org landscape
# previews and the 480p video): the project render() default
# is 640x800 portrait, which systematically cropped subjects
# and sank the SIMILARITY composition score (docs/SIMILARITY.md
# P0); --size overrides it here so previews cannot regress.
#
# Mode: --fast (drawn) by default, EXCEPT examples registered in
# tools/preview/traced_examples.txt (depth_of_field, motion_blur,
# ssao, ssr, volumetric_fog): their subject does not exist under
# --fast (no lens/motion blur, no occlusion/reflection, no fog
# beams), so they render with the path tracer (--spp N from the
# registry, or bob default spp for --no-fast-only registrations).
# Registry mirrors each examples/<name>/<name>.humanoc header;
# see preview/README.md "traced 例登记".
#
# Usage:
#   tools/preview/render_png.sh [--force] [--dry-run] <example>
#   tools/preview/render_png.sh --traced [--spp N] [--force] <example>
#   tools/preview/render_png.sh --list-traced
# --force    re-render even if preview/png/<example>.png exists
#            (required to replace a stale --fast frame of a
#            traced example; without it existing pngs are skipped)
# --dry-run  print mode + exact bob argv, render nothing
# --traced   force path tracer for an unregistered example
# --spp N    path tracer with N spp (implies --traced; overrides
#            the registry spp for this run only)
# --fast     force drawn mode; REFUSED for registered traced
#            examples (would silently produce a subject-less
#            preview) -- probe --fast with bob directly instead.
# Env: BOB overrides the bob binary (default <repo>/build/bob).
set -u
root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root" || exit 1
bob="${BOB:-$root/build/bob}"
registry="tools/preview/traced_examples.txt"

usage() { sed -n '2,32p' "$0" | sed 's/^# \{0,1\}//'; }

force=0 dry=0 mode="" spp="" name=""
while [ $# -gt 0 ]; do
  case "$1" in
    --force) force=1 ;;
    --dry-run) dry=1 ;;
    --traced) mode=traced ;;
    --fast)
      [ "$mode" = traced ] && { echo "render_png: --fast conflicts with --traced/--spp" >&2; exit 2; }
      mode=fast ;;
    --spp)
      [ $# -ge 2 ] || { echo "render_png: --spp needs a value" >&2; exit 2; }
      case "$2" in ''|*[!0-9]*|0) echo "render_png: --spp must be a positive integer: $2" >&2; exit 2;; esac
      [ "$mode" = fast ] && { echo "render_png: --spp conflicts with --fast (drawn mode has no sampling)" >&2; exit 2; }
      spp="$2"; mode=traced; shift ;;
    --list-traced)
      grep -vE '^[[:space:]]*(#|$)' "$registry"; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    --*) echo "render_png: unknown flag: $1" >&2; exit 2 ;;
    *)
      [ -z "$name" ] || { echo "render_png: one example at a time: $name $1" >&2; exit 2; }
      name="$1" ;;
  esac
  shift
done
[ -n "$name" ] || { usage >&2; exit 2; }
case "$name" in */*|.*) echo "render_png: bad example name: $name" >&2; exit 2;; esac

# Registry lookup: "<example> <spp|default> <reason...>"
reg_spp=$(awk -v n="$name" '$1 == n { print $2; exit }' "$registry")
if [ -n "$reg_spp" ]; then
  if [ "$mode" = fast ]; then
    echo "render_png: $name is a registered traced example ($registry);" >&2
    echo "  --fast cannot show its subject, refusing to write a drawn preview." >&2
    echo "  Re-render traced: tools/preview/render_png.sh --force $name" >&2
    exit 2
  fi
  mode=traced
  [ -z "$spp" ] && [ "$reg_spp" != default ] && spp="$reg_spp"
fi
[ -z "$mode" ] && mode=fast

out="preview/png/$name.png"
dir="build/examples_rattle/$name"
log="preview/logs/$name.png.log"
tmp="build/png_tmp/$name"
if [ "$mode" = traced ]; then
  if [ -n "$spp" ]; then mode_args="--spp $spp"; else mode_args="(no --fast, bob default spp)"; fi
else
  mode_args="--fast"
fi
echo "$name mode=$mode $mode_args -> $out"

if [ "$dry" = 1 ]; then
  echo "dry-run: (cd $dir && $bob eval $mode_args --size 854x480 --frames 1 --render $root/$tmp/$name.png mount.pipe) > $log"
  [ -d "$dir" ] || echo "dry-run: note: $dir missing, extract first (build_example.ml $name)"
  [ -f "$out" ] && [ "$force" = 0 ] && echo "dry-run: note: $out exists, real run would skip without --force"
  exit 0
fi
if [ -f "$out" ] && [ "$force" = 0 ]; then
  echo "skip $name (exists; --force to re-render)"
  exit 0
fi
[ -d "$dir" ] || { echo "$name FAIL(no-extract: $dir)"; exit 1; }
[ -x "$bob" ] || { echo "$name FAIL(no-bob: $bob, set BOB=)"; exit 1; }
mkdir -p preview/png preview/logs
rm -rf "$tmp"; mkdir -p "$tmp"
if (cd "$dir" && "$bob" eval $([ "$mode" = fast ] && echo --fast) \
      $([ "$mode" = traced ] && [ -n "$spp" ] && echo --spp "$spp") \
      --size 854x480 --frames 1 --render "$root/$tmp/$name.png" mount.pipe \
      > "$root/$log" 2>&1); then
  if [ -f "$tmp/$name.png" ]; then
    mv "$tmp/$name.png" "$out"
  else
    # Animation projects may write a numbered sequence; keep frame 0.
    first=$(ls "$tmp"/*.png 2>/dev/null | head -1)
    [ -n "$first" ] && mv "$first" "$out"
  fi
  rm -rf "$tmp"
  if [ -f "$out" ]; then echo "$name ok ($mode $mode_args)"; else echo "$name FAIL(no-png)"; exit 1; fi
else
  rm -rf "$tmp"
  echo "$name FAIL(bob, see $log)"
  exit 1
fi
