(* Generator for examples/skybox: Bevy examples/3d/skybox.rs
   semantic copy (MIT/Apache bevy). Upstream has NO scene
   geometry: a Ryfjallet cubemap (CC-BY 3.0 photo by Emil
   Persson/Humus) as camera Skybox brightness 1000, cycling
   PNG/ASTC4x4/BC7/ETC2 variants every 3 s; DirectionalLight
   illuminance 32000 rot_x(-pi/4) rotate_y 0.5 rad/s;
   GlobalAmbientLight srgb(210,220,240) brightness 1;
   Msaa::Off + TAA + SSAO; FreeCamera Bevy (0,0,8)->origin
   fov 45.
   Detail pass (2026-12-31 line3, upstream source
   item-by-item):
   - TRUE FACE AT FULL RESOLUTION: Bevy's asset is Humus's
     2048x2048 negz.jpg resized to a 256x256 stacked PNG
     (assets/textures/Ryfjallet_cubemap_readme.txt:
     mogrify -resize 256x256). The 256 face centre crop
     upscaled 8x was the blur/wash the audit flagged. Here
     the original 2048 negz face is fetched pinned
     (commit+size+md5 verified, never committed) from a
     GitHub mirror of the Humus cubemap set and textured
     on the backdrop panel (half 24 at bob y=16, camera
     (0,-8,0): subtends the face's 90 degrees, fov 45
     crops the face centre exactly as upstream).
   - Orientation: lake-left / peak-bottom is cubemap
     inside-view truth (negz face u runs toward -x seen
     from inside), NOT a mirror defect; kept as upstream.
   - Wash fix: neon emission 0.55 + exposure -0.4
     (Skybox brightness 1000 + TonyMcMapface approximated;
     full neon washed the upper 60% white, probed).
   - Sun: illuminance 32000 rot_x(-pi/4) -> bob sun
     (0,0.2,-1) power 0.5 calibrated, fixed initial dir;
     ambient srgb(210,220,240) b=1 has no geometry to
     light upstream either (no scene meshes), omitted.
   - Missing/blocked: true cubemap sampling (single negz
     panel), ASTC/BC7/ETC2 cycling + stacked-2d cube
     reinterpretation, light rotation 0.5 rad/s, TAA/SSAO/
     Msaa::Off, FreeCamera input.
   The fetched JPEG is written as ryfjallet_negz.png:
   bob's picture loader sniffs content (anisotropy
   precedent: basecolor jpeg under .png name); hb_cli
   gates texture files to .png/.hdr by extension.
   Parts are GLB (AGENTS.md default) via hb_geometry;
   run with cwd = this directory:
   (cd examples/skybox && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#load "unix.cma";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

(* Pinned fetch of the true 2048x2048 Ryfjallet negz face
   (Humus CC-BY 3.0; mirror gam0022/hanamaru-renderer
   textures/cube/Ryfjallet/negz.jpg). Size+md5 verified
   before bob sees it; cached match stays offline. *)
let fetch_negz dst =
  let size = 1004938 in
  let md5 = "bfb0e5f384e1155eb0e17c0134a3c2ef" in
  let url =
    "https://raw.githubusercontent.com/gam0022/hanamaru-renderer/"
    ^ "f292ed3646e67b69ca96360fac71cd55d96f39a1/"
    ^ "textures/cube/Ryfjallet/negz.jpg" in
  let md5_hex file =
    let digest = Digest.file file in
    let buf = Buffer.create 32 in
    String.iter
      (fun c -> Printf.bprintf buf "%02x" (Char.code c))
      digest;
    Buffer.contents buf in
  let matches file =
    Sys.file_exists file
    && (Unix.stat file).Unix.st_size = size
    && md5_hex file = md5 in
  if matches dst then
    Printf.printf "skybox: %s cached (size+md5 ok)\n%!" dst
  else begin
    let tmp = dst ^ ".tmp" in
    let code =
      Sys.command
        (Printf.sprintf "curl -fsSL -o %s %s"
           (Filename.quote tmp) (Filename.quote url)) in
    if code <> 0 then
      failwith (Printf.sprintf "skybox: curl failed (%d) %s" code url);
    if not (matches tmp) then begin
      (try Sys.remove tmp with _ -> ());
      failwith "skybox: negz.jpg size/md5 mismatch (pinned fetch)"
    end;
    Sys.rename tmp dst
  end

let () =
  fetch_negz (path "ryfjallet_negz.png");
  Hb_geometry.obox_scene (path "backdrop.glb") (0., 16., 0.)
    ((-1., 0., 0.), (0., 0., -1.), (0., -1., 0.)) (24., 24., 0.2);
  let oc = open_out (path "skybox.humanoc") in
  output_string oc
    "# Bevy examples/3d/skybox.rs semantic copy (MIT/Apache\n\
     # bevy): upstream has NO scene geometry -- a Ryfjallet\n\
     # cubemap (CC-BY 3.0, Emil Persson/Humus) as camera Skybox\n\
     # brightness 1000, cycling PNG/ASTC4x4/BC7/ETC2 variants\n\
     # every 3 s; DirectionalLight illuminance 32000 rot_x(-pi/4)\n\
     # rotate_y 0.5 rad/s; GlobalAmbientLight srgb(210,220,240)\n\
     # brightness 1; Msaa::Off + TAA + SSAO; FreeCamera bevy\n\
     # (0,0,8)->origin fov 45. Bevy Y-up -> bob Z-up\n\
     # (x,y,z)->(x,-z,y): camera (0,-8,0)->origin kept exact.\n\
     # Detail pass (2026-12-31 line3): TRUE 2048x2048 negz\n\
     # face (Humus original; Bevy asset is it resized to\n\
     # 256) fetched pinned commit+size+md5 by gen.ml, never\n\
     # committed, textured on backdrop half-24 at y=16\n\
     # subtending the face's 90 degrees so fov 45 crops the\n\
     # centre as upstream; lake-left is cubemap inside-view\n\
     # truth, not a mirror defect. Neon emission 0.55 +\n\
     # exposure -0.4 approximate Skybox brightness 1000 +\n\
     # TonyMcMapface (full neon washed upper frame white).\n\
     # Ambient has no upstream geometry to light, omitted;\n\
     # sun 32000 calibrated to bob 0.5, rotation blocked.\n\
     # BLOCKED: true cubemap sampling, ASTC/BC7/ETC2 cycling,\n\
     # stacked-2d reinterpretation, TAA/SSAO/Msaa/FreeCamera.\n\
     # Regenerate: (cd examples/skybox && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/skybox/skybox.humanoc \\\n\
     #     --out build/examples/skybox --no-fast --spp 2 --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render skybox.gif\n\
     schema=humanoc-project/1\n\
     character_id=7\n\
     topology=bevy-skybox/1\n\
     params_hash=skybox\n\
     rig=none\n\
     ground=false\n\
     camera=0,-8,0:0,0,0:45\n\
     light=sun:0,0.2,-1:1,1,1:0.5\n\
     exposure=-0.4\n\
     part=backdrop:backdrop.glb:neon:1,1,1\n\
     texture=backdrop;file=ryfjallet_negz.png;tscale=1;uv=true\n\
     mat=backdrop;roughness=1;emissive=1,1,1;emission=0.55\n";
  close_out oc;
  print_endline "skybox: true 2048 Ryfjallet negz backdrop written"
