(* Bevy examples/3d/parallax_mapping.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Cuboid::default (1x1x1) cube at
   origin with parallax material (cube_color/cube_normal/
   cube_depth textures, parallax_depth_scale 0.09, Relief
   max_steps 4, max layers 32, roughness 0.4); Plane3d 10x10
   srgb_u8(0,80,0) at bevy y=-1; PointLight bevy (2,1,-1.1)
   with white r=0.05 marker; camera bevy (1.5,1.5,1.5)
   ->origin fov 45; four 40^3 background cubes, same material,
   at bevy (+-45,0,0)/(0,0,+-45). Bevy y-up -> bob z-up.
   Asset audit B (3d i-p) flip: cube_color.png is the TRUE
   upstream texture (pinned fetch size+md5 via
   tools/bevy_asset.ml, never committed; bevy MIT/Apache,
   CREDITS.md no independent line for parallax_example),
   sampled uv=true on the plain upstream cube + background
   cubes, retiring the procedural stone-tile relief proxy.
   Blocked, not faked: cube_normal.png (33731 bytes) /
   cube_depth.png (10735 bytes) normal+depth parallax shader,
   tangents, Relief steps -- bob has no such surface, so the
   relief illusion is absent; spin/camera cycling/controls/
   text static t=0, UI excluded.
   Parts are GLB (AGENTS.md default, not OBJ) via hb_geometry;
   run with cwd = this directory. Generated .glb/.png are
   gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

let header = {|
# Bevy examples/3d/parallax_mapping.rs semantic copy
# (MIT/Apache bevy): 1x1x1 cube, parallax material (color/
# normal/depth textures, depth_scale 0.09, Relief 4 steps,
# 32 layers, roughness 0.4); 10x10 plane srgb(0,80,0) at
# bevy y=-1; point light bevy (2,1,-1.1) + marker sphere;
# camera bevy (1.5,1.5,1.5)->origin fov 45; four 40^3
# background cubes, same material, at (+-45,0,0)/(0,0,+-45).
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y).
# TRUE asset: cube_color.png pinned fetch size+md5, never
# committed, uv=true on cube + background cubes (audit B
# flip, stone-tile proxy retired).
# Blocked: cube_normal/cube_depth parallax shader + tangents
# + Relief (no bob surface, relief illusion absent); spin,
# camera cycle, controls, text static t=0; UI excluded.
# - Detail pass line4 2026-12-31 (batch D): area wash
#   650->350, plane exact upstream srgb(0,80,0), cube
#   roughness 0.4 numeric (upstream material value).
#   Present: true cube_color texture, marker sphere,
#   background cubes. Missing/blocked: parallax/normal/
#   depth shader + relief, spin/camera cycle/UI.
# Regenerate: (cd examples/parallax_mapping && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/parallax_mapping/parallax_mapping.humanoc \
#     --out build/examples/parallax_mapping --fast --size 854x480 \
#     --frames 150 --fps 30 --render parallax_mapping.gif
schema=humanoc-project/1
character_id=18
topology=bevy-parallax-mapping/1
params_hash=parallax_mapping
rig=none
ground=false
camera=1.65,-1.65,1.65:0,0,0:45
light=point:2,1.1,1:1,1,1:90:0.05
light=area:0,-4,4:0,0,0:1,0.98,0.94:350:8,5
background=0.169,0.173,0.184:2
exposure=0.05
part=cube_base:cube_base.glb:matte:1,1,1
part=plane:plane.glb:matte:0,0.314,0
part=light_sphere:light_sphere.glb:neon:1,1,1
part=bg_px:bg_px.glb:matte:1,1,1
part=bg_nx:bg_nx.glb:matte:1,1,1
part=bg_py:bg_py.glb:matte:1,1,1
part=bg_ny:bg_ny.glb:matte:1,1,1
texture=cube_base;file=cube_color_rgb.png;tscale=1;uv=true
texture=bg_px;file=cube_color_rgb.png;tscale=1;uv=true
texture=bg_nx;file=cube_color_rgb.png;tscale=1;uv=true
texture=bg_py;file=cube_color_rgb.png;tscale=1;uv=true
texture=bg_ny;file=cube_color_rgb.png;tscale=1;uv=true
mat=cube_base;roughness=0.4
mat=bg_px;emissive=0.45,0.42,0.38;emission=0.3
mat=bg_nx;emissive=0.45,0.42,0.38;emission=0.3
mat=bg_py;emissive=0.45,0.42,0.38;emission=0.3
mat=bg_ny;emissive=0.45,0.42,0.38;emission=0.3
|}

(* bob's picture reader rejects interlaced PNG; cube_color.png
   is Adam7 RGBA8. Lossless recode to RGB8 (same pixels, alpha
   dropped -- upstream alpha is opaque stone; derived file
   never committed), reusing tools/png_palette.ml inflate +
   PNG writer. *)
let deinterlace_rgb8 src dst =
  let s = Png_palette.read_file src in
  let w = ref 0 and h = ref 0 in
  let idat = Buffer.create 65536 in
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
            || Char.code data.[12] <> 1 then
           failwith "cube_color.png: want interlaced RGBA8"
     | "IDAT" -> Buffer.add_string idat data
     | _ -> ());
    pos := !pos + 12 + len
  done;
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let out = Bytes.make (!w * !h * 3) '\000' in
  let off = ref 0 in
  List.iter
    (fun (x0, y0, dx, dy) ->
       let pw = if !w > x0 then (!w - x0 + dx - 1) / dx else 0 in
       let ph = if !h > y0 then (!h - y0 + dy - 1) / dy else 0 in
       let prev = ref (Bytes.make (pw * 4) '\000') in
       for py = 0 to ph - 1 do
         let filter = Char.code raw.[!off] in
         let row = Bytes.of_string
             (String.sub raw (!off + 1) (pw * 4)) in
         off := !off + 1 + pw * 4;
         for x = 0 to pw * 4 - 1 do
           let a = if x < 4 then 0
             else Char.code (Bytes.get row (x - 4)) in
           let b = Char.code (Bytes.get !prev x) in
           let c = if x < 4 then 0
             else Char.code (Bytes.get !prev (x - 4)) in
           let v = Char.code (Bytes.get row x) in
           let r = match filter with
             | 0 -> v | 1 -> v + a | 2 -> v + b
             | 3 -> v + (a + b) / 2
             | 4 ->
                 let p = a + b - c in
                 let pa = abs (p - a) and pb = abs (p - b)
                 and pc = abs (p - c) in
                 v + (if pa <= pb && pa <= pc then a
                      else if pb <= pc then b else c)
             | _ -> failwith "cube_color.png: bad filter" in
           Bytes.set row x (Char.chr (r land 0xFF))
         done;
         prev := row;
         let y = y0 + py * dy in
         for px = 0 to pw - 1 do
           let x = x0 + px * dx in
           let o = (y * !w + x) * 3 and i = px * 4 in
           Bytes.set out o (Bytes.get row i);
           Bytes.set out (o + 1) (Bytes.get row (i + 1));
           Bytes.set out (o + 2) (Bytes.get row (i + 2))
         done
       done)
    [ (0,0,8,8); (4,0,8,8); (0,4,4,8); (2,0,4,4);
      (0,2,2,4); (1,0,2,2); (0,1,1,2) ];
  Png_palette.write_png_rgb8 dst !w !h (Bytes.to_string out);
  Printf.printf "parallax_mapping: %s -> %s (%dx%d deinterlaced)\n%!"
    src dst !w !h

let () =
  Bevy_asset.fetch "assets/textures/parallax_example"
    [ ("cube_color.png", 685833, "3081f3fc84c6865f8de29bdfb149d9c2") ];
  deinterlace_rgb8 "cube_color.png" "cube_color_rgb.png";
  Hb_geometry.box_scene "cube_base.glb" (0., 0., 0.) (1., 1., 1.) 0.;
  Hb_geometry.box_scene "plane.glb" (0., 0., -1.01) (10., 10., 0.02) 0.;
  Hb_geometry.sphere_scene "light_sphere.glb" (2., 1.1, 1.) 0.05 16 12;
  List.iter
    (fun (name, centre) ->
       Hb_geometry.box_scene (name ^ ".glb") centre (40., 40., 40.) 0.)
    [ ("bg_px", (45., 0., 0.)); ("bg_nx", (-45., 0., 0.));
      ("bg_py", (0., 45., 0.)); ("bg_ny", (0., -45., 0.)) ];
  let oc = open_out "parallax_mapping.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "parallax_mapping: 7 scene parts + true cube_color texture"
