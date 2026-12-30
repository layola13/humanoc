#!/bin/bash
# Export one example as a scene GLB for the three.js preview:
#   1. compile main.rt -> Extract (humanoc project + GLB parts)
#   2. hb_cli build-pipe -> bob primitive script
#   3. bob eval --out <name>.glb (scene, with skeleton animation,
#      lights, camera baked into the glTF)
cd /data/workspace/humanoc || exit 1
export RATTLE=/data/workspace/rattle/rattle RATTLE_SRC=/data/workspace/rattle-src/rattle
name="$1"
log="preview/logs/$name.export.log"
final="preview/$name.glb"
if [ -f "$final" ]; then echo "skip $name"; exit 0; fi
work="preview/glb_work/$name"
rm -rf "$work"; mkdir -p "$work"
start=$(date +%s)
{
  ocaml examples_rattle/build_example.ml "$name" --hb-cli build/hb_cli --bob build/bob &&
  proj=$(ls build/examples_rattle/$name/*.humanoc | head -1) &&
  build/hb_cli build-pipe < "$proj" > "$work/mount.pipe" &&
  cp build/examples_rattle/$name/*.glb build/examples_rattle/$name/*.png build/examples_rattle/$name/*.hdr "$work/" 2>/dev/null; true
} > "$log" 2>&1
if [ ! -s "$work/mount.pipe" ]; then echo "$name FAIL(extract) $(( $(date +%s) - start ))s"; exit 0; fi
(cd "$work" && /data/workspace/humanoc/build/bob eval --scene --out "$name.glb" mount.pipe >> /data/workspace/humanoc/$log 2>&1)
if [ -s "$work/$name.glb" ]; then
  mv "$work/$name.glb" "$final"
  rm -rf "$work"
  echo "$name ok $(( $(date +%s) - start ))s"
else
  echo "$name FAIL(glb) $(( $(date +%s) - start ))s"
fi
