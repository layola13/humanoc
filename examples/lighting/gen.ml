(* Bevy examples/3d/lighting.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied (see lighting.humanoc for lights/camera and the
   blocked spot/ambient/emissive/texture approximations): white
   10x10 ground, two indigo 5x5 walls 0.15 thick, deep-pink unit
   cube, limegreen sphere r=0.5, bevy-logo plate, and r=0.1 marker
   spheres at the red/green/blue light positions. Bevy Y-up is
   mapped to humanoc Z-up, (x,y,z) -> (x,-z,y); the coordinates
   below are the resulting humanoc (Z-up) centres/sizes.
   Flat ground/walls/plate get a small thickness so every part is
   a closed solid (verify: volume > 0).
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (tools/hb_geometry.ml -> hb_cli geometry,
   cuboid/sphere-uv primitives; no mesh data generated in OCaml);
   run with cwd = this directory (tools/humanoc.ml does that on
   every build/render); generated .glb parts are gitignored and
   regenerated each run. The logo picture is the real upstream
   asset (branding/bevy_logo_light.png, alpha-masked in bob via
   texture uv=true), fetched at a pinned bevy commit with
   size/md5 checked below, never committed. *)
#use "../../tools/hb_geometry.ml";;
#load "unix.cma";;

(* Pinned upstream asset fetch (cached file matching size+md5 is
   kept, so repeat runs are offline; mismatch fails loudly). *)
let fetch_logo () =
  let name = "bevy_logo_light.png" in
  let size = 15171 in
  let md5 = "718d25e563676b91022565161d4f454c" in
  let matches file =
    Sys.file_exists file
    && (Unix.stat file).Unix.st_size = size
    && Digest.to_hex (Digest.file file) = md5
  in
  if matches name then
    Printf.printf "lighting: %s cached (size+md5 ok)\n%!" name
  else begin
    let url =
      "https://raw.githubusercontent.com/bevyengine/bevy/"
      ^ "dcba42879860faf8513a4b53c1cc2b8b04567c04/assets/branding/"
      ^ name
    in
    let tmp = name ^ ".tmp" in
    let code =
      Sys.command
        (Printf.sprintf "curl -fsSL -o %s %s" (Filename.quote tmp)
           (Filename.quote url))
    in
    if code <> 0 || not (matches tmp) then begin
      (try Sys.remove tmp with _ -> ());
      failwith ("lighting: fetching " ^ url ^ " failed or md5 mismatch")
    end;
    Sys.rename tmp name
  end

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.025) (10., 10., 0.05) 0.;
  Hb_geometry.box_scene "wall_left.glb" (2.5, 0., 2.5) (0.15, 5., 5.) 0.;
  Hb_geometry.box_scene "wall_back.glb" (0., 2.5, 2.5) (5., 0.15, 5.) 0.;
  (* bevy-logo plate yawed pi/8 about Z, alpha-mask logo texture
     wired (see lighting.humanoc) *)
  Hb_geometry.box_scene "logo_plate.glb" (-2.2, -1., 0.5) (2., 0.02, 0.5) 22.5;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  Hb_geometry.sphere_scene "sphere.glb" (1.5, -1.5, 1.) 0.5 24 16;
  (* marker spheres at light positions (lights offset 0.2 toward
     camera in lighting.humanoc so markers do not occlude) *)
  Hb_geometry.sphere_scene "marker_red.glb" (1., 0., 2.) 0.1 16 12;
  Hb_geometry.sphere_scene "marker_green.glb" (-1., 0., 2.) 0.1 16 12;
  Hb_geometry.sphere_scene "marker_blue.glb" (0., 0., 4.) 0.1 16 12;
  fetch_logo ();
  print_endline "lighting: 9 glb parts + logo texture written"
