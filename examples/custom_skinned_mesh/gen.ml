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
   Fragmentation fix (2026-12-30): automatic-weight
   gradient concentrates near the joint (probed via bob
   --out GLB weights: row z=-0.2 already ~48% joint1-half,
   z=+0.2 ~52% half + 48% joint1), so the old
   subdivisions_y=4 strip (6 rows, none at the pivot)
   tore into a bowtie/crease at +-90 deg. subdivisions_y
   =39 (41 rows, z step 0.05, centre row at the pivot)
   samples the same gradient finely: bend/twist/fold
   render continuous (probed front-view renders).
   BLOCKED / approximation (registered, not faked):
   - Scale animation (i=-2,-1,3) and vertical/depth
     translation (i=0 y, i=1, i=3): clippose swings bone
     rotations only. i=0,2 x-translation approximated by
     a 4-long pendulum pivot under joint1 (arc + tilt);
     scale/vertical strips hold still.
   - sin(elapsed) timing (period 2pi s, +-90 deg): 5 s
     cosine clip swing -90..90 stands in.
   - ChaCha8 seed-42 colours + gizmo axes:
     deterministic LCG colours, no gizmos. The
     uv_checker_bw.png texture IS the real upstream
     asset (2026-12-30 true-asset re-audit: fetched
     pinned+verified via tools/bevy_asset.ml, bevy repo
     asset MIT/Apache, never committed) applied per
     strip via texture=; bob boxed mapping (tscale)
     stands in for upstream per-strip UVs (blocked:
     exact UV mapping).
   Geometry via hb_geometry subdivided cuboid; run with cwd = this
   directory; generated .glb parts are gitignored. This
   .humanoc / main.rt are committed, not written here. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let dir = Filename.dirname Sys.argv.(0)

let tag i = if i < 0 then Printf.sprintf "m%d" (-i)
            else Printf.sprintf "p%d" i

let () =
  (* subdivided strip: scene x in [cx-0.5,cx+0.5], z rows
     -1..1 step 0.05 (41 rows; fine sampling of the bob
     automatic-weight gradient, see header), thickness
     y +-0.02 at depth cy; bevy cuboid size (1,2,0.04)
     subdivisions_y=39 *)
  List.iter
    (fun i ->
      let x = float i *. 1.5 in
      let y = float (abs i) *. 0.01 in
      Hb_geometry.geometry "cuboid"
        (Filename.concat dir ("strip_" ^ tag i ^ ".glb"))
        (Some "size=1:2:0.04,subdivisions_y=39")
        (Hb_geometry.to_bevy (x, y, 0.)) [])
    (List.init 10 (fun k -> k - 5));
  Bevy_asset.fetch "assets/textures"
    [ ("uv_checker_bw.png", 84853,
       "23d0adf5c3f9028e7869b9c61b03a68b") ];
  print_endline "custom_skinned_mesh: 10 strip glb parts + uv_checker_bw.png ready"
