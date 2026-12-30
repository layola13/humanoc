(* Bevy examples/shader/shader_prepass.rs -> GLB parts
   (MIT/Apache upstream). Semantics: camera (-2,3,5) with
   DepthPrepass + NormalPrepass + MotionVectorPrepass,
   Msaa::Off; green plane 5x5; three cubes at x=-1/0/1,
   y=0.5 with icon.png: opaque custom material (rotating
   about Z), StandardMaterial AlphaMode::Mask(1.0), and
   AlphaMode::Blend (excluded from prepass); point light
   (4,8,4) with shadows; a 20x20 quad in front of the
   camera shows the prepass output, Space cycles
   transparent/depth/normals/motion-vectors; UI text.
   Baked here: the three cubes (icon tiles / mask holes /
   glass blend) plus three inset panels visualising the
   depth, normal and motion-vector outputs.
   BLOCKED: bob/project form has NO prepass view textures
   (depth/normal/motion), MSAA control, alpha-mask cutoff
   or custom shader surface; icon.png not copied, Space
   cycling and UI text excluded, rotation static snapshot.
   Panels are equivalent visualisation, not prepass data.
   Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y).
   Parts are GLB via tools/glb.ml, one part per primitive;
   gen.ml also writes the .humanoc. .glb are gitignored. *)
#use "../../tools/glb.ml";;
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
type prim = { mutable pv : vec3 list; mutable ptris : (int*int*int) list }
type part = { mutable verts : (vec3*vec3) list; (* reversed *)
              mutable tris : (int*int*int) list; mutable nverts : int }
(* Current bob material for the next primitive(s): preset + RGB.
   Shader output is baked into these per-part colours (bob has
   no custom-shader surface; see the .humanoc header). *)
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
let parts : (string * string * (float*float*float) * part) list ref =
  ref []
let part_counter = ref 0
let new_part label =
  incr part_counter;
  let p = { verts=[]; tris=[]; nverts=0 } in
  parts := (Printf.sprintf "%s_%d" label !part_counter,
            !cur_preset, !cur_rgb, p) :: !parts;
  p
let new_prim () = { pv=[]; ptris=[] }
let pv p v = p.pv <- v :: p.pv; List.length p.pv - 1
let ptri p a b c = p.ptris <- (a,b,c) :: p.ptris
let pquad p a b c d = ptri p a b c; ptri p a c d
let commit name p =
  let vs = Array.of_list (List.rev p.pv) in
  let vol = List.fold_left (fun acc (a,b,c) ->
    acc +. dot vs.(a) (cross vs.(b) vs.(c)) /. 6.) 0. p.ptris in
  let tris = if vol < 0.
    then List.map (fun (a,b,c) -> (a,c,b)) p.ptris else p.ptris in
  let part = new_part name in
  List.iter (fun (a,b,c) ->
    let cr = cross (sub vs.(b) vs.(a)) (sub vs.(c) vs.(a)) in
    if norm cr > 1e-12 then begin
    let n = normalize cr in
    let base = part.nverts in
    part.nverts <- base + 3;
    part.verts <- (vs.(c),n) :: (vs.(b),n) :: (vs.(a),n) :: part.verts;
    part.tris <- (base, base+1, base+2) :: part.tris end) tris

let box name (cx,cy,cz) (sx,sy,sz) =
  let p = new_prim () in
  let x0=cx-.sx/.2. and x1=cx+.sx/.2. and y0=cy-.sy/.2.
  and y1=cy+.sy/.2. and z0=cz-.sz/.2. and z1=cz+.sz/.2. in
  let v000=pv p (x0,y0,z0) and v100=pv p (x1,y0,z0)
  and v110=pv p (x1,y1,z0) and v010=pv p (x0,y1,z0)
  and v001=pv p (x0,y0,z1) and v101=pv p (x1,y0,z1)
  and v111=pv p (x1,y1,z1) and v011=pv p (x0,y1,z1) in
  pquad p v000 v010 v110 v100; pquad p v001 v101 v111 v011;
  pquad p v000 v100 v101 v001; pquad p v010 v011 v111 v110;
  pquad p v000 v001 v011 v010; pquad p v100 v110 v111 v101;
  commit name p

(* Square-section bar centred on segment a->b, half-thickness h:
   the gizmo/line primitive (bob has no 1px line surface). *)
let bar name a b h =
  if norm (sub b a) < 1e-9 then () else
  let u = normalize (sub b a) in
  let seed = if abs_float (dot u (0.,0.,1.)) < 0.9
             then (0.,0.,1.) else (0.,1.,0.) in
  let v = normalize (cross u seed) in
  let w = cross u v in
  let corner p sv sw = add p (add (scale (sv*.h) v) (scale (sw*.h) w)) in
  let p = new_prim () in
  let a0=pv p (corner a (-1.) (-1.)) and a1=pv p (corner a 1. (-1.))
  and a2=pv p (corner a 1. 1.) and a3=pv p (corner a (-1.) 1.)
  and b0=pv p (corner b (-1.) (-1.)) and b1=pv p (corner b 1. (-1.))
  and b2=pv p (corner b 1. 1.) and b3=pv p (corner b (-1.) 1.) in
  pquad p a0 a3 a2 a1; pquad p b0 b1 b2 b3;
  pquad p a0 a1 b1 b0; pquad p a3 b3 b2 a2;
  pquad p a0 b0 b3 a3; pquad p a1 a2 b2 b1;
  commit name p

(* Square-section tube along a polyline: ONE closed component
   (separate intersecting bars in one part fail bob verify).
   Parallel-transport frames; caps on open ends. *)
let tube name pts h closed =
  let a = Array.of_list pts in
  let n = Array.length a in
  if n < 2 then failwith "gen: tube needs >= 2 points";
  let tangent i =
    if closed then normalize (sub a.((i+1) mod n) a.((i+n-1) mod n))
    else if i = 0 then normalize (sub a.(1) a.(0))
    else if i = n-1 then normalize (sub a.(n-1) a.(n-2))
    else normalize (sub a.(i+1) a.(i-1)) in
  let t0 = tangent 0 in
  let seed = if abs_float (dot t0 (0.,0.,1.)) < 0.9
             then (0.,0.,1.) else (0.,1.,0.) in
  let p = new_prim () in
  let rings = Array.make n [||] in
  let nrm = ref (normalize (cross t0 seed)) in
  for i = 0 to n-1 do
    let t = tangent i in
    let m = sub !nrm (scale (dot !nrm t) t) in
    if norm m > 1e-9 then nrm := normalize m;
    let b = cross t !nrm in
    rings.(i) <- Array.init 4 (fun k ->
      let (sn, sb) = [|(1.,1.);(1.,-1.);(-1.,-1.);(-1.,1.)|].(k) in
      pv p (add a.(i) (add (scale (sn*.h) !nrm) (scale (sb*.h) b))))
  done;
  let link i j =
    for k = 0 to 3 do
      let k1 = (k+1) mod 4 in
      pquad p rings.(i).(k) rings.(j).(k) rings.(j).(k1) rings.(i).(k1)
    done in
  for i = 0 to n-2 do link i (i+1) done;
  if closed then link (n-1) 0
  else begin
    pquad p rings.(0).(0) rings.(0).(1) rings.(0).(2) rings.(0).(3);
    pquad p rings.(n-1).(0) rings.(n-1).(3) rings.(n-1).(2)
      rings.(n-1).(1)
  end;
  commit name p
let polyline name pts h = tube name pts h false

let sphere name c r =
  let p = new_prim () in
  let rings = 9 and segs = 14 in
  let idx = Array.make_matrix (rings+1) segs 0 in
  for i = 0 to rings do
    let phi = pi *. float i /. float rings in
    for j = 0 to segs-1 do
      let th = 2.*.pi *. float j /. float segs in
      idx.(i).(j) <- pv p (add c (r*.sin phi*.cos th,
                                   r*.sin phi*.sin th, r*.cos phi))
    done
  done;
  for i = 0 to rings-1 do
    for j = 0 to segs-1 do
      let j1 = (j+1) mod segs in
      pquad p idx.(i).(j) idx.(i+1).(j) idx.(i+1).(j1) idx.(i).(j1)
    done
  done;
  commit name p

(* Closed cone: circular base at [base] facing away from [tip]. *)
let cone name base tip r =
  let axis = normalize (sub tip base) in
  let seed = if abs_float (dot axis (0.,0.,1.)) < 0.9
             then (0.,0.,1.) else (0.,1.,0.) in
  let u = normalize (cross axis seed) in
  let v = cross axis u in
  let p = new_prim () in
  let segs = 14 in
  let ring = Array.init segs (fun j ->
    let th = 2.*.pi *. float j /. float segs in
    pv p (add base (add (scale (r*.cos th) u) (scale (r*.sin th) v)))) in
  let tip_i = pv p tip and cen_i = pv p base in
  for j = 0 to segs-1 do
    let j1 = (j+1) mod segs in
    ptri p ring.(j) ring.(j1) tip_i;
    ptri p cen_i ring.(j1) ring.(j)
  done;
  commit name p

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
let cylinder label (cx,cy,cz) r h =
  let p = new_prim () in
  let segs = 28 in
  let ring z = Array.init segs (fun j ->
    let th = 2.*.pi *. float j /. float segs in
    pv p (cx +. r*.cos th, cy +. r*.sin th, z)) in
  let bot = ring (cz -. h/.2.) and top = ring (cz +. h/.2.) in
  let cb = pv p (cx,cy,cz-.h/.2.) and ct = pv p (cx,cy,cz+.h/.2.) in
  for j = 0 to segs - 1 do
    let j1 = (j+1) mod segs in
    pquad p bot.(j) bot.(j1) top.(j1) top.(j);
    ptri p cb bot.(j1) bot.(j);
    ptri p ct top.(j) top.(j1)
  done;
  commit label p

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
  List.iter (fun (name, _preset, _rgb, p) ->
    Glb.write (name ^ ".glb") (List.rev p.verts) (List.rev p.tris)) ps;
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
  ex_name := "shader_shader_prepass"; ex_id := 713;
  ex_camera := "-2.5,-7.5,3.6:0,0,0.9:45";
  ex_lights := [ "light=point:4,-4,8:1,1,1:2500:0" ];
  ex_extra := [ "background=0.12,0.12,0.16:0.5" ];
  ex_header := "# Bevy examples/shader/shader_prepass.rs (MIT/Apache upstream):\n# Depth+Normal+MotionVector prepass, Msaa::Off, green plane, cubes\n# x=-1 opaque(rotating)/0 alpha-mask/1 alpha-blend with icon.png,\n# shadow point light, fullscreen quad shows prepass output cycled by\n# Space. Baked: 3 cubes + depth/normal/motion inset panels.\n# BLOCKED: bob has NO prepass textures/MSAA/alpha-mask/shader surface;\n# icon not copied, Space/UI excluded, panels are visualisation only.\n# GLB parts from gen.ml (bob Z-up); part list written by gen.ml.\n# Run (480p, 5 s video):\n#   ocaml tools/humanoc.ml render --project examples/shader_shader_prepass/shader_shader_prepass.humanoc \\\n#     --out build/examples/shader_shader_prepass --fast --size 854x480 \\\n#     --frames 150 --fps 30 --render shader_shader_prepass.gif\n"

let icon_face u v =
  let bird = ((u-.0.5)/.0.32)**2. +. ((v-.0.52)/.0.34)**2. < 1. in
  Some ("plastic", if bird then (0.95,0.6,0.2) else (0.2,0.35,0.8))

let () =
  col "matte" 0.3 0.5 0.3; box "plane" (0.,0.,-0.03) (5.,5.,0.06);
  (* opaque cube *)
  col "plastic" 0.2 0.35 0.8; box "cube" (-1.,0.,0.5) (1.,1.,1.);
  face_tiles (-1.,0.,0.5) 1. 8 `Front icon_face;
  face_tiles (-1.,0.,0.5) 1. 8 `Top icon_face;
  (* alpha-mask cube: checker holes discarded *)
  col "plastic" 0.25 0.25 0.3; box "cube" (0.,0.,0.5) (1.,1.,1.);
  face_tiles (0.,0.,0.5) 1. 8 `Front (fun u v ->
    let i = int_of_float (u*.8.) and j = int_of_float (v*.8.) in
    if (i+j) mod 2 = 0 then icon_face u v else None);
  face_tiles (0.,0.,0.5) 1. 8 `Top (fun u v ->
    let i = int_of_float (u*.8.) and j = int_of_float (v*.8.) in
    if (i+j) mod 2 = 0 then icon_face u v else None);
  (* alpha-blend cube: glass approximation *)
  col "glass" 0.55 0.7 0.95; box "cube" (1.,0.,0.5) (1.,1.,1.);
  face_tiles (1.,0.,0.5) 1. 8 `Front (fun u v ->
    match icon_face u v with
    | Some (_, rgb) -> Some ("glass", rgb) | None -> None);
  (* prepass output panels: depth / normals / motion *)
  panel_tiles (-2.1,1.3,2.6) 1.9 1.4 8 6 (fun u v ->
    let d = 0.15 +. 0.8 *. (1. -. sqrt ((u-.0.5)**2. +. (v-.0.5)**2.)) in
    Some ("plastic", (d,d,d)));
  panel_tiles (0.,1.3,2.6) 1.9 1.4 8 6 (fun u v ->
    Some ("plastic", (u, v, 0.85)));
  panel_tiles (2.1,1.3,2.6) 1.9 1.4 8 6 (fun u v ->
    Some ("plastic", (0.5 +. 0.5 *. sin (u *. 9.), 0.5 +. 0.5 *. cos (v *. 9.), 0.1)));
  named "white";
  text "white" (-2.85,1.2,3.65) (0.3,0.,0.) (0.,0.,0.42) 0.028
    "DEPTH";
  text "white" (-0.85,1.2,3.65) (0.3,0.,0.) (0.,0.,0.42) 0.028
    "NORMAL";
  text "white" (1.35,1.2,3.65) (0.3,0.,0.) (0.,0.,0.42) 0.028
    "MOTION";
  write_all "shader_shader_prepass"
