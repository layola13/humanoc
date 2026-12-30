(* Bevy examples/3d/split_screen.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Plane3d 100x100 green
   srgb(0.3,0.5,0.3) at origin; DirectionalLight
   (euler ZYX 0,1,-PI/4, shadows, 2 cascades) and the
   Player 1 Camera3d (0,200,-150)->origin live in
   split_screen.humanoc.
   BLOCKED / approximation (registered, not faked):
   - SPLIT SCREEN ITSELF: four Camera3d (Player 1
     (0,200,-150), Player 2 (150,150,50), Player 3
     (100,150,-150), Player 4 (-100,80,150), all
     ->origin, order 0..3) each with a half-window
     Viewport quadrant, resized on WindowResized. The
     .humanoc project form has exactly one camera= line
     (a second is a loud duplicate-key error) and bob
     eval is one camera / full frame per pipe: no
     viewport surface. Only Player 1's view is rendered
     full-frame; the other three cameras are registered
     here, not composited or faked.
   - Fox.glb (animated, CC-BY PixelMannen/Asobo): asset
     + skeletal animation blocked (no glTF asset/texture
     or clip surface in project form; contact_shadows
     precedent). A procedural low-poly fox stand-in from
     boxes (orange body/head/ears/tail, white snout and
     tail tip, dark legs; ~80 long, ~41 tall on the
     100x100 plane, matching the upstream model's huge
     scale) holds the origin pose; it is NOT the asset.
   - Feathers UI (Player N labels, </> rotate buttons,
     UiTargetCamera, rotate_around +-0.1 rad): UI is
     excluded per AGENTS.md; interaction blocked.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y); fox parts
   below are scene coords directly, body along x with
   head toward +x (the asset's spine runs along +x, so
   Player 1 sees the side profile). Plane gets 0.5
   thickness, top at z=0.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry); run with cwd = this directory;
   generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

let box name centre size = Hb_geometry.box_scene (name ^ ".glb") centre size 0.

let () =
  box "plane" (0., 0., -0.25) (100., 100., 0.5);
  (* procedural fox stand-in, scene coords, head +x *)
  box "fox_body" (0., 0., 15.) (36., 12., 14.);
  box "fox_head" (25., 0., 25.) (14., 14., 14.);
  box "fox_snout" (35., 0., 22.) (10., 7., 7.);
  box "fox_ear_l" (23., -4.5, 36.) (4., 4., 10.);
  box "fox_ear_r" (23., 4.5, 36.) (4., 4., 10.);
  box "fox_leg_fl" (13., -4.5, 5.) (4.5, 4.5, 10.);
  box "fox_leg_fr" (13., 4.5, 5.) (4.5, 4.5, 10.);
  box "fox_leg_bl" (-13., -4.5, 5.) (4.5, 4.5, 10.);
  box "fox_leg_br" (-13., 4.5, 5.) (4.5, 4.5, 10.);
  box "fox_tail_a" (-23., 0., 19.) (15., 9., 9.);
  box "fox_tail_b" (-33., 0., 26.) (13., 8., 8.);
  box "fox_tail_tip" (-41., 0., 31.) (10., 7., 7.);
  print_endline "split_screen: 13 glb parts written"
