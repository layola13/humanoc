(* Bevy examples/animation/custom_skinned_mesh.rs -> GLB
   parts (MIT/Apache upstream; Khronos SimpleSkin shape).
   Semantics copied: 10 copies (i=-5..4) of a 1x2 plane
   (rows y=0,0.5,1,1.5,2, joint weights for joint1
   0,0.25,0.5,0.75,1) at x=i*1.5, z=-(|i|*0.01), each with
   joint0 at (i*1.5,0,z) and child joint1 animated by
   sin(elapsed): i=-5 rot X 90deg*sin, -4 rot Y, -3 rot Z,
   -2 scale.x=sin+1, -1 scale.y=sin+1, 0 translation
   (0.5 sin, cos), 1 (y sin, z cos), 2 x sin, 3 y sin +
   scale.x, 4 static. Inverse bindposes translate
   (-0.5,-1,0), so strips centre on (i*1.5,0) spanning
   y -1..1. Camera3d (2.5,2.5,9)->origin, ambient 3000,
   random srgb colour (ChaCha8 seed 42) + uv_checker
   texture per strip, gizmo axes on joint1.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y); strips are
   subdivided thin boxes in the x-z plane, z -1..1.
   Skinning: each strip binds to [joint0,joint1] with
   bob automatic weights; joint0 segment points down
   (centre->z-1), joint1 up (centre->z+1), so weights
   grade bottom->joint0, top->joint1 like upstream rows
   (exact per-vertex weights have no import surface).
   BLOCKED / approximation (registered, not faked):
   - Scale animation (i=-2,-1,3) and vertical/depth
     translation (i=0 y, i=1, i=3): clippose swings bone
     rotations only. i=0,2 x-translation approximated by
     a 4-long pendulum pivot under joint1 (arc + tilt);
     scale/vertical strips hold still.
   - sin(elapsed) timing (period 2pi s, +-90 deg): 5 s
     cosine clip swing -90..90 stands in.
   - ChaCha8 seed-42 colours + uv_checker texture +
     gizmo axes: deterministic LCG colours, plain matte,
     no gizmos (texture/gizmo surfaces not in project
     form for these parts).
   Parts are GLB via tools/glb.ml; run with cwd = this
   directory; generated .glb parts are gitignored. This
   script also writes custom_skinned_mesh.humanoc. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* subdivided strip: x in [cx-0.5,cx+0.5], z rows -1..1,
   thickness y +-0.02 at depth cy; flat face normals *)
let write_strip file cx cy =
  let rows = [ -1.; -0.5; 0.; 0.5; 1. ] in
  let verts = ref [] and tris = ref [] in
  let add_quad normal p1 p2 p3 p4 =
    let base = List.length !verts in
    verts := !verts @ [ (p1, normal); (p2, normal);
                        (p3, normal); (p4, normal) ];
    tris := !tris @ [ (base, base + 1, base + 2);
                      (base, base + 2, base + 3) ] in
  let rec pairs = function
    | a :: (b :: _ as rest) -> (a, b) :: pairs rest
    | _ -> [] in
  List.iter (fun (z0, z1) ->
      let xl = cx -. 0.5 and xr = cx +. 0.5 in
      let yf = cy -. 0.02 and yb = cy +. 0.02 in
      (* front (-y), back (+y), left (-x), right (+x) *)
      add_quad (0., -1., 0.) (xl, yf, z0) (xr, yf, z0)
        (xr, yf, z1) (xl, yf, z1);
      add_quad (0., 1., 0.) (xr, yb, z0) (xl, yb, z0)
        (xl, yb, z1) (xr, yb, z1);
      add_quad (-1., 0., 0.) (xl, yb, z0) (xl, yf, z0)
        (xl, yf, z1) (xl, yb, z1);
      add_quad (1., 0., 0.) (xr, yf, z0) (xr, yb, z0)
        (xr, yb, z1) (xr, yf, z1))
    (pairs rows);
  let xl = cx -. 0.5 and xr = cx +. 0.5 in
  let yf = cy -. 0.02 and yb = cy +. 0.02 in
  add_quad (0., 0., -1.) (xl, yb, -1.) (xr, yb, -1.)
    (xr, yf, -1.) (xl, yf, -1.);
  add_quad (0., 0., 1.) (xl, yf, 1.) (xr, yf, 1.)
    (xr, yb, 1.) (xl, yb, 1.);
  Glb.write (Filename.concat dir file) !verts !tris

let tag i = if i < 0 then Printf.sprintf "m%d" (-i)
            else Printf.sprintf "p%d" i

(* deterministic colours (upstream ChaCha8 seed 42 is not
   reproduced; see header) *)
let colours =
  let state = ref 42 in
  let next () =
    state := (!state * 1103515245 + 12345) land 0x7fffffff;
    float (!state mod 1000) /. 1000. in
  List.init 10 (fun _ -> (next (), next (), next ()))

let header = {|
# Bevy examples/animation/custom_skinned_mesh.rs copy
# (MIT/Apache bevy): 10 skinned 1x2 strips i=-5..4 at
# x=i*1.5, joint weights 0..1 bottom->top, joint1
# animated sin(elapsed): rot X/Y/Z (i=-5,-4,-3), scale
# x/y (-2,-1), translation (0,1,2,3), static (4).
# Camera3d (2.5,2.5,9)->origin, ambient 3000.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y). Strips bind
# [joint0,joint1], bob automatic weights grade by the
# down/up bone segments (exact weights: no surface).
# BLOCKED: scale + vertical/depth translation (clippose
# rotations only; i=0,2 x-translation via 4-long
# pendulum pivot, arc+tilt), sin timing (5 s cosine
# clip), ChaCha8 colours/uv_checker texture/gizmo axes
# (LCG colours, plain matte, no gizmos).
# Regenerate: (cd examples/custom_skinned_mesh && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/custom_skinned_mesh/custom_skinned_mesh.humanoc \
#     --out build/examples/custom_skinned_mesh --fast --size 854x480 \
#     --frames 150 --fps 30 --render custom_skinned_mesh.gif
schema=humanoc-project/1
character_id=83
topology=bevy-custom-skinned-mesh/1
params_hash=custom_skinned_mesh
rig=custom
bone=root:-:0,0,-1.5:0,0,1.5
|}

let () =
  let oc = open_out (Filename.concat dir "custom_skinned_mesh.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let strips = List.init 10 (fun k -> k - 5) in
  List.iter (fun i ->
      let x = float i *. 1.5 in
      let y = float (abs i) *. 0.01 in (* bevy z -> bob -y, negated *)
      Printf.fprintf oc "bone=j0_%s:root:%.4f,%.4f,0:%.4f,%.4f,-1\n"
        (tag i) x y x y;
      if i = 0 || i = 2 then
        Printf.fprintf oc "bone=pivot_%s:j0_%s:%.4f,%.4f,-4:%.4f,%.4f,0\n"
          (tag i) (tag i) x y x y;
      let parent = if i = 0 || i = 2 then "pivot_" ^ tag i
                   else "j0_" ^ tag i in
      Printf.fprintf oc "bone=j1_%s:%s:%.4f,%.4f,0:%.4f,%.4f,1\n"
        (tag i) parent x y x y)
    strips;
  Printf.fprintf oc "clip=skin\nclipdecl=skin:5\n";
  (* rotation strips: bevy X->bob rx, Y->rz, Z->ry *)
  Printf.fprintf oc "clippose=skin:j1_m5:-90,0,0:90,0,0\n";
  Printf.fprintf oc "clippose=skin:j1_m4:0,0,-90:0,0,90\n";
  Printf.fprintf oc "clippose=skin:j1_m3:0,-90,0:0,90,0\n";
  (* x-translation strips via pendulum: amp 0.5 / 1.0, R=4 *)
  let pi = 4.0 *. atan 1.0 in
  let deg amp = asin (amp /. 4.) *. 180. /. pi in
  Printf.fprintf oc "clippose=skin:pivot_p0:0,%.4f,0:0,%.4f,0\n"
    (-.deg 0.5) (deg 0.5);
  Printf.fprintf oc "clippose=skin:pivot_p2:0,%.4f,0:0,%.4f,0\n"
    (-.deg 1.0) (deg 1.0);
  Printf.fprintf oc "ground=false\n";
  Printf.fprintf oc "camera=2.5,-9,2.5:0,0,0:45\n";
  Printf.fprintf oc "light=area:0,-8,3:0,0,0:1,1,1:1400:16,7\n";
  Printf.fprintf oc "light=sun:0.3,-0.5,-1:1,1,1:1.2\n";
  List.iteri (fun k i ->
      let x = float i *. 1.5 in
      let y = float (abs i) *. 0.01 in
      let name = "strip_" ^ tag i in
      write_strip (name ^ ".glb") x y;
      let (r, g, b) = List.nth colours k in
      Printf.fprintf oc "part=%s:%s.glb:matte:%.4f,%.4f,%.4f:j0_%s+j1_%s\n"
        name name r g b (tag i) (tag i))
    strips;
  close_out oc;
  print_endline "custom_skinned_mesh: 10 glb parts + humanoc written"
