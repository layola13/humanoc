(* Generator for examples/sheen_subsurface: wiring proof for the
   project mat= sheen= / subsurface= / sss_radius= keys (bob
   mat(sheen=, subsurface=, sss_radius=), spec @materials).
   Three r=0.55 spheres on a floor slab: velvet (fabric preset,
   roughness 0.92, sheen 1), wax (plain, roughness 0.55,
   subsurface 0.95, sss_radius 0.06 m) and its plain twin as
   control (same colour/roughness, no subsurface). A back point
   light makes the wax scatter glow against the control.
   Probed bob 1.3.3 facts registered in the .humanoc header:
   sheen is a single scalar (no sheen-roughness/colour channel),
   subsurface amount alone is pixel-inert (plain parts need
   sss_radius; presets ignore the amount override).
   Parts are GLB (AGENTS.md default), written via tools/hb_geometry.ml (hb_geometry);
   run with cwd = this directory:
     (cd examples/sheen_subsurface && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;

let project =
  "# sheen/subsurface wiring proof (line 7): project mat= keys\n\
   # sheen= / subsurface= / sss_radius= -> bob mat(sheen=,\n\
   # subsurface=, sss_radius=) via snapshot + pipe_writer.\n\
   # velvet: fabric preset, roughness 0.92, sheen 1 (grazing\n\
   # velvet lobe). wax: plain, roughness 0.55, subsurface 0.95,\n\
   # sss_radius 0.06 m. control: wax twin without subsurface.\n\
   # Back point light (hidden behind the wax sphere) makes\n\
   # the wax scatter against control; floor slab grounds the\n\
   # spheres; no backdrop part -- its box front face\n\
   # rendered one triangle only (diagonal seam, probed by\n\
   # removal), the ClearColor world is the studio backdrop\n\
   # (similarity redo). Batch E detail 2026-12-31: camera\n\
   # pulled back -3.6 -> -4.3 (row no longer frame-filling,\n\
   # line7 88 suggestion addressed), back point 40 -> 70 W +\n\
   # sss_radius 0.12 -> 0.18; traced spp2 registered (--fast wax/control near-identical probed, traced SSS glow reads).\n\
   # Blocked / probed (bob 1.3.3, registered not faked):\n\
   # - sheen is one scalar: no sheen-roughness/colour channel\n\
   #   (sheen_roughness= is an unknown keyword, loud error);\n\
   #   bevy/KHR sheen colour+roughness lower to strength only.\n\
   # - subsurface amount alone is pixel-inert: plain parts need\n\
   #   sss_radius, presets (skin/ceramic/marble/leaf) ignore the\n\
   #   amount override (0 vs 1 pixel-equal, probed). sss_color=\n\
   #   and the (r,g,b) radius triple are not project keys yet.\n\
   # Regenerate: (cd examples/sheen_subsurface && ocaml gen.ml)\n\
   # Run (480p, 5 s video):\n\
   #   ocaml tools/humanoc.ml render --project examples/sheen_subsurface/sheen_subsurface.humanoc \\\n\
   #     --out build/examples/sheen_subsurface --spp 2 --size 854x480 \\\n\
   #     --frames 150 --fps 30 --render sheen_subsurface.gif\n\
   schema=humanoc-project/1\n\
   character_id=71\n\
   topology=sheen-subsurface/1\n\
   params_hash=sheen_subsurface\n\
   rig=none\n\
   ground=false\n\
   camera=0,-4.3,1.15:0,0,0.55:38\n\
   light=area:-2,-2.5,2.5:0,0,0.55:1,0.98,0.94:120:1.5,1.5\n\
   light=point:0,0.95,0.75:1,0.8,0.62:70:0\n\
   light=area:2.5,-2,1.5:0,0,0.55:0.9,0.93,1:40:1.2,1.2\n\
   background=0.169,0.173,0.184:1.4\n\
   part=floor:floor.glb:matte:0.2,0.22,0.28\n\
\
   part=velvet:velvet.glb:fabric:0.72,0.22,0.28\n\
   part=wax:wax.glb::0.88,0.58,0.46\n\
   part=control:control.glb::0.88,0.58,0.46\n\
   mat=floor;roughness=1\n\
\
   mat=velvet;roughness=0.92;sheen=1\n\
   mat=wax;roughness=0.55;subsurface=0.95;sss_radius=0.18\n\
   mat=control;roughness=0.55\n"

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  (* r=0.55 spheres (hb_geometry sphere-uv 64x40) at z=0.55 *)
  Hb_geometry.sphere_scene (dir ^ "/velvet.glb") (-1.3, 0., 0.55)
    0.55 64 40;
  Hb_geometry.sphere_scene (dir ^ "/wax.glb") (0., 0., 0.55)
    0.55 64 40;
  Hb_geometry.sphere_scene (dir ^ "/control.glb") (1.3, 0., 0.55)
    0.55 64 40;
  (* floor slab: spheres rest on z=0, contact shadows
     ground the row (old frame had a dark void band) *)
  Hb_geometry.box_scene (dir ^ "/floor.glb") (0., 3., -0.06)
    (14., 13., 0.12) 0.;
  (* No backdrop part: the old backdrop box front face
     rendered one triangle only (diagonal seam across the
     frame, probed by removal in /tmp); the ClearColor
     world background is the studio backdrop. *)
  let oc = open_out (dir ^ "/sheen_subsurface.humanoc") in
  output_string oc project;
  close_out oc;
  Printf.printf
    "sheen_subsurface: 3 spheres + floor + sheen_subsurface.humanoc written\n"
