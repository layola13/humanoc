#!/bin/bash
# Export all examples to scene GLBs in batches of BATCH, skipping done
# ones, regenerating the preview page after each batch. Resumable.
cd /data/workspace/humanoc || exit 1
BATCH="${BATCH:-20}"
logs=preview/logs
: > build/examples_export_status.txt
batch=0
while :; do
  todo=$(while IFS= read -r n; do [ -f "preview/$n.glb" ] || [ -f "$logs/$n.export.log" ] || echo "$n"; done < preview/examples_list.txt | head -n "$BATCH")
  [ -z "$todo" ] && break
  batch=$((batch+1))
  echo "=== batch $batch: $(printf '%s\n' "$todo" | wc -l) examples ===" >> build/examples_export_status.txt
  printf '%s\n' "$todo" | xargs -P 2 -I{} /data/tmp/opencode/export_one.sh {} >> build/examples_export_status.txt
  /data/tmp/opencode/gen_index.sh >> build/examples_export_status.txt 2>&1
done
echo DONE >> build/examples_export_status.txt
/data/tmp/opencode/gen_index.sh >> build/examples_export_status.txt 2>&1
