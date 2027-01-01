(* Generator for examples/playcanvas_volumetric_fog_local_lights.
   PlayCanvas camera-frame/volumetric-fog-local-lights
   semantic copy (engine MIT; terrain "Terrain Low Poly"
   Sketchfab CC BY 4.0). True asset: upstream terrain.glb
   pinned fetch size+md5, never committed (35 nodes:
   3 Icosphere clouds, 31 Arbol trees, Terreno; 8
   materials, no extensions -- bob loads it whole).
   Equal-length byte patches after md5 verification
   (geometry/materials untouched, deterministic):
   node names "Arbol 2.*" -> "Arbol_2.*" (project form
   rejects spaces in part @node names) and material
   baseColorFactor alpha 0 -> 1 (upstream ignores the
   exported 0 alpha; bob would read it).
   Pillar + omni bulbs are true procedural geometry
   (upstream render box/sphere primitives), not proxies
   for a loadable asset. Scene at 1/100 upstream scale,
   bob z-up (x,-z,y): pillar centre (1.8,-1.1,0.5) size
   (0.1,0.1,1.3); omni bulbs r=0.04 (upstream scale 8)
   at the t=0 drift positions. Cloud clones/animation
   registered residual in the .humanoc header (3 source
   clouds ride inside terrain.glb; 4 of 9 clones are
   part=@node loads in the .humanoc, rest not faked).
   Run: (cd examples/playcanvas_volumetric_fog_local_lights
   && ocaml gen.ml) *)
#load "unix.cma";;
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
      prerr_endline ("playcanvas_volumetric_fog_local_lights gen: " ^ msg);
      exit 1)
    fmt

let md5_hex file =
  let digest = Digest.file file in
  let buf = Buffer.create 32 in
  String.iter (fun c -> Printf.bprintf buf "%02x" (Char.code c)) digest;
  Buffer.contents buf

let matches file size md5 =
  Sys.file_exists file
  && (Unix.stat file).Unix.st_size = size
  && md5_hex file = md5

let fetch url name size md5 =
  if matches name size md5 then
    Printf.printf "vfll: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "vfll: fetching %s\n%!" url;
    let tmp = name ^ ".tmp" in
    let code =
      Sys.command
        (Printf.sprintf "curl -fsSL -o %s %s"
           (Filename.quote tmp) (Filename.quote url))
    in
    if code <> 0 then fail "curl failed (%d) for %s" code url;
    if not (matches tmp size md5) then begin
      let actual_size =
        if Sys.file_exists tmp then (Unix.stat tmp).Unix.st_size else -1
      in
      let actual_md5 =
        if Sys.file_exists tmp then md5_hex tmp else "<missing>"
      in
      (try Sys.remove tmp with _ -> ());
      fail "%s size/md5 mismatch (want %d md5 %s, got %d md5 %s)"
        name size md5 actual_size actual_md5
    end;
    Sys.rename tmp name
  end

let replace_all data needle repl =
  let n = String.length needle and m = String.length data in
  if String.length repl <> n then fail "patch not equal-length: %S" needle;
  let buf = Buffer.create m in
  let count = ref 0 in
  let rec go i =
    if i + n > m then Buffer.add_string buf (String.sub data i (m - i))
    else if String.sub data i n = needle then begin
      Buffer.add_string buf repl;
      incr count;
      go (i + n)
    end else begin
      Buffer.add_char buf data.[i];
      go (i + 1)
    end
  in
  go 0;
  (Buffer.contents buf, !count)

let read_all file =
  let ic = open_in_bin file in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  data

let patch_terrain file =
  let data = read_all file in
  let data, names = replace_all data "Arbol 2" "Arbol_2" in
  let data, alphas =
    replace_all data ",0],\"metallicFactor\"" ",1],\"metallicFactor\""
  in
  if names = 0 && alphas = 0 then
    Printf.printf "vfll: %s already patched\n%!" file
  else begin
    if names <> 14 || alphas <> 8 then
      fail "terrain patch counts drift (names=%d alphas=%d, want 14/8)"
        names alphas;
    let oc = open_out_bin file in
    output_string oc data;
    close_out oc;
    Printf.printf "vfll: patched %d names + %d alphas in %s\n%!"
      names alphas file
  end

let terrain_ready file =
  Sys.file_exists file
  && (Unix.stat file).Unix.st_size = 315176
  && (matches file 315176 "6dc8b7f41c6180e9da151e81cb11c5f9"
      || snd (replace_all (read_all file) "Arbol_2" "Arbol_2") = 14)

let bulb name (cx, cy, cz) =
  let pi = acos (-1.) in
  let nu = 24 and nv = 16 and r = 0.04 in
  let dir i j =
    let th = 2. *. pi *. float_of_int i /. float_of_int nu in
    let ph = pi *. float_of_int j /. float_of_int nv in
    (sin ph *. cos th, sin ph *. sin th, cos ph)
  in
  let verts = ref [] in
  for j = 0 to nv do
    for i = 0 to nu - 1 do
      let (dx, dy, dz) = dir i j in
      verts :=
        ((cx +. r *. dx, cy +. r *. dy, cz +. r *. dz), (dx, dy, dz))
        :: !verts
    done
  done;
  let verts = List.rev !verts in
  let idx i j = (j * nu) + (i mod nu) in
  let tris = ref [] in
  for j = 0 to nv - 1 do
    for i = 0 to nu - 1 do
      tris :=
        (idx i j, idx i (j + 1), idx (i + 1) (j + 1))
        :: (idx i j, idx (i + 1) (j + 1), idx (i + 1) j)
        :: !tris
    done
  done;
  Glb.write name verts !tris

let () =
  if terrain_ready "terrain.glb" then
    Printf.printf "vfll: terrain.glb cached\n%!"
  else
    fetch
      "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/terrain.glb"
      "terrain.glb" 315176 "6dc8b7f41c6180e9da151e81cb11c5f9";
  patch_terrain "terrain.glb";
  Glb.write_box "pillar.glb" (1.8, -1.1, 0.5) (0.1, 0.1, 1.3) 0.;
  (* t=0 omni drift, bob z-up (x,-z,y)/100: orange
     (0,40,195), green (195,65,0), violet (0,40,-195),
     red (-195,15,0) upstream. *)
  bulb "bulb_orange.glb" (0., -1.95, 0.4);
  bulb "bulb_green.glb" (1.95, 0., 0.65);
  bulb "bulb_violet.glb" (0., 1.95, 0.4);
  bulb "bulb_red.glb" (-1.95, 0., 0.15);
  print_endline "playcanvas_volumetric_fog_local_lights gen ok"
