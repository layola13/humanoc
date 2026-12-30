(* Bevy examples/3d/lines.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied exactly (Bevy coords, all z=0):
   - LineList, LinearRgba::GREEN, Transform x=-1.5: segments
     (0,0,0)->(1,1,0) and (1,1,0)->(1,0,0).
   - LineStrip, LinearRgba::BLUE, Transform x=+0.5: points
     (0,0,0) (1,1,0) (2,0,0) (2,1,0) (3,1,0) with indices
     [0,1,u16::MAX,2,3,4]; the primitive-restart index breaks
     the strip, so segments are 0->1, 2->3, 3->4 and there is
     deliberately NO segment 1->2. That gap is preserved here.
   - Camera3d (-2,2.5,5) looking at origin lives in
     lines.humanoc; upstream has no light (the custom
     LineMaterial shader outputs the uniform colour unlit).
   BLOCKED / approximation (registered, not faked): bob and the
   .humanoc project form have no PrimitiveTopology::LineList /
   LineStrip surface, no 1px line width and no custom WESL
   fragment shader (assets/shaders/line_material.wesl), so each
   segment is a thin neon bar of 0.03 world-unit square section
   centred on the segment (upstream 1px at this camera distance
   is ~0.01 world units; 0.03 keeps the bars legible at 480p --
   px width has no world-unit equivalent, cf. wireframe). The
   example is static upstream; the 5 s video is the same frame
   (project form has no camera-move/animation surface, so no
   camera push-in is faked).
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y); bar geometry
   below is built in scene Z-up coords from mapped endpoints.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (tools/hb_geometry.ml -> hb_cli geometry,
   square-section bar primitive); run with cwd = this
   directory (tools/humanoc.ml does that on every
   build/render); generated .glb parts are gitignored,
   regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

(* Bevy (x,y,z) -> scene Z-up (x,-z,y), plus the entity's
   Transform x offset. *)
let bevy dx (x, y, z) = (x +. dx, -.z, y)

let half = 0.015 (* 0.03 square section, see header *)

let () =
  (* LineList (green), entity offset x=-1.5 *)
  Hb_geometry.bar_scene "list_seg0.glb"
    (bevy (-1.5) (0., 0., 0.)) (bevy (-1.5) (1., 1., 0.)) half;
  Hb_geometry.bar_scene "list_seg1.glb"
    (bevy (-1.5) (1., 1., 0.)) (bevy (-1.5) (1., 0., 0.)) half;
  (* LineStrip (blue), entity offset x=+0.5, restart between
     point 1 and point 2: segments 0->1, 2->3, 3->4 only *)
  Hb_geometry.bar_scene "strip_seg0.glb"
    (bevy 0.5 (0., 0., 0.)) (bevy 0.5 (1., 1., 0.)) half;
  Hb_geometry.bar_scene "strip_seg1.glb"
    (bevy 0.5 (2., 0., 0.)) (bevy 0.5 (2., 1., 0.)) half;
  Hb_geometry.bar_scene "strip_seg2.glb"
    (bevy 0.5 (2., 1., 0.)) (bevy 0.5 (3., 1., 0.)) half;
  print_endline "lines: 5 glb parts written"
