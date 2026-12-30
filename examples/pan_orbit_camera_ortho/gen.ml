(* Bevy examples/camera/pan_orbit_camera_ortho.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Upstream scene:
   spawn_helmets(27) -- a 3x3x3 grid of the external
   PlaneEngine glTF at Bevy (2x,2y,2z), x,y,z in -1..1, scale
   1, under an orthographic PanOrbitCamera at Bevy (10,10,10)
   (projection/camera in the .humanoc). That asset is not in
   this repo (blocked), so each engine is a procedural
   stand-in sized for the grid: a 9-lobe radial silhouette
   prism (one connected piece; verify rejects multi-piece
   parts, and 27 detailed engines would be 500+ parts) plus a
   steel hub cylinder, overall radius 0.65, axis along bob Y
   (= Bevy Z), front toward -Y. Bevy y-up -> bob z-up
   (x,y,z)->(x,-z,y): centre Bevy (2x,2y,2z) -> bob
   (2x,-2z,2y), computed below. Default part format is GLB,
   not OBJ (AGENTS.md), via hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this
   directory (tools/humanoc.ml does that on every
   build/render); generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

(* capped cylinder a->b: hb_geometry tube-round *)
let cyl out a b r seg =
  Hb_geometry.tube_round_scene out [ a; b ] [ r; r ] seg

let pi = 4.0 *. atan 1.0
type vec = float * float * float
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let fmt f = Printf.sprintf "%.9g" f

(* 9-lobe radial silhouette prism: outline in the XZ plane
   (outer lobe arcs at radius r, valleys at 0.55r), extruded
   along Y in [-0.16r, 0.16r] -- hb_geometry polygon
   extrusion, depth along scene Y. One connected piece. *)
let engine_body out c r =
  let outline =
    let pts = ref [] in
    for i = 8 downto 0 do
      let a = 2. *. pi *. float i /. 9. +. pi /. 2. in
      let w = 0.17 in
      pts := (r, a -. w) :: (r, a +. w)
             :: (0.55 *. r, a +. pi /. 9.) :: !pts
    done;
    !pts in
  let points =
    String.concat "|"
      (List.map
         (fun (rad, a) ->
            fmt (rad *. cos a) ^ ":" ^ fmt (rad *. sin a))
         outline) in
  Hb_geometry.geometry "extrusion" out
    (Some
       (Printf.sprintf "profile=polygon,points=%s,half_depth=%s"
          points (fmt (0.16 *. r))))
    (Hb_geometry.to_bevy c)
    (Hb_geometry.basis_arg
       ((-1., 0., 0.), (0., 1., 0.), (0., 0., -1.)))

let () =
  let idx = ref 0 in
  for x = -1 to 1 do
    for y = -1 to 1 do
      for z = -1 to 1 do
        (* Bevy centre (2x,2y,2z) -> bob (2x,-2z,2y) *)
        let c = (2. *. float x, -2. *. float z, 2. *. float y) in
        engine_body (Printf.sprintf "engine_%d.glb" !idx) c 0.65;
        cyl
          (Printf.sprintf "hub_%d.glb" !idx)
          (add c (0., -0.30, 0.)) (add c (0., 0.14, 0.)) 0.24 20;
        incr idx
      done
    done
  done;
  Printf.printf "pan_orbit_camera_ortho: %d glb parts written\n"
    (2 * !idx)
