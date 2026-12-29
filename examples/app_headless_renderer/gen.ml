(* Bevy examples/app/headless_renderer.rs (MIT/Apache upstream) -> GLB parts.
   Headless renderer: 1920x1080 single_image, black clear,
   scene Circle r=4 white + Cuboid 1 srgb(124,144,255) at
   y=0.5, PointLight (4,8,4), Camera3d (-2.5,4.5,9); camera
   to GPU image -> copy to buffer -> channel -> save file at
   PostUpdate -> exit (single_image).
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_headless_renderer.humanoc.
   BLOCKED / excluded (registered, not faked):
   - wgpu RenderGraph/ImageCopyDriver/buffer map/channel:
   - no bob surface; pipeline shown as stage blocks+arrows.
   - Cube/base keep upstream size/colour.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir: (cd examples/app_headless_renderer && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Glb.write_box "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* Circle r=4 white base (slab approx) *)
  Glb.write_box "circle_base.glb" (-3.200, 0.000, 0.060) (3.400, 2.600, 0.120) 0.0;
  (* Cuboid 1x1x1 srgb(124,144,255) at y=0.5 *)
  Glb.write_box "cube.glb" (-3.200, 0.000, 0.620) (1.000, 1.000, 1.000) 0.0;
  (* GPU image render target 1920x1080 *)
  Glb.write_box "gpu_image_top.glb" (-0.700, 0.000, 2.650) (2.300, 0.700, 0.140) 0.0;
  (* GPU image render target 1920x1080 *)
  Glb.write_box "gpu_image_bot.glb" (-0.700, 0.000, 1.350) (2.300, 0.700, 0.140) 0.0;
  (* GPU image render target 1920x1080 *)
  Glb.write_box "gpu_image_left.glb" (-1.850, 0.000, 2.000) (0.140, 0.700, 1.300) 0.0;
  (* GPU image render target 1920x1080 *)
  Glb.write_box "gpu_image_right.glb" (0.450, 0.000, 2.000) (0.140, 0.700, 1.300) 0.0;
  (* ImageCopyDriver: image -> buffer *)
  Glb.write_box "copy1_shaft.glb" (0.850, 0.000, 2.000) (0.600, 0.700, 0.120) 0.0;
  (* ImageCopyDriver: image -> buffer *)
  Glb.write_box "copy1_head.glb" (1.150, 0.000, 2.000) (0.340, 0.500, 0.340) 45.0;
  (* CPU buffer (mapped) *)
  Glb.write_box "buffer.glb" (1.750, 0.000, 2.000) (1.100, 0.700, 1.100) 0.0;
  (* channel: buffer -> main world (1 frame latency) *)
  Glb.write_box "copy2_shaft.glb" (2.650, 0.000, 2.000) (0.600, 0.700, 0.120) 0.0;
  (* channel: buffer -> main world (1 frame latency) *)
  Glb.write_box "copy2_head.glb" (2.950, 0.000, 2.000) (0.340, 0.500, 0.340) 45.0;
  (* scene::update PostUpdate saves file *)
  Glb.write_box "save_file.glb" (3.750, 0.000, 2.000) (1.400, 0.700, 1.100) 0.0;
  (* single_image=true -> AppExit *)
  Glb.write_box "exit_single.glb" (3.750, 0.000, 0.700) (1.600, 0.700, 0.450) 0.0;
  (* pre_roll_frames before Render state *)
  Glb.write_box "pre_roll.glb" (-0.700, 0.000, 0.700) (2.300, 0.700, 0.550) 0.0;
  print_endline "app_headless_renderer: 15 glb parts written"
