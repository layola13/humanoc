# Browser evidence for the PlayCanvas export

Real Chromium 154 (headless, SwiftShader WebGL 2) rendering the projects
`hb_cli playcanvas-project` writes, captured 2026-12-31 on the sandbox
machine (no GPU; SwiftShader is a software GL implementation).

| File | Project | What it shows |
|---|---|---|
| `3d_scene.png` | `examples/3d_scene` | The world background colour (0.169, 0.173, 0.184 at strength 1.35 -> rgb 58,60,63), the ground disc and the cube lit by the point light. |
| `input_keyboard_input.png` | `examples/input_keyboard_input` | The scene plus the exported input loop's state (window.hbInput) after real KeyboardEvent dispatch. |

How the shots were taken (no `--screenshot` flag: it never captures a page
whose render loop never idles):

```
# a headless Chromium with software GL and a debugging port
chromium --headless=new --no-sandbox --use-gl=angle --use-angle=swiftshader \
  --enable-unsafe-swiftshader --remote-debugging-port=9227 about:blank
# serve the project (engine from a local copy of playcanvas.mjs)
python3 -m http.server 8772 --directory <dir>
# open the page in a tab, then capture that tab over CDP:
# Browser.getTargets -> Target.attachToTarget(flatten) ->
# Page.captureScreenshot(fromSurface: false)
```

The `fromSurface: false` capture is what works on software GL; the default
surface capture waits on the compositor of a continuously rendering page
and times out.

The input loop was also driven in the browser: real `KeyboardEvent`s
(`keydown` KeyA+KeyQ, `keyup` KeyA) set `window.hbInput.keys` to
`["KeyA","KeyQ"]` with `pressed` the same, then `["KeyQ"]` with
`released: ["KeyA"]`, and both one-frame sets are empty after the next
frames.
