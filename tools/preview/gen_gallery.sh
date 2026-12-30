#!/bin/bash
# Regenerate preview/gallery.html: a plain image gallery
# of the bob-rendered PNG previews, grouped by example category.
# Falls back to "no image" for examples that only have a GLB, and
# "failed" for ones with neither. Idempotent.
cd /data/workspace/humanoc || exit 1
out=preview/gallery.html
dir=preview
logs=preview/logs

python3 - "$out" "$dir" "$logs" <<'PY'
import glob, json, os, sys, time
out, d, logs = sys.argv[1:4]
names = [n.strip() for n in open('preview/examples_list.txt') if n.strip()]
groups = {}
img = glb = fail = 0
for n in names:
    png = os.path.isfile(os.path.join(d, 'png', n + '.png'))
    has_glb = os.path.isfile(os.path.join(d, n + '.glb'))
    if png:
        status = 'img'; img += 1
    elif has_glb:
        status = 'glb'; glb += 1
    else:
        status = 'fail'; fail += 1
    groups.setdefault(n.split('_')[0], []).append({'name': n, 'status': status, 'png': png})
data = {
    'groups': sorted(groups.items()),
    'img': img, 'glb': glb, 'fail': fail, 'total': len(names),
    'stamp': time.strftime('%Y-%m-%d %H:%M UTC', time.gmtime()),
}
tpl = open('/data/workspace/humanoc/tools/preview/gallery_template.html').read()
open(out, 'w').write(tpl.replace('__DATA__', json.dumps(data)))
print('wrote %s: %d img, %d glb only, %d failed / %d' % (out, img, glb, fail, len(names)))
PY
