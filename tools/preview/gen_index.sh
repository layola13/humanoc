#!/bin/bash
# Regenerate preview/index.html: a three.js gallery.
# Left: filterable example list (status from <name>.glb presence).
# Right: one shared viewer canvas that loads the picked GLB, with
# orbit controls, animation playback and the file's own camera.
# Idempotent; safe to run while the export batch is still writing.
cd /data/workspace/humanoc || exit 1
out=preview/index.html
list=preview/examples_list.txt
dir=preview
logs=preview/logs

ok=0; fail=0; pending=0; total=0
items=""
while IFS= read -r name; do
  total=$((total+1))
  cat=${name%%_*}
  if [ -f "$dir/$name.glb" ]; then
    status=ok; ok=$((ok+1))
    items="$items<li data-cat=\"$cat\" data-status=\"ok\" data-name=\"$name\"><a href=\"#\" data-glb=\"$name.glb\">$name</a><span class=\"b ok\">glb</span></li>"$'\n'
  elif [ -s "$logs/$name.export.log" ] && ! grep -q 'wrote .*\.glb' "$logs/$name.export.log" && grep -qi 'fail\|error' "$logs/$name.export.log"; then
    status=fail; fail=$((fail+1))
    items="$items<li data-cat=\"$cat\" data-status=\"fail\" data-name=\"$name\">$name<span class=\"b fail\"><a href=\"../examples_logs/$name.export.log\">log</a></span></li>"$'\n'
  else
    status=pending; pending=$((pending+1))
    items="$items<li data-cat=\"$cat\" data-status=\"pending\" data-name=\"$name\">$name<span class=\"b pend\">pending</span></li>"$'\n'
  fi
done < "$list"

dsize=$(du -sh "$dir" 2>/dev/null | cut -f1)
stamp=$(date -u '+%Y-%m-%d %H:%M UTC')

cat > "$out" <<HTML
<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>humanoc examples &mdash; three.js preview</title>
<style>
:root{color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;height:100vh;display:flex;font:13px/1.4 ui-monospace,SFMono-Regular,Menlo,monospace;background:#0b0d10;color:#d7dde3;overflow:hidden}
aside{width:300px;min-width:220px;border-right:1px solid #222a31;display:flex;flex-direction:column}
aside header{padding:12px;border-bottom:1px solid #222a31}
h1{margin:0 0 6px;font-size:14px;font-weight:600}
.stats{color:#8b98a5;font-size:11px}
.stats b{color:#d7dde3}
.controls{display:flex;gap:6px;margin-top:8px;flex-wrap:wrap}
input,button{background:#1a1f25;color:#d7dde3;border:1px solid #2f3842;border-radius:6px;padding:4px 8px;font:inherit;font-size:12px}
button{cursor:pointer}
button.on{background:#2b6cb0;border-color:#2b6cb0;color:#fff}
ul{list-style:none;margin:0;padding:0;overflow:auto;flex:1}
li{display:flex;justify-content:space-between;align-items:center;gap:6px;padding:4px 12px;border-bottom:1px solid #161b21;cursor:pointer}
li:hover{background:#161b21}
li.sel{background:#1d2a38}
li a{color:#d7dde3;text-decoration:none}
main{flex:1;position:relative;min-width:0}
canvas{display:block;width:100%;height:100%}
#hud{position:absolute;left:12px;top:12px;background:#111418cc;padding:8px 12px;border-radius:8px;border:1px solid #2a3138;max-width:70%}
#hud b{color:#fff}
#err{color:#ff8a8a;white-space:pre-wrap}
label{display:inline-flex;align-items:center;gap:5px;margin-right:10px;cursor:pointer}
.b{display:inline-block;padding:0 6px;border-radius:999px;font-size:10px;border:1px solid}
.b.ok{color:#7ee2a8;border-color:#2f6b47}
.b.fail{color:#ff8a8a;border-color:#6b2f2f}
.b.fail a{color:#ff8a8a}
.b.pend{color:#e2c87e;border-color:#6b5a2f}
a{color:#8ab4f8}
</style></head><body>
<aside>
<header>
<h1>humanoc examples</h1>
<div class="stats"><b>$ok</b> glb &middot; <b>$fail</b> failed &middot; <b>$pending</b> pending &middot; $total total &middot; $dsize &middot; $stamp</div>
<div class="controls">
<input id="q" placeholder="filter&hellip;" autocomplete="off" style="flex:1;min-width:0">
<button class="f on" data-f="all">all</button>
<button class="f" data-f="ok">glb</button>
<button class="f" data-f="pending">pend</button>
<button class="f" data-f="fail">fail</button>
</div>
</header>
<ul id="list">
$items</ul>
</aside>
<main>
<canvas id="c"></canvas>
<div id="hud">
  <div><b id="name">pick an example</b></div>
  <div id="err"></div>
  <div style="margin-top:6px">
    <label><input type="checkbox" id="spin"> spin</label>
    <label><input type="checkbox" id="anim" checked> animation</label>
    <label><input type="checkbox" id="grid" checked> grid</label>
    <label><input type="checkbox" id="cam" checked> file camera</label>
  </div>
  <div style="margin-top:6px;color:#8b98a5;font-size:11px">?model=NAME.glb deep-links &middot; <a href="viewer.html">standalone viewer</a> (drag &amp; drop)</div>
</div>
</main>
<script src="gallery.js"></script>
</body></html>
HTML
echo "wrote $out: $ok glb, $fail fail, $pending pending / $total"
