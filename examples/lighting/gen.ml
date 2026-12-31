(* Bevy examples/3d/lighting.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied (see lighting.humanoc for lights/camera and the
   blocked spot/ambient/emissive/texture approximations): white
   10x10 ground, two indigo 5x5 walls 0.15 thick, deep-pink unit
   cube, limegreen sphere r=0.5, bevy-logo plate, and r=0.1 marker
   spheres at the red/green/blue light positions. Bevy Y-up is
   mapped to humanoc Z-up, (x,y,z) -> (x,-z,y); the coordinates
   below are the resulting humanoc (Z-up) centres/sizes.
   Flat ground/walls get a small thickness so every part is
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

(* Closed UV plate GLB (detail line A 2026-12-31): upstream
   logo is a Rectangle plane, cull_mode None, AlphaMode::Mask.
   The old thin cuboid textured every face, showing a mirrored
   black ghost logo through the transparent regions (texture-
   example precedent); a bare single quad is not watertight
   and fails hb_cli verify. This plate is a closed prism:
   front face carries the logo UVs, back and side faces have
   UVs collapsed to the transparent corner pixel, so alpha
   mask cuts them away. Scene Z-up -> glTF Y-up (x,z,-y).
   UV v is inverted (bottom verts v=1) because bob uv=true
   samples the picture bottom-up; that replaces the
   row-flipped PNG copy other examples generate. *)
let write_plate path (cx, cy, cz) (ux, uy, uz) (vx, vy, vz) hu hv thick =
  let n =
    (uy *. vz -. uz *. vy, uz *. vx -. ux *. vz, ux *. vy -. uy *. vx)
  in
  let (nx, ny, nz) = n in
  let corner su sv sn =
    (cx +. (su *. hu *. ux) +. (sv *. hv *. vx)
     +. (sn *. thick /. 2. *. nx),
     cy +. (su *. hu *. uy) +. (sv *. hv *. vy)
     +. (sn *. thick /. 2. *. ny),
     cz +. (su *. hu *. uz) +. (sv *. hv *. vz)
     +. (sn *. thick /. 2. *. nz))
  in
  (* front 0..3 (logo UV), back 4..7 (collapsed UV) *)
  let verts =
    [ (corner (-1.) (-1.) 1., (0., 1.));
      (corner 1. (-1.) 1., (1., 1.));
      (corner 1. 1. 1., (1., 0.));
      (corner (-1.) 1. 1., (0., 0.));
      (corner (-1.) (-1.) (-1.), (0., 0.));
      (corner 1. (-1.) (-1.), (0., 0.));
      (corner 1. 1. (-1.), (0., 0.));
      (corner (-1.) 1. (-1.), (0., 0.)) ]
  in
  let tris =
    [ 0; 1; 2; 0; 2; 3; (* front *)
      5; 4; 7; 5; 7; 6; (* back *)
      4; 5; 1; 4; 1; 0; (* bottom *)
      3; 2; 6; 3; 6; 7; (* top *)
      4; 0; 3; 4; 3; 7; (* left *)
      1; 5; 6; 1; 6; 2 (* right *) ]
  in
  let bin = Buffer.create 512 in
  let f32 v =
    let bits = Int32.bits_of_float v in
    for i = 0 to 3 do
      Buffer.add_char bin
        (Char.chr
           (Int32.to_int
              (Int32.logand
                 (Int32.shift_right_logical bits (8 * i)) 0xffl)))
    done
  in
  let u32 buf v =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  List.iter (fun ((x, y, z), _) -> f32 x; f32 z; f32 (-.y)) verts;
  (* the position accessor's min/max must be the vertices actually
     written (a renderer culls and bounds by them, not by the data) *)
  let xs = List.map (fun ((x, _, _), _) -> x) verts in
  let ys = List.map (fun ((_, y, _), _) -> -.y) verts in
  let zs = List.map (fun ((_, _, z), _) -> z) verts in
  let pmin = Printf.sprintf "%.9g,%.9g,%.9g"
      (List.fold_left min infinity xs) (List.fold_left min infinity ys) (List.fold_left min infinity zs) in
  let pmax = Printf.sprintf "%.9g,%.9g,%.9g"
      (List.fold_left max neg_infinity xs) (List.fold_left max neg_infinity ys) (List.fold_left max neg_infinity zs) in
  let bin_s = Buffer.contents bin in
  let name = Filename.chop_suffix path ".glb" in
  let json =
    Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\"},\"scene\":0,\
       \"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"%s\",\"mesh\":0}],\
       \"meshes\":[{\"name\":\"%s\",\"primitives\":[{\"attributes\":\
       {\"POSITION\":0,\"NORMAL\":1,\"TEXCOORD_0\":2},\"indices\":3,\
       \"material\":0}]}],\
       \"materials\":[{\"pbrMetallicRoughness\":\
       {\"baseColorFactor\":[1,1,1,1],\"metallicFactor\":0,\
       \"roughnessFactor\":1},\"doubleSided\":true}],\
       \"accessors\":[\
       {\"bufferView\":0,\"componentType\":5126,\"count\":8,\"type\":\"VEC3\",\
       \"min\":[%s],\"max\":[%s]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":8,\"type\":\"VEC3\"},\
       {\"bufferView\":2,\"componentType\":5126,\"count\":8,\"type\":\"VEC2\"},\
       {\"bufferView\":3,\"componentType\":5125,\"count\":36,\"type\":\"SCALAR\"}],\
       \"bufferViews\":[\
       {\"buffer\":0,\"byteOffset\":0,\"byteLength\":96,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":96,\"byteLength\":96,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":192,\"byteLength\":64,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":256,\"byteLength\":144,\"target\":34963}],\
       \"buffers\":[{\"byteLength\":400}]}"
      name name pmin pmax
  in
  let pad s c =
    let r = String.length s mod 4 in
    if r = 0 then s else s ^ String.make (4 - r) c
  in
  let json = pad json ' ' in
  let oc = open_out_bin path in
  let hdr = Buffer.create 64 in
  let hu32 v =
    for i = 0 to 3 do
      Buffer.add_char hdr (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  Buffer.add_string hdr "glTF"; hu32 2;
  hu32 (12 + 8 + String.length json + 8 + String.length bin_s);
  hu32 (String.length json); Buffer.add_string hdr "JSON";
  output_string oc (Buffer.contents hdr);
  output_string oc json;
  let hdr2 = Buffer.create 8 in
  let hu32' v =
    for i = 0 to 3 do
      Buffer.add_char hdr2 (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  hu32' (String.length bin_s); Buffer.add_string hdr2 "BIN\000";
  output_string oc (Buffer.contents hdr2);
  output_string oc bin_s;
  close_out oc

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.025) (10., 10., 0.05) 0.;
  Hb_geometry.box_scene "wall_left.glb" (2.5, 0., 2.5) (0.15, 5., 5.) 0.;
  Hb_geometry.box_scene "wall_back.glb" (0., 2.5, 2.5) (5., 0.15, 5.) 0.;
  (* bevy-logo Rectangle 2x0.5 at bevy (-2.2,0.5,1) rot_y pi/8:
     humanoc centre (-2.2,-1,0.5), width axis (cos,sin,0) of
     pi/8, height axis +Z, closed UV plate (above) *)
  let c = cos (acos (-1.) /. 8.) and s = sin (acos (-1.) /. 8.) in
  write_plate "logo_plate.glb" (-2.2, -1., 0.5) (c, s, 0.) (0., 0., 1.)
    1. 0.25 0.02;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  Hb_geometry.sphere_scene "sphere.glb" (1.5, -1.5, 1.) 0.5 24 16;
  (* marker spheres at light positions (lights offset 0.2 toward
     camera in lighting.humanoc so markers do not occlude);
     green spot marker is upstream Capsule3d(0.1, 0.125) along
     the spot direction: ellipsoid radii (0.1,0.1,0.1625) *)
  Hb_geometry.sphere_scene "marker_red.glb" (1., 0., 2.) 0.1 16 12;
  Hb_geometry.ellipsoid_scene "marker_green.glb" (-1., 0., 2.)
    (0.1, 0.1, 0.1625) 16 12;
  Hb_geometry.sphere_scene "marker_blue.glb" (0., 0., 4.) 0.1 16 12;
  fetch_logo ();
  print_endline "lighting: 9 glb parts + logo texture written"
