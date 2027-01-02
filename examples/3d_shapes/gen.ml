#use "../../tools/texture_png.ml";;
(* Bevy examples/3d/3d_shapes.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied: 9 default 3D shapes (Cuboid, Tetrahedron,
   Capsule3d, Torus, Cylinder, Cone, ConicalFrustum, Sphere ico,
   Sphere uv) in a row x in [-7,7], y=2, z=+2.5; 7 Extrusion::new(_,
   1.) of default 2D shapes (Rectangle, Capsule2d, Annulus, Circle,
   Ellipse, RegularPolygon, Triangle2d) at x in [-8,8], y=2, z=-2.5;
   every shape rotated -PI/4 about X; Plane3d 50x50 SILVER ground;
   PointLight (8,16,8) intensity 10_000_000 and Camera3d (0,7,14)
   looking at (0,1,0) live in 3d_shapes.humanoc.
   Blocked upstream bits (no bob/project surface): uv_debug_texture
   material (approximated by distinct matte colours per part),
   space-key wireframe toggle + its UI text.

   All mesh generation lives in Rattle now: hb_geometry
   (crates/hb_geometry, bevy_shape/bevy_mesh primitive builders)
   behind `hb_cli geometry <shape> --out PART.glb [--params k=v]
   [--center x,y,z] [--rot-deg D]`. This file only carries the
   example presets (positions/sizes, bevy frame Y-up; hb_geometry
   stores bevy Y-up as glTF Y-up and bob load() maps it to the
   scene frame, landing parts where the old hand-rolled OCaml
   conversion put them), locates hb_cli and spawns it per part.
   No mesh data passes through OCaml. Sizes that differ from
   bevy defaults are the old gen.ml values, kept for equivalence:
   torus major=0.5 (bevy 0.75), conical-frustum height=1
   (bevy 0.5), annulus 0.25/0.5 (bevy 0.5/1.0), ellipse
   half_size 0.5:0.25 (bevy 1.0:0.5); sphere-ico is now a true
   icosphere (subdivisions=2), where the old gen approximated
   it with a 12x8 UV sphere.

   hb_cli location mirrors tools/humanoc.ml: $HB_CLI, else
   ../../build/hb_cli relative to this directory (cwd when
   tools/humanoc.ml runs gen.ml). Build it with
   `ocaml tools/build.ml` from the repo root; a missing or
   stale binary fails loudly here, never falls back to a
   local reimplementation.
   Run (cwd = this directory): ocaml gen.ml
   Generated .glb parts are gitignored, regenerated every render. *)

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("3d_shapes gen: " ^ msg); exit 1) fmt

let getenv_nonempty key =
  match Sys.getenv_opt key with
  | Some value when value <> "" -> Some value
  | _ -> None

let hb_cli () =
  match getenv_nonempty "HB_CLI" with
  | Some path -> path
  | None ->
      let path = "../../build/hb_cli" in
      if Sys.file_exists path then path
      else
        fail "hb_cli not found at %s (build: ocaml tools/build.ml \
              from repo root, or set $HB_CLI)" path

(* Spawn one hb_cli geometry command, inheriting stdout/stderr
   so its stats and loud errors reach the caller unedited. *)
let geometry hb_cli shape out params center rot_deg =
  let argv =
    [ hb_cli; "geometry"; shape; "--out"; out ]
    @ (match params with None -> [] | Some p -> [ "--params"; p ])
    @ [ "--center"; center; "--rot-deg"; rot_deg ]
  in
  let command = String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> ()
  | code -> fail "hb_cli geometry %s failed (exit %d)" shape code


(* Upstream uv_debug_texture(): 8x8, palette rotated right
   by one colour per row. Written at 64x64 (8px cells),
   generated each run, never committed. *)
let write_uv_debug () =
  let palette =
    [| (255,102,159); (255,159,102); (236,255,102); (121,255,102);
       (102,255,198); (102,198,255); (121,102,255); (236,102,255) |] in
  Texture_png.write_png "uv_debug.png" 64 64 (fun x y ->
      palette.((x / 8 + 8 - (y / 8)) mod 8))

let ring_points n r phase =
  String.concat "|"
    (List.init n (fun i ->
         let a = phase +. 2. *. Float.pi *. float i /. float n in
         Printf.sprintf "%.4f:%.4f" (r *. cos a) (r *. sin a)))

let () =
  let hb_cli = hb_cli () in
  write_uv_debug ();
  (* Upstream rows: Front z=+4 (11 shapes), Middle z=0
     (8 extrusions), Rear z=-4 (7 ring extrusions), all
     x in [-7,7], y=2, rotX -PI/4. *)
  let at x z = Printf.sprintf "%g,2,%g" x z in
  let rot = "-45" in
  geometry hb_cli "cuboid" "ground.glb"
    (Some "size=50:0.02:50") "0,-0.01,0" "0";
  let shape i name params out =
    geometry hb_cli name out params
      (at (-7. +. float i *. 1.4) 4.) rot in
  shape 0 "cuboid" (Some "size=1:1:1") "cuboid.glb";
  shape 1 "tetrahedron" None "tetrahedron.glb";
  shape 2 "capsule" (Some "radius=0.5,half_length=0.5") "capsule3d.glb";
  shape 3 "torus" (Some "major_radius=0.75,minor_radius=0.25") "torus.glb";
  shape 4 "cylinder"
    (Some "radius=0.5,half_height=0.5,resolution=48") "cylinder.glb";
  shape 5 "cone" (Some "radius=0.5,height=1,resolution=48") "cone.glb";
  shape 6 "conical-frustum"
    (Some "radius_bottom=0.5,radius_top=0.25,height=0.5,resolution=48")
    "conical_frustum.glb";
  shape 7 "sphere-ico" (Some "radius=0.5,subdivisions=2") "sphere_ico.glb";
  shape 8 "sphere-uv" (Some "radius=0.5,sectors=32,stacks=18")
    "sphere_uv.glb";
  shape 9 "tube"
    (Some "points=-0.5:0:0|0.5:0:0,half=0.02,closed=0") "segment3d.glb";
  shape 10 "tube"
    (Some "points=-0.5:0:0|0.5:0:0|0:0.5:0,half=0.02,closed=0")
    "polyline3d.glb";
  let extr i params out =
    geometry hb_cli "extrusion" out (Some params)
      (at (-7. +. float i *. 2.) 0.) rot in
  extr 0 "profile=rectangle,size=1:1,half_depth=0.5" "extr_rectangle.glb";
  extr 1 "profile=capsule2d,radius=0.5,half_length=0.5,resolution=16,half_depth=0.5"
    "extr_capsule2d.glb";
  extr 2 "profile=annulus,inner_radius=0.5,outer_radius=1,resolution=48,half_depth=0.5"
    "extr_annulus.glb";
  extr 3 "profile=circle,radius=0.5,resolution=48,half_depth=0.5"
    "extr_circle.glb";
  extr 4 "profile=ellipse,half_size=1:0.5,resolution=48,half_depth=0.5"
    "extr_ellipse.glb";
  extr 5 "profile=regular-polygon,radius=0.5,sides=6,phase=1.5707963,half_depth=0.5"
    "extr_regular_polygon.glb";
  extr 6 "profile=triangle2d,a=-0.5:-0.5,b=0.5:-0.5,c=0:0.5,half_depth=0.5"
    "extr_triangle2d.glb";
  extr 7
    "profile=polygon,points=0:0.8|-0.47:0.25|-0.47:-0.65|0.47:-0.65|0.47:0.25,half_depth=0.5"
    "extr_convex_polygon.glb";
  let ring i params out =
    geometry hb_cli "extrusion" out (Some params)
      (at (-7. +. float i *. (14. /. 6.)) (-4.)) rot in
  ring 0
    "profile=ring-polygon,points=-0.5:-0.5|0.5:-0.5|0.5:0.5|-0.5:0.5,inner_points=-0.4:-0.4|0.4:-0.4|0.4:0.4|-0.4:0.4,half_depth=0.5"
    "ring_rectangle.glb";
  ring 1
    (Printf.sprintf
       "profile=ring-polygon,points=%s,inner_points=%s,half_depth=0.5"
       (ring_points 24 0.5 0.) (ring_points 24 0.4 0.))
    "ring_capsule2d.glb";
  ring 2 "profile=annulus,inner_radius=0.5,outer_radius=1,resolution=48,half_depth=0.5"
    "ring_annulus.glb";
  ring 3 "profile=annulus,inner_radius=0.4,outer_radius=0.5,resolution=48,half_depth=0.5"
    "ring_circle.glb";
  ring 4
    (Printf.sprintf
       "profile=ring-polygon,points=%s,inner_points=%s,half_depth=0.5"
       (String.concat "|"
          (List.init 24 (fun i ->
               let a = 2. *. Float.pi *. float i /. 24. in
               Printf.sprintf "%.4f:%.4f" (cos a) (0.5 *. sin a))))
       (String.concat "|"
          (List.init 24 (fun i ->
               let a = 2. *. Float.pi *. float i /. 24. in
               Printf.sprintf "%.4f:%.4f" (0.9 *. cos a) (0.4 *. sin a)))))
    "ring_ellipse.glb";
  ring 5
    (Printf.sprintf
       "profile=ring-polygon,points=%s,inner_points=%s,half_depth=0.5"
       (ring_points 6 0.5 1.5707963) (ring_points 6 0.4 1.5707963))
    "ring_regular_polygon.glb";
  ring 6
    "profile=ring-polygon,points=-0.5:-0.5|0.5:-0.5|0:0.5,inner_points=-0.38:-0.38|0.38:-0.38|0:0.34,half_depth=0.5"
    "ring_triangle2d.glb";
  print_endline "3d_shapes: 26 shapes + ground + uv_debug written"
