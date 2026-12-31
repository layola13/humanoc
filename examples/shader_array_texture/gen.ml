(* Bevy examples/shader/array_texture.rs -> GLB parts
   (MIT/Apache upstream). Semantics: 11 Cuboids at bevy
   x=-4.5..5.5 step 1 (x+0.5 for x in -5..=5), directional
   light from (3,2,1), camera (5,5,5)->(1.5,0,0); a
   texture_2d_array with 4 layers (array_texture.png split
   into 4 rows), each cube's MeshTag selects its layer and
   tags cycle every 1.5 s. The four layers are baked here
   as four distinct face-tile patterns (checker / stripes /
   diagonal / cross in red/green/blue/yellow) assigned by
   the same tag = x mod 4 rule at t=0.
   BLOCKED: bob/project form has NO custom-shader surface --
   no texture_2d_array, no MeshTag, no sampler; the PNG
   asset is not copied and the 1.5 s tag cycling is a
   static snapshot. Layer patterns are an equivalent
   visualisation, not the upstream texels.
   Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y).
   Parts are GLB via tools/hb_geometry.ml (hb_geometry), one part per primitive;
   gen.ml also writes the .humanoc. .glb are gitignored. *)
#use "../../tools/hb_geometry.ml";;
type vec3 = float * float * float
let pi = 4.0 *. atan 1.0
let add (a,b,c) (d,e,f) : vec3 = (a+.d, b+.e, c+.f)
let sub (a,b,c) (d,e,f) : vec3 = (a-.d, b-.e, c-.f)
let scale s (a,b,c) : vec3 = (s*.a, s*.b, s*.c)
let cross (a,b,c) (d,e,f) : vec3 =
  (b*.f-.c*.e, c*.d-.a*.f, a*.e-.b*.d)
let dot (a,b,c) (d,e,f) = a*.d +. b*.e +. c*.f
let norm v = sqrt (dot v v)
let normalize v =
  let l = norm v in
  if l < 1e-12 then failwith "gen: zero vector" else scale (1./.l) v
let pt x y z : vec3 = (x,y,z)

(* Each primitive is its OWN part (colour name + counter): bob
   verify rejects a part whose components intersect (negative
   genus / non-manifold), so intersecting bars/strokes must not
   share a part. Each primitive is a closed solid, oriented by
   signed volume. write_all also emits the .humanoc part list. *)
(* Geometry via hb_geometry (hb_cli geometry): each primitive
   is its OWN part (colour name + counter; bob verify rejects
   intersecting components in one part) registered as a spec
   closure; write_all generates every GLB with the matching
   hb_geometry builder -- cuboid / square-section bar+tube /
   sphere-uv / cone / cylinder. No mesh data in OCaml. *)
type spec = string -> unit
let cur_preset = ref "plastic"
let cur_rgb = ref (0.95, 0.95, 0.95)
let clamp01 x = max 0. (min 1. x)
let col preset r g b =
  cur_preset := preset;
  cur_rgb := (clamp01 r, clamp01 g, clamp01 b)
let palette = [
  ("ground","matte",(0.10,0.11,0.13));
  ("red","plastic",(1.,0.15,0.15)); ("green","plastic",(0.15,1.,0.25));
  ("blue","plastic",(0.25,0.45,1.)); ("yellow","plastic",(1.,0.85,0.15));
  ("cyan","plastic",(0.15,0.9,1.)); ("magenta","plastic",(1.,0.3,0.9));
  ("orange","plastic",(1.,0.55,0.15)); ("white","plastic",(0.95,0.95,0.95));
  ("gray","plastic",(0.55,0.58,0.62)); ("dark","plastic",(0.16,0.17,0.2));
  ("panel","plastic",(0.13,0.16,0.22)); ("skin","plastic",(0.55,0.4,0.3)) ]
let named name =
  let (_, preset, (r,g,b)) =
    List.find (fun (n,_,_) -> n = name) palette in
  col preset r g b
let parts : (string * string * (float*float*float) * spec) list ref =
  ref []
let part_counter = ref 0
let register name spec =
  incr part_counter;
  parts := (Printf.sprintf "%s_%d" name !part_counter,
            !cur_preset, !cur_rgb, spec) :: !parts

let box name centre size =
  register name (fun path ->
    Hb_geometry.box_scene path centre size 0.)

(* Square-section bar centred on segment a->b, half-thickness h:
   the gizmo/line primitive (bob has no 1px line surface). *)
let bar name a b h =
  if norm (sub b a) < 1e-9 then ()
  else register name (fun path -> Hb_geometry.bar_scene path a b h)

(* Square-section tube along a polyline: ONE closed component
   (separate intersecting bars in one part fail bob verify). *)
let tube name pts h closed =
  if List.length pts < 2 then failwith "gen: tube needs >= 2 points";
  register name (fun path -> Hb_geometry.tube_scene path pts h closed)
let polyline name pts h = tube name pts h false

let sphere name c r =
  register name (fun path -> Hb_geometry.sphere_scene path c r 14 9)

(* Closed cone: circular base at [base] facing away from [tip]. *)
let cone name base tip r =
  register name (fun path -> Hb_geometry.cone_scene path base tip r 14)

let arrow name a b h head_r =
  let dir = normalize (sub b a) in
  let shaft_end = sub b (scale (head_r*.2.2) dir) in
  bar name a shaft_end h;
  cone name shaft_end b head_r

(* Circle/arc of bars in the plane spanned by unit axes u,v. *)
let arc name c r u v a0 a1 h =
  let n = max 8 (int_of_float (abs_float (a1-.a0) /. (2.*.pi) *. 36.)) in
  let pts = List.init (n+1) (fun i ->
    let t = a0 +. (a1-.a0) *. float i /. float n in
    add c (add (scale (r*.cos t) u) (scale (r*.sin t) v))) in
  polyline name pts h
let circle name c r u v h =
  let n = 36 in
  let pts = List.init n (fun i ->
    let t = 2.*.pi *. float i /. float n in
    add c (add (scale (r*.cos t) u) (scale (r*.sin t) v))) in
  tube name pts h true

let rect_wire name c u v hw hh h =
  let c1 = add c (add (scale (-.hw) u) (scale (-.hh) v))
  and c2 = add c (add (scale hw u) (scale (-.hh) v))
  and c3 = add c (add (scale hw u) (scale hh v))
  and c4 = add c (add (scale (-.hw) u) (scale hh v)) in
  tube name [c1;c2;c3;c4] h true

let cuboid_wire name (cx,cy,cz) (sx,sy,sz) h =
  let x0=cx-.sx/.2. and x1=cx+.sx/.2. and y0=cy-.sy/.2.
  and y1=cy+.sy/.2. and z0=cz-.sz/.2. and z1=cz+.sz/.2. in
  let cs = [(x0,y0,z0);(x1,y0,z0);(x1,y1,z0);(x0,y1,z0);
            (x0,y0,z1);(x1,y0,z1);(x1,y1,z1);(x0,y1,z1)] in
  List.iter (fun (a,b) ->
    bar name (List.nth cs a) (List.nth cs b) h)
    [(0,1);(1,2);(2,3);(3,0);(4,5);(5,6);(6,7);(7,4);
     (0,4);(1,5);(2,6);(3,7)]

let grid name c hw hd step h =
  let (cx,cy,cz) = c in
  let x = ref (-.hw) in
  while !x <= hw +. 1e-6 do
    bar name (cx+. !x, cy-.hd, cz) (cx+. !x, cy+.hd, cz) h;
    x := !x +. step
  done;
  let y = ref (-.hd) in
  while !y <= hd +. 1e-6 do
    bar name (cx-.hw, cy+. !y, cz) (cx+.hw, cy+. !y, cz) h;
    y := !y +. step
  done

(* Sine waveform polyline in the XZ plane at depth y. *)
let wave name x0 x1 y zc amp cycles h =
  let n = 64 in
  let pts = List.init (n+1) (fun i ->
    let t = float i /. float n in
    (x0 +. (x1-.x0)*.t, y,
     zc +. amp *. sin (2.*.pi*.cycles*.t))) in
  polyline name pts h

(* Stroke-font text as bars: geometric approximation only. bob /
   project form has no font or text-gizmo surface (blocked). *)
let glyphs = [
 ('A',"0,0-0.5,1;0.5,1-1,0;0.25,0.5-0.75,0.5");
 ('B',"0,0-0,1;0,1-0.7,1;0.7,1-0.7,0.55;0.7,0.55-0,0.5;0.7,0.55-0.8,0;0.8,0-0,0");
 ('C',"1,1-0,1;0,1-0,0;0,0-1,0");
 ('D',"0,0-0,1;0,1-0.7,0.8;0.7,0.8-0.7,0.2;0.7,0.2-0,0");
 ('E',"1,1-0,1;0,1-0,0;0,0-1,0;0,0.5-0.7,0.5");
 ('F',"1,1-0,1;0,1-0,0;0,0.5-0.7,0.5");
 ('G',"1,1-0,1;0,1-0,0;0,0-1,0;1,0-1,0.5;1,0.5-0.5,0.5");
 ('H',"0,0-0,1;1,0-1,1;0,0.5-1,0.5");
 ('I',"0.5,0-0.5,1;0,1-1,1;0,0-1,0");
 ('J',"1,1-1,0;1,0-0,0;0,0-0,0.3");
 ('K',"0,0-0,1;1,1-0,0.5;0,0.5-1,0");
 ('L',"0,1-0,0;0,0-1,0");
 ('M',"0,0-0,1;0,1-0.5,0.4;0.5,0.4-1,1;1,1-1,0");
 ('N',"0,0-0,1;0,1-1,0;1,0-1,1");
 ('O',"0,0-0,1;0,1-1,1;1,1-1,0;1,0-0,0");
 ('P',"0,0-0,1;0,1-1,1;1,1-1,0.5;1,0.5-0,0.5");
 ('Q',"0,0-0,1;0,1-1,1;1,1-1,0;1,0-0,0;0.6,0.3-1,0");
 ('R',"0,0-0,1;0,1-1,1;1,1-1,0.5;1,0.5-0,0.5;0.5,0.5-1,0");
 ('S',"1,1-0,1;0,1-0,0.5;0,0.5-1,0.5;1,0.5-1,0;1,0-0,0");
 ('T',"0,1-1,1;0.5,1-0.5,0");
 ('U',"0,1-0,0;0,0-1,0;1,0-1,1");
 ('V',"0,1-0.5,0;0.5,0-1,1");
 ('W',"0,1-0.25,0;0.25,0-0.5,0.6;0.5,0.6-0.75,0;0.75,0-1,1");
 ('X',"0,0-1,1;0,1-1,0");
 ('Y',"0,1-0.5,0.5;1,1-0.5,0.5;0.5,0.5-0.5,0");
 ('Z',"0,1-1,1;1,1-0,0;0,0-1,0");
 ('0',"0,0-0,1;0,1-1,1;1,1-1,0;1,0-0,0");
 ('1',"0.3,0.8-0.6,1;0.6,1-0.6,0;0.3,0-0.9,0");
 ('2',"0,1-1,1;1,1-1,0.5;1,0.5-0,0;0,0-1,0");
 ('3',"0,1-1,1;1,1-1,0;1,0-0,0;0.3,0.5-1,0.5");
 ('4',"0,1-0,0.5;0,0.5-1,0.5;1,1-1,0");
 ('5',"1,1-0,1;0,1-0,0.5;0,0.5-1,0.5;1,0.5-1,0;1,0-0,0");
 ('6',"1,1-0,0.5;0,0.5-0,0;0,0-1,0;1,0-1,0.5;1,0.5-0,0.5");
 ('7',"0,1-1,1;1,1-0.4,0");
 ('8',"0,0-0,1;0,1-1,1;1,1-1,0;1,0-0,0;0,0.5-1,0.5");
 ('9',"0,0-1,0.5;1,0.5-1,1;1,1-0,1;0,1-0,0.5;0,0.5-1,0.5");
 ('.',"0.45,0.02-0.55,0.02"); ('-',"0,0.5-1,0.5");
 ('/',"0,0-1,1"); ('+',"0,0.5-1,0.5;0.5,0-0.5,1");
 (':',"0.45,0.75-0.55,0.75;0.45,0.25-0.55,0.25");
 (' ',"") ]
let parse_pair s =
  match String.split_on_char ',' s with
  | [a;b] -> (float_of_string a, float_of_string b)
  | _ -> failwith ("gen: bad glyph pair " ^ s)
(* [u]/[v]: right/up vectors for one glyph cell (width/height). *)
let text name origin u v h str =
  String.iteri (fun i ch ->
    let spec = match List.assoc_opt ch glyphs with
      | Some s -> s
      | None -> failwith (Printf.sprintf "gen: no glyph %c" ch) in
    if spec <> "" then
      List.iter (fun seg ->
        match String.split_on_char '-' seg with
        | [a;b] ->
            let (ax,ay) = parse_pair a and (bx,by) = parse_pair b in
            let off = float i *. 1.3 in
            bar name
              (add origin (add (scale (off+.ax) u) (scale ay v)))
              (add origin (add (scale (off+.bx) u) (scale by v))) h
        | _ -> failwith ("gen: bad glyph seg " ^ seg))
        (String.split_on_char ';' spec)) str
let text_width n = float n *. 1.3 -. 0.3

let ground_plate () =
  named "ground"; box "ground" (0.,0.,-0.06) (13.,9.,0.12)
let ground_sized sx sy =
  named "ground"; box "ground" (0.,0.,-0.06) (sx,sy,0.12)

(* ---- shader-visualisation helpers (baked fragment output) ---- *)
let lerp a b t = a +. (b -. a) *. t
let mix3 (r1,g1,b1) (r2,g2,b2) t =
  (lerp r1 r2 t, lerp g1 g2 t, lerp b1 b2 t)
let boxc preset (r,g,b) c s = col preset r g b; box "tile" c s
let spherec preset (r,g,b) c rad =
  col preset r g b; sphere "sphere" c rad

(* Thin tile grid on one face of an axis-aligned cube: the baked
   fragment-shader output over that face's UVs. [f u v] returns
   Some (preset,rgb) or None (discarded / masked-out texel).
   face: `Front = -y, `Back = +y, `Right = +x, `Left = -x,
   `Top = +z. u,v in 0..1 across the face. *)
let face_tiles (cx,cy,cz) size n face f =
  let t = size /. float n in
  for i = 0 to n - 1 do
    for j = 0 to n - 1 do
      let u = (float i +. 0.5) /. float n in
      let v = (float j +. 0.5) /. float n in
      match f u v with
      | None -> ()
      | Some (preset, rgb) ->
          let a = -.size/.2. +. (float i +. 0.5) *. t in
          let b = -.size/.2. +. (float j +. 0.5) *. t in
          let h = size/.2. +. 0.012 in
          let (c, s) = match face with
            | `Front -> ((cx+.a, cy-.h, cz+.b), (t*.0.96, 0.024, t*.0.96))
            | `Back -> ((cx-.a, cy+.h, cz+.b), (t*.0.96, 0.024, t*.0.96))
            | `Right -> ((cx+.h, cy+.a, cz+.b), (0.024, t*.0.96, t*.0.96))
            | `Left -> ((cx-.h, cy-.a, cz+.b), (0.024, t*.0.96, t*.0.96))
            | `Top -> ((cx+.a, cy+.b, cz+.h), (t*.0.96, t*.0.96, 0.024))
          in boxc preset rgb c s
    done
  done

(* Tile grid on a front-facing panel in the XZ plane at depth y:
   a baked texture / prepass-output / readback visualisation. *)
let panel_tiles (cx,cy,cz) w h nx ny f =
  for i = 0 to nx - 1 do
    for j = 0 to ny - 1 do
      let u = (float i +. 0.5) /. float nx in
      let v = (float j +. 0.5) /. float ny in
      match f u v with
      | None -> ()
      | Some (preset, rgb) ->
          boxc preset rgb
            (cx -. w/.2. +. u *. w, cy, cz -. h/.2. +. v *. h)
            (w /. float nx *. 0.96, 0.04, h /. float ny *. 0.96)
    done
  done

(* Closed cylinder, axis = Z (Bevy Cylinder is Y-up; bob Z-up). *)
let cylinder label centre r h =
  register label (fun path ->
    Hb_geometry.cylinder_scene path centre r h 28)

(* Tile grid wrapped on a cylinder side (u = angle, v = height). *)
let cylinder_tiles (cx,cy,cz) r h nx ny f =
  for i = 0 to nx - 1 do
    for j = 0 to ny - 1 do
      let u = (float i +. 0.5) /. float nx in
      let v = (float j +. 0.5) /. float ny in
      match f u v with
      | None -> ()
      | Some (preset, rgb) ->
          let th = 2.*.pi *. u in
          let rr = r +. 0.012 in
          boxc preset rgb
            (cx +. rr*.cos th, cy +. rr*.sin th,
             cz -. h/.2. +. v *. h)
            (2.*.pi*.r /. float nx *. 0.9,
             2.*.pi*.r /. float nx *. 0.9, h /. float ny *. 0.96)
    done
  done

(* Checker / pattern tiles on the camera-facing hemisphere of a
   sphere: small cubes at surface points, [f u v] over lon/lat. *)
let sphere_tiles (cx,cy,cz) r nx ny f =
  for i = 0 to nx - 1 do
    for j = 0 to ny - 1 do
      let u = (float i +. 0.5) /. float nx in
      let v = (float j +. 0.5) /. float ny in
      match f u v with
      | None -> ()
      | Some (preset, rgb) ->
          let lon = (u -. 0.5) *. pi *. 1.15 in
          let lat = (v -. 0.5) *. pi *. 0.92 in
          let d = (sin lon *. cos lat, -.cos lon *. cos lat,
                   sin lat) in
          let s = 2.*.r /. float nx *. 0.92 in
          boxc preset rgb (add (cx,cy,cz) (scale (r+.0.01) d))
            (s, s, s)
    done
  done

(* Deterministic LCG in 0..1 (upstream ChaCha8 exact sequence is
   not reproduced; registered in the header where used). *)
let lcg_state = ref 12345
let lcg_seed s = lcg_state := s
let lcg () =
  lcg_state := (!lcg_state * 1103515245 + 12345) land 0x3fffffff;
  float !lcg_state /. float 0x3fffffff

(* Set by the per-example prologue below the common block. *)
let ex_name = ref "" and ex_id = ref 0 and ex_camera = ref ""
let ex_lights : string list ref = ref []
let ex_extra : string list ref = ref []
let ex_header = ref ""
let write_all label =
  let ps = List.rev !parts in
  List.iter (fun (name, _preset, _rgb, spec) ->
    spec (name ^ ".glb")) ps;
  let oc = open_out (!ex_name ^ ".humanoc") in
  Printf.fprintf oc "%s" !ex_header;
  Printf.fprintf oc
    "schema=humanoc-project/1\ncharacter_id=%d\ntopology=bevy-%s/1\nparams_hash=%s\nrig=none\nground=false\ncamera=%s\n"
    !ex_id !ex_name !ex_name !ex_camera;
  List.iter (fun l -> Printf.fprintf oc "%s\n" l) !ex_lights;
  List.iter (fun l -> Printf.fprintf oc "%s\n" l) !ex_extra;
  List.iteri (fun i (name, preset, (r,g,b), _p) ->
    Printf.fprintf oc "part=%s:%s.glb:%s:%.4g,%.4g,%.4g\n"
      name name preset r g b;
    let x = i - 5 in
    let tag = ((x mod 4) + 4) mod 4 in
    Printf.fprintf oc "texture=%s;file=array_layer%d.png;tscale=1;uv=true\n"
      name tag) ps;
  close_out oc;
  Printf.printf "%s: %d glb parts written\n" label (List.length ps)


let () =
  ex_name := "shader_array_texture"; ex_id := 702;
  ex_camera := "5,-5,5:1.5,0,0:45";
  ex_lights := [ "light=sun:-0.8,0.27,-0.53:1,1,1:3.5" ];
  ex_extra := [ "background=0.169,0.173,0.184:1.35" ];
  ex_header := "# Bevy examples/shader/array_texture.rs (MIT/Apache upstream), humanoc form:\n# 11 cubes x=-4.5..5.5, directional light, camera (5,5,5)->(1.5,0,0);\n# texture_2d_array of 4 layers selected per cube by MeshTag (x mod 4),\n# tags cycling every 1.5 s. Line5 residual redo 2026-12-31:\n# true array_texture.png (pinned fetch size+md5, never\n# committed) split by gen.ml into its 4 true layers\n# (grass/earth/snow/sand) and bound per cube by tag at t=0;\n# camera/sun back to upstream (5,5,5)->(1.5,0,0), light\n# from (3,2,1). BLOCKED: bob has NO texture_2d_array/\n# MeshTag/sampler/shader surface; layer selection is baked\n# per cube, tag cycling is a static snapshot.\n# Similarity redo line5 (2026-12-30): 854x480 landscape, Bevy\n# ClearColor bg, calibrated light, invented title/ground/diagram\n# removed; GPU shader still blocked, baked snapshot only.\n# GLB parts from gen.ml (bob Z-up); part list written by gen.ml.\n# Run (480p, 5 s video):\n#   ocaml tools/humanoc.ml render --project examples/shader_array_texture/shader_array_texture.humanoc \\\n#     --out build/examples/shader_array_texture --fast --size 854x480 \\\n#     --frames 150 --fps 30 --render shader_array_texture.gif\n";;

(* Line5 residual redo 2026-12-31: true upstream
   array_texture.png (250x1000 RGB, pinned fetch size+md5,
   never committed) split into its 4 true 250x250 layers
   (grass/earth/snow/sand, ImageArrayLayout RowCount 4);
   derived layer PNGs are gitignored, regenerated here.
   .wesl shader / texture_2d_array / MeshTag still blocked:
   layer selection is baked per cube at t=0. *)
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;
let split_layers () =
  Bevy_asset.fetch "assets/textures"
    [("array_texture.png", 470956,
      "b7174c1b3782c0a780916e10dabde490")];
  let s = Png_palette.read_file "array_texture.png" in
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
         if Char.code data.[8] <> 8 || Char.code data.[9] <> 2
            || Char.code data.[12] <> 0 then
           failwith "array_texture.png: want RGB8 non-interlaced"
     | "IDAT" -> Buffer.add_string idat data
     | _ -> ());
    pos := !pos + 12 + len
  done;
  if !w <> 250 || !h <> 1000 then
    failwith "array_texture.png: want 250x1000 (4 layers)";
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let stride = !w * 3 in
  let img = Bytes.make (!h * stride) '\000' in
  let prev = ref (Bytes.make stride '\000') in
  for y = 0 to !h - 1 do
    let off = y * (stride + 1) in
    let filter = Char.code raw.[off] in
    let row = Bytes.of_string (String.sub raw (off + 1) stride) in
    for x = 0 to stride - 1 do
      let a = if x < 3 then 0 else Char.code (Bytes.get row (x - 3)) in
      let b = Char.code (Bytes.get !prev x) in
      let c = if x < 3 then 0
        else Char.code (Bytes.get !prev (x - 3)) in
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
        | _ -> failwith "array_texture.png: bad filter" in
      Bytes.set row x (Char.chr (r land 0xFF))
    done;
    prev := row;
    Bytes.blit row 0 img (y * stride) stride
  done;
  for layer = 0 to 3 do
    let out = Bytes.sub img (layer * 250 * stride) (250 * stride) in
    Png_palette.write_png_rgb8
      (Printf.sprintf "array_layer%d.png" layer) 250 250
      (Bytes.to_string out)
  done;
  print_endline "shader_array_texture: 4 true layers split"

let () =
  split_layers ();
  for x = -5 to 5 do
    let cx = float x +. 0.5 in
    col "matte" 1. 1. 1.; box "cube" (cx,0.,0.) (1.,1.,1.)
  done;
  write_all "shader_array_texture"
