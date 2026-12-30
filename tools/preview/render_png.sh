#!/bin/bash
# Render one static preview PNG per example with bob (--fast, the
# project's own camera/size), for the no-WebGL fallback of the gallery.
# Animation projects write a numbered frame sequence; only frame 0 is
# kept (the mid-cycle pose the single-frame render starts from).
cd /data/workspace/humanoc || exit 1
name="$1"
out="preview/png/$name.png"
[ -f "$out" ] && { echo "skip $name"; exit 0; }
dir="build/examples_rattle/$name"
[ -d "$dir" ] || { echo "$name FAIL(no-extract)"; exit 0; }
log="preview/logs/$name.png.log"
tmp="build/png_tmp/$name"
rm -rf "$tmp"; mkdir -p "$tmp"
if (cd "$dir" && /data/workspace/humanoc/build/bob eval --fast --frames 1 --render "/data/workspace/humanoc/$tmp/$name.png" mount.pipe > "/data/workspace/humanoc/$log" 2>&1); then
  if [ -f "$tmp/$name.png" ]; then
    mv "$tmp/$name.png" "$out"
  else
    first=$(ls "$tmp"/*.png 2>/dev/null | head -1)
    [ -n "$first" ] && mv "$first" "$out"
  fi
  rm -rf "$tmp"
  [ -f "$out" ] && echo "$name ok" || echo "$name FAIL(no-png)"
else
  rm -rf "$tmp"
  echo "$name FAIL"
fi
