(* Bevy examples/shader/fallback_image.rs -> GLB parts
   (MIT/Apache upstream). Semantics: a test that all six
   texture dimensions are supported by FallbackImage --
   1d, 2d, 2d_array, cube, cube_array, 3d, each bound as
   None with its sampler (bindings 0..11); the fragment
   shader is empty, the cube shades nothing and upstream
   shows only the clear colour. Camera (5,5,5)->(1.5,0,0).
   Visualised here as a diagram: one glyph per dimension
   (bar / panel / stacked panels / wire cube / twin cubes /
   voxel block) with labels, since the upstream frame is
   intentionally blank.
   BLOCKED: bob/project form has NO FallbackImage, texture
   dimension binding or custom shader surface; the
   no-panic binding test does not execute here and the
   diagram is not upstream shading (upstream = clear
   colour only, registered).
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
  List.iter (fun (name, preset, (r,g,b), _p) ->
    Printf.fprintf oc "part=%s:%s.glb:%s:%.4g,%.4g,%.4g\n"
      name name preset r g b) ps;
  close_out oc;
  Printf.printf "%s: %d glb parts written\n" label (List.length ps)


let () =
  ex_name := "shader_fallback_image"; ex_id := 706;
  ex_camera := "0,-11,4.2:0,0,1.4:45";
  ex_lights := [ "light=sun:-0.35,0.55,-0.75:1,1,1:2.6" ];
  ex_extra := [ "background=0.10,0.11,0.14:0.5" ];
  ex_header := "# Bevy examples/shader/fallback_image.rs (MIT/Apache upstream):\n# FallbackImage test binding None textures of all 6 dimensions\n# (1d/2d/2d_array/cube/cube_array/3d, bindings 0..11); empty fragment\n# shader, upstream frame is clear colour only. Diagram here: one glyph\n# per dimension with labels.\n# BLOCKED: bob has NO FallbackImage/texture-binding/shader surface;\n# the no-panic test does not execute; diagram is not upstream shading.\n# GLB parts from gen.ml (bob Z-up); part list written by gen.ml.\n# Run (480p, 5 s video):\n#   ocaml tools/humanoc.ml render --project examples/shader_fallback_image/shader_fallback_image.humanoc \\\n#     --out build/examples/shader_fallback_image --fast --size 854x480 \\\n#     --frames 150 --fps 30 --render shader_fallback_image.gif\n"

let label x z s =
  named "white";
  text "white" (x,0.,z) (0.26,0.,0.) (0.,0.,0.4) 0.028 s

let () =
  ground_sized 15. 7.;
  (* 1d: gradient bar *)
  panel_tiles (-5.4,0.,1.6) 1.8 0.35 12 1 (fun u _ ->
    Some ("plastic", mix3 (0.15,0.3,0.95) (0.2,0.95,0.9) u));
  label (-5.9) 0.75 "1D";
  (* 2d: checker panel *)
  panel_tiles (-3.2,0.,1.6) 1.5 1.5 6 6 (fun u v ->
    let i = int_of_float (u*.6.) and j = int_of_float (v*.6.) in
    Some ("plastic", if (i+j) mod 2 = 0 then (0.2,0.85,0.35)
                  else (0.08,0.3,0.14)));
  label (-3.7) 0.55 "2D";
  (* 2d_array: stacked panels *)
  for k = 0 to 2 do
    let c = List.nth [(0.9,0.3,0.2);(0.95,0.75,0.2);(0.3,0.6,0.95)] k in
    boxc "plastic" c (-1.0 +. float k *. 0.22, float k *. 0.3,
                       1.45 +. float k *. 0.22) (1.4,0.08,1.4)
  done;
  label (-1.9) 0.55 "2D ARRAY";
  (* cube: wire cube *)
  named "cyan"; cuboid_wire "cyan" (1.6,0.,1.6) (1.5,1.5,1.5) 0.045;
  label (1.15) 0.55 "CUBE";
  (* cube_array: twin wire cubes *)
  named "magenta";
  cuboid_wire "magenta" (3.6,-0.35,1.45) (1.15,1.15,1.15) 0.04;
  cuboid_wire "magenta" (4.25,0.4,1.85) (1.15,1.15,1.15) 0.04;
  label (3.15) 0.55 "CUBE ARRAY";
  (* 3d: voxel block *)
  for i = 0 to 2 do for j = 0 to 2 do for k = 0 to 2 do
    boxc "plastic"
      (0.35 +. 0.2 *. float i, 0.45, 0.75 +. 0.2 *. float k)
      (5.9 +. (float i -. 1.) *. 0.42, (float j -. 1.) *. 0.42,
       1.6 +. (float k -. 1.) *. 0.42) (0.36,0.36,0.36)
  done done done;
  label (5.55) 0.55 "3D";
  named "white";
  text "white" (-3.2,0.,3.3) (0.42,0.,0.) (0.,0.,0.6) 0.04
    "FALLBACK";
  write_all "shader_fallback_image"
