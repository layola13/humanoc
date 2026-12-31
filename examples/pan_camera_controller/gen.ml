(* Bevy examples/camera/pan_camera_controller.rs -> GLB part
   (MIT/Apache upstream). Upstream is a 2D example: Camera2d +
   PanCamera over a Sprite of branding/bevy_bird_dark.png
   (256x256, light grey three-bird silhouette) centred on the
   ClearColor dark ground. Similarity redo (2026-12-31 line8):
   the true upstream texture (pinned fetch size+md5 via
   tools/bevy_asset.ml, never committed; billboard precedent)
   on a head-on card replaces the blocky blue emblem
   stand-in. Card 2.4x2.4 centred (0,0,2), billboard basis
   (bird upright, horizontally mirrored -- bob uv residual).
   Probe finding: bob samples this mostly-transparent RGBA
   PNG upside down (icon.png's opaque circle is upright;
   RGB recode of the same pixels is upright), so gen.ml
   composites the fetched sprite over the ClearColor
   ground into an RGB8 derived texture (same bird pixels,
   alpha resolved against the exact upstream background;
   derived file gitignored, never committed).
   Sprite/2D pan-zoom input and Camera2d ortho remain
   blocked, registered in pan_camera_controller.humanoc.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry cuboid via tools/hb_geometry.ml (hb_cli
   geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated
   each run. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

(* RGBA8 PNG -> RGB8 composited over (40,42,46), using
   png_palette's inflate (no Python, no new tool). *)
let composite_over_clear src dst =
  let s = Png_palette.read_file src in
  let w = ref 0 and h = ref 0 in
  let idat = Buffer.create 1024 in
  let pos = ref 8 in
  while !pos + 8 <= String.length s do
    let len = Png_palette.be32 s !pos in
    let typ = String.sub s (!pos + 4) 4 in
    let data = String.sub s (!pos + 8) len in
    (match typ with
     | "IHDR" ->
         w := Png_palette.be32 data 0;
         h := Png_palette.be32 data 4;
         if Char.code data.[8] <> 8 || Char.code data.[9] <> 6
            || Char.code data.[12] <> 0 then
           failwith "pan gen: want non-interlaced RGBA8 PNG"
     | "IDAT" -> Buffer.add_string idat data
     | _ -> ());
    pos := !pos + 12 + len
  done;
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let row_bytes = !w * 4 in
  let rows = Array.make !h "" in
  for y = 0 to !h - 1 do
    let off = y * (1 + row_bytes) in
    let filter = Char.code raw.[off] in
    let row = Bytes.of_string (String.sub raw (off + 1) row_bytes) in
    let prev =
      if y = 0 then Bytes.make row_bytes '\000'
      else Bytes.of_string rows.(y - 1) in
    for x = 0 to row_bytes - 1 do
      let a = if x < 4 then 0 else Char.code (Bytes.get row (x - 4)) in
      let b = Char.code (Bytes.get prev x) in
      let c = if x < 4 then 0 else Char.code (Bytes.get prev (x - 4)) in
      let v = Char.code (Bytes.get row x) in
      let r =
        match filter with
        | 0 -> v
        | 1 -> v + a
        | 2 -> v + b
        | 3 -> v + (a + b) / 2
        | 4 ->
            let p = a + b - c in
            let pa = abs (p - a) and pb = abs (p - b)
            and pc = abs (p - c) in
            v + (if pa <= pb && pa <= pc then a
                 else if pb <= pc then b else c)
        | _ -> failwith "pan gen: bad PNG filter" in
      Bytes.set row x (Char.chr (r land 0xFF))
    done;
    rows.(y) <- Bytes.to_string row
  done;
  let bg = (40, 42, 46) in
  let out = Bytes.make (!w * !h * 3) '\000' in
  for y = 0 to !h - 1 do
    for x = 0 to !w - 1 do
      let i = x * 4 and o = (y * !w + x) * 3 in
      let alpha = Char.code rows.(y).[i + 3] in
      let (br, bgc, bb) = bg in
      let blend fg bgv = (fg * alpha + bgv * (255 - alpha)) / 255 in
      Bytes.set out o
        (Char.chr (blend (Char.code rows.(y).[i]) br));
      Bytes.set out (o + 1)
        (Char.chr (blend (Char.code rows.(y).[i + 1]) bgc));
      Bytes.set out (o + 2)
        (Char.chr (blend (Char.code rows.(y).[i + 2]) bb))
    done
  done;
  Png_palette.write_png_rgb8 dst !w !h (Bytes.to_string out)

let () =
  Hb_geometry.obox_scene "bird_card.glb" (0., 0., 2.)
    ((-1., 0., 0.), (0., 0., -1.), (0., -1., 0.))
    (1.2, 1.2, 0.02);
  Bevy_asset.fetch "assets/branding"
    [ ("bevy_bird_dark.png", 10450,
       "7d5f57e1b8378d5be1da8368ffd74d65") ];
  composite_over_clear "bevy_bird_dark.png" "bevy_bird_comp.png";
  print_endline "pan_camera_controller: bird card + true texture ready"
