(* Bevy examples/3d/pcss.rs -> GLB parts (MIT/Apache
   upstream, attribution retained). Default state:
   PalmTree scene (models/PalmTree/PalmTree.gltf, local
   refs read for node / material truth), directional
   light, soft shadows on, Gaussian shadow filtering.
   Asset truth used: trunk baseColor (0.618,0.264,0.114),
   leaves (0.211,0.800,0.149), landscape sand
   (1,0.967,0.568), water plane with StylizedWater
   texture, 7 fronds (Grid leaves) with crowns at bevy
   y~3.37, trunk node at bevy (0.759,1.817,-0.702).
   Humanoc form: procedural palm (curved trunk segments,
   7 drooping frond ribbons, coconuts), sand island and
   water plane. Bevy y-up -> bob z-up (x,y,z)->(x,-z,y):
   crown at scene (0,0.55,3.35), trunk base (0.9,0.8,0).
   PCSS itself (shadow-map percentage-closer filtering,
   soft_shadow_size / light radius 10, depth biases,
   Gaussian vs Temporal) is blocked / approximated by
   bob path-traced soft penumbrae, registered in
   pcss.humanoc; the alternate contact-hardening scene
   and point/spot light states are registered there too.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. One connected
   piece per part (bob verify). *)
#use "../../tools/hb_geometry.ml";;

let pi = acos (-1.)
type v3 = float * float * float
let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let scale k (a, b, c) : v3 = (k *. a, k *. b, k *. c)
let fmt f = Printf.sprintf "%.9g" f
let triples pts =
  String.concat "|"
    (List.map
       (fun p ->
          let (x, y, z) = Hb_geometry.to_bevy p in
          fmt x ^ ":" ^ fmt y ^ ":" ^ fmt z)
       pts)

let () =
  (* Water plane (asset Landscape_plane, texture blocked)
     and sand island (asset Landscape heightfield,
     flattened stand-in). *)
  Hb_geometry.box_scene "water.glb" (0., 8., -0.32)
    (140., 140., 0.1) 0.;
  Hb_geometry.box_scene "sand.glb" (0., 4., -0.25)
    (34., 34., 0.5) 0.;
  (* Curved trunk: hb_geometry tube-round along the
     centreline with per-point radii (watertight genus 0). *)
  let pts =
    [ ((0.9, 0.8, -0.1), 0.24); ((0.85, 0.78, 0.7), 0.23);
      ((0.72, 0.72, 1.5), 0.21); ((0.52, 0.66, 2.3), 0.20);
      ((0.28, 0.60, 3.0), 0.18); ((0.05, 0.55, 3.4), 0.16) ] in
  Hb_geometry.geometry "tube-round" "trunk.glb"
    (Some
       (Printf.sprintf "points=%s,radii=%s,resolution=14"
          (triples (List.map fst pts))
          (String.concat "|" (List.map (fun (_, r) -> fmt r) pts))))
    (0., 0., 0.) [];
  (* Coconuts at the crown, each its own part. *)
  List.iteri
    (fun i c ->
       Hb_geometry.sphere_scene (Printf.sprintf "coconut%d.glb" i)
         c 0.15 20 14)
    [ (0.12, 0.42, 3.28); (-0.14, 0.62, 3.30); (0.02, 0.72, 3.22) ];
  (* 14 fronds (two layers): hb_geometry ribbon3d blade each (stations
     along an arc, width tapering 0.52 -> 0.14 total,
     thickness 0.024; watertight, one piece). *)
  for k = 0 to 13 do
    let az = (2. *. pi *. float_of_int (k mod 7) /. 7.) +. 0.35 +. (if k >= 7 then 0.45 else 0.) in
    let dir = (cos az, sin az, 0.) in
    let side = (-.sin az, cos az, 0.) in
    let n = 8 in
    let station i =
      let t = float_of_int i /. float_of_int n in
      let along = 2.9 *. t in
      let height = 3.42 +. (1.15 *. t) -. (1.75 *. t *. t) in
      add (0.05, 0.55, 0.) (add (scale along dir) (0., 0., height)) in
    let pts = List.init (n + 1) station in
    let widths =
      List.init (n + 1) (fun i ->
        let t = float_of_int i /. float_of_int n in
        (0.95 -. (0.55 *. t)) /. 2.) in
    Hb_geometry.geometry "ribbon3d"
      (Printf.sprintf "frond%d.glb" k)
      (Some
         (Printf.sprintf
            "points=%s,sides=%s,half_widths=%s,half_thickness=0.012"
            (triples pts)
            (triples (List.init (n + 1) (fun _ -> side)))
            (String.concat "|" (List.map fmt widths))))
      (0., 0., 0.) []
  done;
  print_endline "pcss: 20 glb parts written"
