(* Bevy examples/gizmos/light_gizmos.rs -> GLB parts (MIT/Apache upstream).
   light gizmos
   Semantics: Point-light gizmo (sphere+rays), spot-light cone wireframe, directional-light parallel arrows, rect-light rect wireframe; matching real bob lights (point/area/sun in .humanoc) light the ground.
   BLOCKED/approx: no Gizmos surface/1px lines in bob/project form (neon bar geometry); spot cone is wireframe only -- bob spot form not claimed, spot illumination approximated by area light; gizmo config toggles/UI upstream not copied.
   Parts are GLB (AGENTS.md default, not OBJ) via hb_geometry;
   each primitive is its own part (intersecting components in
   one part fail bob verify: negative genus). gen.ml also
   writes the .humanoc part list deterministically.
   Run with cwd = this directory (tools/humanoc.ml does that
   on every build/render); generated .glb parts are gitignored.
   Scene coords are bob Z-up; static example -- 5 s video holds
   the frame (project form has no camera-move/animation key,
   so no motion is faked). *)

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

(* Each primitive is its OWN part (colour name + counter):
   bob verify rejects intersecting components in one part.
   Mesh generation is hb_geometry's (cuboid / square bar /
   square tube / sphere-uv / cone under hb_cli geometry);
   this file only states stroke endpoints/centres. A part
   is a build closure run by write_all with its GLB path. *)
let parts : (string * string * (string -> unit)) list ref = ref []
let part_counter = ref 0
let new_part colour build =
  incr part_counter;
  parts := (Printf.sprintf "%s_%d" colour !part_counter, colour, build)
           :: !parts

let box name centre size =
  new_part name (fun out -> Hb_geometry.box_scene out centre size 0.)

(* Square-section bar a->b, half-thickness h. *)
let bar name a b h =
  if norm (sub b a) < 1e-9 then ()
  else new_part name (fun out -> Hb_geometry.bar_scene out a b h)

(* Square-section tube along a polyline: ONE closed
   component (hb_geometry tube, parallel-transport frames). *)
let tube name pts h closed =
  new_part name (fun out -> Hb_geometry.tube_scene out pts h closed)
let polyline name pts h = tube name pts h false

let sphere name c r =
  new_part name (fun out -> Hb_geometry.sphere_scene out c r 14 9)

(* Closed cone: circular base at [base], apex at [tip]. *)
let cone name base tip r =
  new_part name (fun out -> Hb_geometry.cone_scene out base tip r 14)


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

let ground_plate () = box "ground" (0.,0.,-0.06) (13.,9.,0.12)

let palette = [
  ("ground","neon","0.10,0.11,0.13");
  ("red","neon","1,0.15,0.15"); ("green","neon","0.15,1,0.25");
  ("blue","neon","0.25,0.45,1"); ("yellow","neon","1,0.85,0.15");
  ("cyan","neon","0.15,0.9,1"); ("magenta","neon","1,0.3,0.9");
  ("orange","neon","1,0.55,0.15"); ("white","neon","0.95,0.95,0.95");
  ("gray","neon","0.55,0.58,0.62"); ("dark","neon","0.16,0.17,0.2");
  ("panel","neon","0.13,0.16,0.22"); ("skin","neon","0.55,0.4,0.3") ]
(* Set by the per-example prologue below the common block. *)
let ex_name = ref "" and ex_id = ref 0 and ex_camera = ref ""
let ex_lights : string list ref = ref []
let ex_header = ref ""
let write_all label =
  let ps = List.rev !parts in
  List.iter (fun (name, _colour, build) -> build (name ^ ".glb")) ps;
  let oc = open_out (!ex_name ^ ".humanoc") in
  Printf.fprintf oc "%s" !ex_header;
  Printf.fprintf oc
    "schema=humanoc-project/1\ncharacter_id=%d\ntopology=bevy-%s/1\nparams_hash=%s\nrig=none\nground=false\ncamera=%s\n"
    !ex_id !ex_name !ex_name !ex_camera;
  List.iter (fun l -> Printf.fprintf oc "%s\n" l) !ex_lights;
  List.iter (fun (name, colour, _p) ->
    let (_, mat, col) =
      List.find (fun (n,_,_) -> n = colour) palette in
    Printf.fprintf oc "part=%s:%s.glb:%s:%s\n" name name mat col) ps;
  close_out oc;
  Printf.printf "%s: %d glb parts written\n" label (List.length ps)

let () =
  ex_name := "gizmos_light_gizmos"; ex_id := 412; ex_camera := "0,-11.5,5.5:0,0,1.2:45";
  ex_lights := ["light=point:-4,0,3.2:1,0.85,0.4:200:0"; "light=area:0.2,0,3.6:0.2,0,0:0.6,0.8,1:120:1.2,1.2"; "light=sun:0.4,0.3,-1:1,1,1:0.25"];
  ex_header := "# Bevy examples/gizmos/light_gizmos.rs (MIT/Apache upstream), humanoc form:\n# light gizmos\n# Semantics: Point-light gizmo (sphere+rays), spot-light cone wireframe, directional-light parallel arrows, rect-light rect wireframe; matching real bob lights (point/area/sun in .humanoc) light the ground.\n# BLOCKED/approx: no Gizmos surface/1px lines in bob/project form (neon bar geometry); spot cone is wireframe only -- bob spot form not claimed, spot illumination approximated by area light; gizmo config toggles/UI upstream not copied.\n# GLB parts from gen.ml (bob Z-up scene coords); part list\n# below is written by gen.ml (one part per primitive).\n# Run (480p, 5 s video):\n#   ocaml tools/humanoc.ml render --project examples/gizmos_light_gizmos/gizmos_light_gizmos.humanoc \\\n#     --out build/examples/gizmos_light_gizmos --fast --size 854x480 \\\n#     --frames 150 --fps 30 --render gizmos_light_gizmos.gif\n"

let () =
  ground_plate ();
  (* point light gizmo *)
  sphere "yellow" (-4.,0.,3.2) 0.3;
  for i = 0 to 7 do
    let t = float i *. pi /. 4. in
    bar "yellow" (-4.+.0.45*.cos t,0.,3.2 +. 0.45*.sin t)
                 (-4.+.0.8*.cos t,0.,3.2 +. 0.8*.sin t) 0.04
  done;
  text "yellow" (-4.7,0.,1.9) (0.26,0.,0.) (0.,0.,0.38) 0.03 "POINT";
  (* spot cone wireframe *)
  sphere "cyan" (0.2,0.,3.6) 0.22;
  circle "cyan" (0.2,0.,0.7) 1.25 (1.,0.,0.) (0.,1.,0.) 0.04;
  List.iter (fun t ->
    bar "cyan" (0.2,0.,3.6)
      (0.2 +. 1.25*.cos t, 1.25*.sin t, 0.7) 0.03)
    [0.; pi/.2.; pi; 1.5*.pi; pi/.4.; 1.25*.pi];
  text "cyan" (-0.45,0.,4.35) (0.26,0.,0.) (0.,0.,0.38) 0.03 "SPOT";
  (* directional arrows *)
  List.iter (fun x ->
    arrow "orange" (x,0.,4.3) (x +. 0.7,0.,3.1) 0.04 0.15)
    [2.6;3.5;4.4];
  text "orange" (2.7,0.,4.75) (0.26,0.,0.) (0.,0.,0.38) 0.03 "DIR";
  (* rect light wireframe *)
  rect_wire "magenta" (3.6,0.,1.6) (1.,0.,0.) (0.,0.,1.) 1.1 0.65 0.045;
  bar "magenta" (2.5,0.,2.25) (4.7,0.,0.95) 0.03;
  bar "magenta" (2.5,0.,0.95) (4.7,0.,2.25) 0.03;
  text "magenta" (3.05,0.,0.35) (0.26,0.,0.) (0.,0.,0.38) 0.03 "RECT";
  text "white" (-2.6,0.,5.6) (0.34,0.,0.) (0.,0.,0.48) 0.032
    "LIGHT GIZMOS";
  write_all "gizmos_light_gizmos"
