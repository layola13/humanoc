(* Bevy examples/3d/volumetric_fog.rs -> GLB parts
   (MIT/Apache-2.0 upstream bevy; attribution retained).
   The glTF scene VolumetricFogExample.glb is NOT copied;
   its measured geometry is rebuilt procedurally: a long
   gable-roof hall (outer x +-3.16, eaves y 4.75, ridge
   y 6.32, z +-6.74 in bevy frame; inner shell inset
   ~0.3) whose right roof slope has an opening
   (bevy z -5.85..-3.02) covered by four wide slats
   (0.544 wide, 0.217 gaps) that the glTF directional
   sun (68300 lux, warm) shines through. One grey
   material (baseColor 0.8, roughness 0.5, double-sided,
   wall normal map not copied). Bevy y-up -> bob z-up:
   (x,y,z)->(x,-z,y), so the slat opening lands at bob
   y 3.02..5.85 on the +x roof slope, camera at bob
   (-1.7,-4.5,1.5) looking +y. Default part format is
   GLB, not OBJ (AGENTS.md), via hb_geometry
   (tools/hb_geometry.ml glue); run with cwd = this
   directory; generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

let box name centre size = Hb_geometry.box_scene name centre size 0.

(* Roof slope frame: u along the slope (ridge->eave),
   v along the hall, n = u x v. Slope drops 1.57 over
   run 3.16 (ridge z 6.32, eave z 4.75). *)
let slope_len = sqrt (3.16 *. 3.16 +. 1.57 *. 1.57)
let ux = 3.16 /. slope_len
let uz = 1.57 /. slope_len

let roof_slab name sign y0 y1 =
  let u = (sign *. ux, 0., -.uz) in
  let v = (0., 1., 0.) in
  let n = (uz, 0., sign *. ux) in
  (* Centre offset along the outward normal
     (sign*uz, 0, ux) so the inner face lies on the
     measured slope line. Thin slab (half 0.04, was
     0.09): the thick end faces at the slat opening
     (y 3.02 / 5.85) occluded the shaft entrances at
     the camera's grazing angle (user 2026-12-30:
     light entrance blocked). Inner face unchanged. *)
  let cx = sign *. 1.58 +. sign *. uz *. 0.04 in
  let cz = 5.535 +. ux *. 0.04 in
  Hb_geometry.obox_scene name (cx, (y0 +. y1) /. 2., cz) (u, v, n)
    (slope_len /. 2., (y1 -. y0) /. 2., 0.04)

(* Slats are thin planes on the roof slope line
   (centre = slope midpoint (1.58, 5.535), half-normal
   0.015). They used to hang 0.228 inside below the
   slope at (1.5, 5.32) with half-normal 0.07: at the
   camera's grazing view angle the 0.14 thickness
   shifted the 0.217 gaps shut (lateral shift ~0.26),
   so the bright shaft entrances were hidden behind a
   dropped checkerboard slab and the columns appeared
   to start mid-air under it. The glTF slats are
   double-sided planes; thin + on-plane restores the
   visible entrance slots. Width/gap unchanged, sun
   is near-normal to the slope, so shaft separation
   and patches are unchanged. *)
let slat name yc =
  let u = (ux, 0., -.uz) in
  let v = (0., 1., 0.) in
  let n = (uz, 0., ux) in
  Hb_geometry.obox_scene name (1.58, yc, 5.535) (u, v, n)
    (1.49, 0.272, 0.015)

(* Cross-rib along the hall (y) over the slat opening at
   slope distance t from the ridge. Registered deviation
   (docs/FOG_CALIBRATION.md, multi-column section): the
   glTF has no ribs, but without them the four slat-gap
   shaft slabs overlap in projection into one sheet in
   bob; four ribs (spacing 0.7, width 0.42 along the
   slope) cut each gap strip into five holes and the
   shafts separate into five parallel columns. Ribs
   are thin (half-normal 0.015, centre 0.03 above the
   slope plane, inner face just above the slats):
   the old half 0.09 ribs protruded 0.07 below the
   plane and, with the thick dropped slats, blocked
   the shaft entrances from the camera (user
   2026-12-30). Slope width 0.42 unchanged, so the
   five-column shadow separation is unchanged. *)
let rib name t =
  let u = (ux, 0., -.uz) in
  let v = (0., 1., 0.) in
  let n = (uz, 0., ux) in
  let cx = t *. ux +. uz *. 0.03 in
  let cz = 6.32 -. t *. uz +. ux *. 0.03 in
  Hb_geometry.obox_scene name (cx, 4.435, cz) (u, v, n)
    (0.21, 1.415, 0.015)

let () =
  (* Inner floor top at z 0.25, walls at x +-2.84. *)
  box "floor.glb" (0., 0., 0.125) (6.32, 13.48, 0.25);
  box "wall_l.glb" (-3.0, 0., 2.375) (0.32, 13.48, 4.75);
  box "wall_r.glb" (3.0, 0., 2.375) (0.32, 13.48, 4.75);
  (* Gable end walls (pentagon profile extruded in y). *)
  let gable =
    [ (-3.16, 0.); (3.16, 0.); (3.16, 4.75); (0., 6.32);
      (-3.16, 4.75) ] in
  Hb_geometry.prism_scene "gable_near.glb" gable (-6.74) (-6.5);
  Hb_geometry.prism_scene "gable_far.glb" gable 6.5 6.74;
  (* Left roof slope solid; right slope split around the
     slat opening y 3.02..5.85. *)
  roof_slab "roof_l.glb" (-1.) (-6.74) 6.74;
  roof_slab "roof_r_near.glb" 1. (-6.74) 3.02;
  roof_slab "roof_r_far.glb" 1. 5.85 6.74;
  (* Four slats over the opening (centres measured from
     the glTF: bevy z -3.295/-4.056/-4.818/-5.579). *)
  slat "slat0.glb" 3.295;
  slat "slat1.glb" 4.056;
  slat "slat2.glb" 4.818;
  slat "slat3.glb" 5.579;
  rib "rib0.glb" 0.55;
  rib "rib1.glb" 1.25;
  rib "rib2.glb" 1.95;
  rib "rib3.glb" 2.65;
  print_endline "volumetric_fog: 16 glb parts written"
