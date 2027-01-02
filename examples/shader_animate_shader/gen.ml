(* Bevy examples/shader/animate_shader.rs -> GLB parts
   (MIT/Apache upstream). Semantics: one Cuboid at bevy
   (0,0.5,0), camera (-2,2.5,5)->origin, custom fragment
   shader reading globals.time: oklab mix of red/blue by
   sin(2t), green/white by cos(2t), blended by UV distance
   to face centre. The shader maths is evaluated here in
   OCaml at snapshot t=0.8 and baked into face tiles on the
   three camera-visible faces (bob plastic tiles, sun-lit approximation of unlit output).
   BLOCKED: bob/project form has NO custom-shader surface --
   no WESL, no MaterialPlugin/AsBindGroup, no globals.time
   uniform; nothing here executes on a GPU and the colour
   animation is a static snapshot (project form has no
   animation key), never claimed as a running shader.
   Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y).
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry); each primitive is its own part (bob verify
   rejects intersecting multi-component parts). gen.ml also
   writes the .humanoc. Generated .glb are gitignored. *)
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
  ex_name := "shader_animate_shader"; ex_id := 701;
  ex_camera := "-2,-5,2.5:0,0,0.25:45";
  ex_lights := [ "light=sun:-0.35,0.55,-0.75:1,1,1:5"; "light=area:-4,-6,3:0,0,0.5:1,1,1:250:6,4" ];
  ex_extra := [ "background=0.169,0.173,0.184:1.7" ];
  ex_header := "# Bevy examples/shader/animate_shader.rs (MIT/Apache upstream), humanoc form:\n# Cuboid at bevy (0,0.5,0), camera (-2,2.5,5)->origin; fragment shader mixes\n# oklab red/blue by sin(2t) and green/white by cos(2t) over UV distance to\n# centre. Shader maths evaluated in gen.ml at t=0.8, baked into plastic face\n# tiles (unlit equivalent) on front/left/top faces.\n# Added sun lights plastic tiles approximating unlit shader output.\n# BLOCKED: bob has NO custom-shader surface (no WESL/MaterialPlugin/\n# AsBindGroup/globals.time uniform); no GPU shader runs and the time\n# animation is a static snapshot, not faked motion.\n# Similarity redo line5 (2026-12-30): 854x480 landscape, Bevy\n# ClearColor bg, calibrated light, invented title/ground/diagram\n# removed; GPU shader still blocked, baked snapshot only.\n# GLB parts from gen.ml (bob Z-up); part list written by gen.ml.\n# Run (480p, 5 s video):\n#   ocaml tools/humanoc.ml render --project examples/shader_animate_shader/shader_animate_shader.humanoc \\\n#     --out build/examples/shader_animate_shader --fast --size 854x480 \\\n#     --frames 150 --fps 30 --render shader_animate_shader.gif\n"

(* oklab -> linear sRGB, same constants as animate_shader.wesl,
   then gamma-approximated for bob colour input. *)
let oklab (l,a,b) =
  let l_ = l +. 0.3963377774*.a +. 0.2158037573*.b in
  let m_ = l -. 0.1055613458*.a -. 0.0638541728*.b in
  let s_ = l -. 0.0894841775*.a -. 1.2914855480*.b in
  let (l,m,s) = (l_*.l_*.l_, m_*.m_*.m_, s_*.s_*.s_) in
  let gam x = clamp01 (max 0. x) ** (1./.2.2) in
  (gam (4.0767416621*.l -. 3.3077115913*.m +. 0.2309699292*.s),
   gam (-.1.2684380046*.l +. 2.6097574011*.m -. 0.3413193965*.s),
   gam (-.0.0041960863*.l -. 0.7034186147*.m +. 1.7076147010*.s))

let () =
  col "matte" 0.2 0.2 0.22; box "cube" (0.,0.,0.5) (1.,1.,1.);
  let t = 0.8 in
  let t1 = sin (t *. 2.) *. 0.5 +. 0.5 in
  let t2 = cos (t *. 2.) in
  let red = (0.627955,0.224863,0.125846)
  and green = (0.86644,-.0.233887,0.179498)
  and blue = (0.701674,0.274566,-.0.169156)
  and white = (1.,0.,0.) in
  let shade u v =
    let d = sqrt ((u-.0.5)**2. +. (v-.0.5)**2.) *. 1.4 in
    Some ("plastic", oklab (mix3 (mix3 red blue t1)
                               (mix3 green white t2) (clamp01 d))) in
  face_tiles (0.,0.,0.5) 1. 8 `Front shade;
  face_tiles (0.,0.,0.5) 1. 8 `Left shade;
  face_tiles (0.,0.,0.5) 1. 8 `Top shade;
  write_all "shader_animate_shader"
