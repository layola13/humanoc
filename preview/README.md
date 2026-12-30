# preview/ &mdash; rendered previews and viewer pages

Static previews of every example, generated with the local Rattle toolchain
(`build/hb_cli`, `build/bob`):

- `png/<example>.png` &mdash; bob `--fast` render of the example's project
  (its own camera and resolution, frame 0 for animation projects), 218 of 222.
- `gallery.html` &mdash; plain image gallery of all PNG previews, grouped by
  category; works without WebGL or JS frameworks.
- `index.html` + `gallery.js` &mdash; interactive three.js gallery of the
  exported scene GLBs (orbit, animation playback, file camera). Falls back to
  the static PNGs when the browser has no WebGL.
- `viewer.html` + `viewer.js` &mdash; standalone drag-and-drop GLB viewer.
- `logs/` &mdash; the extraction and render log of each example.

The GLB exports themselves are not committed (about 69 MB); regenerate them
locally with the scripts in `tools/preview/`:

```
tools/preview/export_all.sh     # scene GLBs -> preview/*.glb (bob eval --scene)
tools/preview/render_png.sh <e>  # one static PNG -> preview/png/<e>.png
tools/preview/gen_gallery.sh    # rebuild gallery.html from preview/png
tools/preview/gen_index.sh      # rebuild index.html from the GLB list
```

Not previewed (needs external data or has a non-deterministic extract):
`human`, `human_full`, `human_rig` need the external mpfb2 CC0 data
(`$MPFB_DATA`); `showcase_mines` extracts a different part set than the
committed project.
