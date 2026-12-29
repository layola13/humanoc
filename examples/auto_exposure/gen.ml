(* Generator for examples/auto_exposure: Bevy
   examples/3d/auto_exposure.rs semantic copy (MIT/Apache-2.0
   bevy). Original: a dim box around the camera with a slot to a
   bright skybox, so rotating the camera swings the metered
   luminance and AutoExposure (compute-shader histogram metering,
   not on WebGL) adapts brightness like a human eye. Camera bevy
   (1,0,0) looking at origin + AutoExposure (metering mask
   textures/basic_metering_mask.png) + Skybox pisa ktx2 at
   brightness lux::DIRECT_SUNLIGHT; compensation curve
   LinearSpline [(9,-2),(13,0),(15,0),(17,2)] EV100->stops;
   walls: Plane3d normal -Z half_size (2,0.5) at levels -1..=1,
   sides +-X/+-Z, centre side*2 + Y*level, skipping level 0 +Z
   (the slot), colour srgb(0.5+side.x*0.5, 0.75-level*0.25,
   0.5+side.z*0.5); GlobalAmbientLight brightness 0; PointLight
   intensity 2000 at origin; Left/Right rotate camera about Y,
   C toggles compensation curve, M metering mask, V visualises
   mask, UI text shows toggle state.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): camera (1,0,0),
   levels become z=-1/0/1, bevy +-X walls stay x=+-2 (width along
   humanoc Y), bevy +-Z walls become y=-+2 (width along X), the
   skipped level-0 +Z wall is the y=-2 slot. Wall planes become
   thin closed boxes (GLB parts must be watertight solids).
   Auto exposure metering/adaptation itself is BLOCKED: bob
   render is one static exposure and there is no histogram
   metering loop, so nothing adapts as the view swings. What is
   wired is the real exposure= project key (pipe_writer emits
   bob exposure=), pinned to one frozen adapted state calibrated
   to this example: the static t=0 camera faces the dim -X walls
   with the bright slot out of frame, i.e. the dim end of the
   compensation curve, EV100 9 -> -2 stops, so exposure=-2.
   Probe (320x180 still, mean luma YAVG): no key (bob auto)
   125.4, exposure=-2 85.7, exposure=+2 186.6; -2 restores the
   dim-box / bright-slot contrast the example is about. The
   scene geometry/colours/light are copied exactly and the
   bright skybox is approximated by a neon panel + area light
   outside the slot (labelled in auto_exposure.humanoc).
   Parts are GLB via tools/glb.ml; run with cwd = this directory:
     (cd examples/auto_exposure && ocaml gen.ml) *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* (name, centre, size, colour) for the 11 walls, computed with
   the original loop: level -1..1, sides +-X/+-Z in bevy space,
   skip level 0 side +Z. *)
let walls =
  let acc = ref [] in
  for level = -1 to 1 do
    List.iter
      (fun (sx, sz, tag) ->
        if not (level = 0 && sz = 1.) then begin
          let colour =
            (0.5 +. (sx *. 0.5), 0.75 -. (float_of_int level *. 0.25),
             0.5 +. (sz *. 0.5))
          in
          (* bevy centre (2*sx, level, 2*sz) -> humanoc
             (2*sx, -2*sz, level); plane 4 wide x 1 high *)
          let centre =
            (2. *. sx, -2. *. sz, float_of_int level)
          in
          let size =
            if sx <> 0. then (0.06, 4., 1.) else (4., 0.06, 1.)
          in
          let lname =
            if level < 0 then "lm1" else if level = 0 then "l0" else "lp1"
          in
          acc := (Printf.sprintf "wall_%s_%s" tag lname, centre, size,
                  colour) :: !acc
        end)
      [ (-1., 0., "nx"); (1., 0., "px"); (0., -1., "nz"); (0., 1., "pz") ]
  done;
  List.rev !acc

let () =
  List.iter
    (fun (name, centre, size, _) ->
      Glb.write_box (dir ^ "/" ^ name ^ ".glb") centre size 0.)
    walls;
  (* bright skybox stand-in outside the y=-2 slot *)
  Glb.write_box (dir ^ "/sky_panel.glb") (0., -4.2, 0.) (11., 0.3, 6.5) 0.;
  let oc = open_out (dir ^ "/auto_exposure.humanoc") in
  output_string oc
    "# Bevy examples/3d/auto_exposure.rs semantic copy\n\
     # (MIT/Apache-2.0 bevy): dim coloured box around the camera\n\
     # with a slot to a bright skybox; rotating swings metered\n\
     # luminance and AutoExposure adapts like a human eye. Camera\n\
     # bevy (1,0,0) looking at origin (fov 45 default) +\n\
     # AutoExposure (basic_metering_mask.png) + Skybox pisa ktx2\n\
     # brightness lux::DIRECT_SUNLIGHT; compensation curve\n\
     # [(9,-2),(13,0),(15,0),(17,2)] EV100->stops; 11 walls\n\
     # Plane3d half_size (2,0.5), levels -1..1, sides +-X/+-Z,\n\
     # level-0 +Z skipped (slot), colour srgb(0.5+side.x*0.5,\n\
     # 0.75-level*0.25, 0.5+side.z*0.5); ambient brightness 0;\n\
     # PointLight intensity 2000 at origin. Bevy Y-up mapped to\n\
     # humanoc Z-up: (x,y,z)->(x,-z,y); slot is the y=-2 wall,\n\
     # wall planes are thin closed boxes (watertight GLB parts).\n\
     # Approximations / blocked:\n\
     # - exposure=-2 is the real project exposure key (bob\n\
     #   exposure= stops, positive brighter), pinned to one\n\
     #   frozen adapted state: static t=0 camera faces the dim\n\
     #   -X walls, slot out of frame, i.e. the compensation\n\
     #   curve's dim end EV100 9 -> -2 stops. Probe mean luma:\n\
     #   no key 125.4, -2 stops 85.7, +2 stops 186.6.\n\
     # - AutoExposure metering/adaptation itself: BLOCKED. bob\n\
     #   renders one static exposure; there is no histogram\n\
     #   metering loop, so nothing adapts when the view swings\n\
     #   from dim wall to bright slot -- exposure=-2 does not\n\
     #   meter. Metering mask texture, compensation curve as a\n\
     #   live mapping, C/M/V toggles and the state UI text:\n\
     #   BLOCKED / UI excluded. Left/Right camera rotation:\n\
     #   static t=0 camera, input excluded.\n\
     # - Skybox pisa ktx2 at DIRECT_SUNLIGHT brightness: BLOCKED\n\
     #   asset; neon panel + warm area light outside the slot are\n\
     #   the labelled bright-exterior approximation.\n\
     # - PointLight 2000 calibrated to bob watts for this room;\n\
     #   GlobalAmbientLight 0: bob world lighting is not\n\
     #   project-controllable; the exposure=-2 pin above is what\n\
     #   brings the walls back to bevy's dim-box level.\n\
     # Regenerate: (cd examples/auto_exposure && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/auto_exposure/auto_exposure.humanoc \\\n\
     #     --out build/examples/auto_exposure --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render auto_exposure.gif\n\
     schema=humanoc-project/1\n\
     character_id=13\n\
     topology=bevy-auto-exposure/1\n\
     params_hash=auto_exposure\n\
     rig=none\n\
     camera=1,0,0:0,0,0:45\n\
     light=point:0,0,0:1,1,1:3:0\n\
     light=area:0,-3.4,0:0,0,0:1,0.96,0.88:180:7,4\n\
     exposure=-2\n\
     part=sky_panel:sky_panel.glb:neon:1,0.97,0.9\n";
  List.iter
    (fun (name, _, _, (r, g, b)) ->
      Printf.fprintf oc "part=%s:%s.glb:matte:%.3f,%.3f,%.3f\n" name name r
        g b)
    walls;
  close_out oc;
  Printf.printf "auto_exposure: %d walls + sky panel written\n"
    (List.length walls)
