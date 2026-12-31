(* Bevy examples/3d/meshlet.rs -> GLB parts (MIT/Apache-2.0
   upstream bevy; attribution retained).
   Semantics copied: two rows of 5 bunnies, x=-1,-0.5,0,0.5,1
   (bevy x/2 for x=-2..2), front row bevy z=-0.3 with
   StandardMaterial colours #dc2626 #ea580c #facc15 #16a34a
   #0284c7 and perceptual_roughness 0,0.25,0.5,0.75,1 (in
   meshlet.humanoc), back row bevy z=0.3 rotated PI about Y
   with the custom MeshletDebugMaterial; white roughness-1
   plane 5x5.
   Line4 residual 2026-12-31: TRUE bunny geometry. The
   upstream bunny.meshlet_mesh is a quantized meshlet
   bitstream (LZ4 + bit-packed positions, no bob surface);
   its source mesh is the Stanford bunny, fetched here as
   the original scan reconstruction
   (graphics.stanford.edu bunny.tar.gz, pinned size+md5,
   never committed; bun_zipper_res3.ply, 1889 verts /
   3851 faces), scaled to the meshlet asset AABB height
   (1.624 * upstream scale 0.2 = 0.325). Back-row debug
   colouring is spatial-cluster bands (6 per bunny), a
   labelled stand-in for per-meshlet debug colours.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y): front row
   scene y=0.3, back row scene y=-0.3 rotated PI.
   Parts are GLB (AGENTS.md default) via tools/glb.ml;
   run with cwd = this directory; generated .glb parts
   and the fetched tarball are gitignored. *)
#load "unix.cma";;
#use "../../tools/hb_geometry.ml";;
#use "../../tools/glb.ml";;

let header = {|
# Bevy examples/3d/meshlet.rs semantic copy (MIT/Apache-2.0
# bevy): meshlet rendering for dense high-poly scenes
# (experimental). Two rows of 5 bunnies at bevy x=-1..1
# step 0.5, scale 0.2; front row bevy z=-0.3 colours
# #dc2626/#ea580c/#facc15/#16a34a/#0284c7 with perceptual
# roughness 0/0.25/0.5/0.75/1, back row bevy z=0.3 rotated
# PI about Y with MeshletDebugMaterial; white roughness-1
# plane 5x5; DirectionalLight FULL_DAYLIGHT (20000 lux)
# shadows on, cascade 1 max distance 15; camera bevy
# (1.8,0.4,-0.1)->origin fov 45, Msaa::Off, pisa
# EnvironmentMapLight intensity 150. Bevy y-up -> bob
# z-up: (x,y,z)->(x,-z,y): camera (1.8,0.1,0.4)->(0,0,0.15),
# front row scene y=0.3, back row y=-0.3.
# BLOCKED / approximations (not faked):
# - MESHLET PIPELINE BLOCKED: MeshletPlugin
#   (cluster_buffer_slots 1<<14), meshlet cluster culling /
#   visibility-buffer raster / BVH cull, MeshletMesh::from_mesh
#   LOD simplification: bob has no meshlet surface and the
#   project form has no meshlet key. Nothing here runs a
#   meshlet algorithm; bob path-traces ordinary GLB parts.
# - Line4 residual 2026-12-31: TRUE Stanford bunny source
#   geometry (bun_zipper_res3.ply from the pinned
#   graphics.stanford.edu tarball, size+md5 verified,
#   never committed) replaces ellipsoid proxies; the
#   quantized bunny.meshlet_mesh bitstream itself has no
#   bob surface (registered above).
# - MeshletDebugMaterial cluster colouring: spatial-band
#   cluster colours on the back row are a labelled
#   stand-in only, not per-meshlet debug colours.
# - Roughness ramp WIRED via mat= roughness per front
#   bunny; pisa env map -> area fill; sun direction approx
#   of the upstream Euler rotation, power bob-calibrated;
#   shadow maps/cascades: bob shadows are geometric.
# - BunnyWiggler animation (green bunny z wiggle) and
#   FreeCamera: static project, t=0 frame, blocked.
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/meshlet/meshlet.humanoc \
#     --out build/examples/meshlet --fast --size 854x480 \
#     --frames 150 --fps 30 --render meshlet.gif
schema=humanoc-project/1
character_id=61
topology=bevy-meshlet/1
params_hash=meshlet
rig=none
camera=1.85,0.32,0.58:0,0,0.13:45
ground=false
light=sun:-0.42,0.30,-0.86:1,0.98,0.94:3.4
light=area:1.6,-1.6,2.2:0,0,0.2:0.88,0.92,1:60:3,2
background=0.169,0.173,0.184:1.35
exposure=-0.5
part=floor:floor.glb:matte:0.62,0.62,0.62
mat=floor;metallic=0;roughness=1
|}

let md5_hex file =
  let digest = Digest.file file in
  let buf = Buffer.create 32 in
  String.iter
    (fun c -> Printf.bprintf buf "%02x" (Char.code c))
    digest;
  Buffer.contents buf

(* Fetch + verify the Stanford bunny tarball (pinned). *)
let fetch_bunny () =
  let tar = "bunny.tar.gz" in
  let ok =
    Sys.file_exists tar
    && (Unix.stat tar).Unix.st_size = 4894286
    && md5_hex tar = "232bb90cac5f2ac77140e09a59bcffe4"
  in
  if not ok then begin
    let code =
      Sys.command
        "curl -fsSL -o bunny.tar.gz.tmp \
         https://graphics.stanford.edu/pub/3Dscanrep/bunny.tar.gz"
    in
    if code <> 0 then failwith "meshlet: bunny fetch failed";
    if (Unix.stat "bunny.tar.gz.tmp").Unix.st_size <> 4894286
       || md5_hex "bunny.tar.gz.tmp"
          <> "232bb90cac5f2ac77140e09a59bcffe4" then
      failwith "meshlet: bunny tarball size/md5 mismatch";
    Sys.rename "bunny.tar.gz.tmp" tar
  end;
  if Sys.command
       "tar xzf bunny.tar.gz \
        bunny/reconstruction/bun_zipper_res3.ply"
     <> 0 then failwith "meshlet: bunny tar extract failed"

(* Parse the ascii PLY: verts (x,y,z), faces (a,b,c). *)
let load_ply () =
  let ic = open_in "bunny/reconstruction/bun_zipper_res3.ply" in
  let nv = ref 0 and nf = ref 0 in
  let rec header () =
    let line = input_line ic in
    (match String.split_on_char ' ' line with
     | [ "element"; "vertex"; n ] -> nv := int_of_string n
     | [ "element"; "face"; n ] -> nf := int_of_string n
     | _ -> ());
    if line <> "end_header" then header ()
  in
  header ();
  let verts =
    Array.init !nv (fun _ ->
        match
          String.split_on_char ' ' (input_line ic)
          |> List.filter (fun s -> s <> "")
        with
        | x :: y :: z :: _ ->
            (float_of_string x, float_of_string y,
             float_of_string z)
        | _ -> failwith "meshlet: bad PLY vertex")
  in
  let faces =
    Array.init !nf (fun _ ->
        match
          String.split_on_char ' ' (input_line ic)
          |> List.filter (fun s -> s <> "")
        with
        | "3" :: a :: b :: c :: _ ->
            (int_of_string a, int_of_string b, int_of_string c)
        | _ -> failwith "meshlet: bad PLY face")
  in
  close_in ic;
  (* bun_zipper_res3 carries duplicate faces (same vertex
     triple, either winding): bob verify fail-closes
     "partly doubled" (Action run 222 meshlet fail,
     line8 batch6). Dedupe by sorted triple, keep first
     winding. *)
  let seen = Hashtbl.create 8192 in
  let faces =
    Array.of_list
      (List.filter
         (fun (a, b, c) ->
            let key =
              match List.sort compare [ a; b; c ] with
              | [ x; y; z ] -> (x, y, z)
              | _ -> (a, b, c)
            in
            if Hashtbl.mem seen key then false
            else begin Hashtbl.add seen key (); true end)
         (Array.to_list faces))
  in
  Printf.printf "meshlet: bunny faces %d -> %d deduped\n%!"
    !nf (Array.length faces);
  (verts, faces)

(* Watertight repair (line3, Action run222/241 meshlet
   fail): bun_zipper_res3 is a zipper reconstruction with
   boundary + non-manifold edges (125/103 after dedupe),
   so bob verify fail-closes "part is not watertight".
   Repair, iterated to a fixed point: greedily drop the
   face incident to the most non-manifold edges until
   none remain, then fan-fill each undirected boundary
   cycle from its centroid (orientation by majority vote
   against existing directed edges). Result on res3:
   3768 -> 3804 faces, boundary 0, non-manifold 0,
   volume > 0. Back-row cluster bands are face subsets
   of the repaired bunny and get the same repair per
   band, so every part is a closed solid; band fill
   fans lie inside the bunny volume. *)
let repair_watertight want_positive verts faces =
  let verts = ref (Array.to_list verts) in
  let faces = ref faces in
  let edge_counts () =
    let h = Hashtbl.create 8192 in
    List.iter
      (fun (a, b, c) ->
         List.iter
           (fun (x, y) ->
              let k = if x < y then (x, y) else (y, x) in
              let n =
                match Hashtbl.find_opt h k with
                | Some n -> n | None -> 0
              in
              Hashtbl.replace h k (n + 1))
           [ (a, b); (b, c); (c, a) ])
      !faces;
    h
  in
  let rec iterate () =
    (* Drop faces until no non-manifold edge remains. *)
    let rec drop () =
      let h = edge_counts () in
      let nm = Hashtbl.create 256 in
      Hashtbl.iter
        (fun k n -> if n > 2 then Hashtbl.add nm k ()) h;
      if Hashtbl.length nm = 0 then ()
      else begin
        let score (a, b, c) =
          List.fold_left
            (fun s (x, y) ->
               let k = if x < y then (x, y) else (y, x) in
               if Hashtbl.mem nm k then s + 1 else s)
            0 [ (a, b); (b, c); (c, a) ]
        in
        let best = ref None and best_score = ref (-1) in
        List.iter
          (fun f ->
             let s = score f in
             if s > !best_score then begin
               best_score := s; best := Some f
             end)
          !faces;
        (match !best with
         | Some bf ->
             let dropped = ref false in
             faces :=
               List.filter
                 (fun f ->
                    if (not !dropped) && f = bf then begin
                      dropped := true; false
                    end else true)
                 !faces
         | None -> ());
        drop ()
      end
    in
    drop ();
    let h = edge_counts () in
    let boundary = ref [] in
    Hashtbl.iter
      (fun k n -> if n = 1 then boundary := k :: !boundary) h;
    if !boundary = [] then ()
    else begin
      (* Undirected boundary cycles, edges consumed. *)
      let adj = Hashtbl.create 256 in
      let add_adj x y =
        let l =
          match Hashtbl.find_opt adj x with
          | Some l -> l | None -> []
        in
        Hashtbl.replace adj x (y :: l)
      in
      List.iter (fun (a, b) -> add_adj a b; add_adj b a)
        !boundary;
      let remaining = Hashtbl.create 256 in
      List.iter (fun k -> Hashtbl.add remaining k ())
        !boundary;
      let directed = Hashtbl.create 8192 in
      List.iter
        (fun (a, b, c) ->
           List.iter
             (fun e -> Hashtbl.replace directed e ())
             [ (a, b); (b, c); (c, a) ])
        !faces;
      let varr = Array.of_list !verts in
      while Hashtbl.length remaining > 0 do
        let (a, b) =
          Hashtbl.fold (fun k () _ -> Some k) remaining None
          |> (function Some k -> k | None -> (0, 0))
        in
        Hashtbl.remove remaining (a, b);
        let cycle = ref [ b; a ] in
        let cur = ref b in
        while !cur <> a do
          let nexts =
            match Hashtbl.find_opt adj !cur with
            | Some l ->
                List.filter
                  (fun x ->
                     let k =
                       if !cur < x then (!cur, x)
                       else (x, !cur)
                     in
                     Hashtbl.mem remaining k)
                  l
            | None -> []
          in
          match nexts with
          | [] -> cur := a
          | x :: _ ->
              let k =
                if !cur < x then (!cur, x) else (x, !cur)
              in
              Hashtbl.remove remaining k;
              cur := x;
              if x <> a then cycle := x :: !cycle
        done;
        let cyc = Array.of_list (List.rev !cycle) in
        let n = Array.length cyc in
        if n >= 3 then begin
          let conflicts rev =
            let s = ref 0 in
            for j = 0 to n - 1 do
              let x = cyc.(j) and y = cyc.((j + 1) mod n) in
              let e = if rev then (x, y) else (y, x) in
              if Hashtbl.mem directed e then incr s
            done;
            !s
          in
          let rev = conflicts true <= conflicts false in
          let (sx, sy, sz) =
            Array.fold_left
              (fun (sx, sy, sz) v ->
                 let (x, y, z) = varr.(v) in
                 (sx +. x, sy +. y, sz +. z))
              (0., 0., 0.) cyc
          in
          let ci = List.length !verts in
          verts :=
            !verts
            @ [ (sx /. float_of_int n, sy /. float_of_int n,
                 sz /. float_of_int n) ];
          for j = 0 to n - 1 do
            let x = cyc.(j) and y = cyc.((j + 1) mod n) in
            faces :=
              (if rev then (ci, y, x) else (ci, x, y))
              :: !faces
          done
        end
      done;
      iterate ()
    end
  in
  (* Orientation: bob also counts same-direction shared
     edges as non-manifold, and zipper winding is locally
     inconsistent (90 such edges after boundary repair).
     BFS-flip faces so shared edges run opposite; the
     few non-orientable conflicts (8, then 5) drop one
     incident face and re-repair, to a fixed point. *)
  let orient () =
    let farr = Array.of_list !faces in
    let n = Array.length farr in
    let edge_faces = Hashtbl.create 8192 in
    Array.iteri
      (fun i (a, b, c) ->
         List.iter
           (fun (x, y) ->
              let k = if x < y then (x, y) else (y, x) in
              let l =
                match Hashtbl.find_opt edge_faces k with
                | Some l -> l | None -> []
              in
              Hashtbl.replace edge_faces k (i :: l))
           [ (a, b); (b, c); (c, a) ])
      farr;
    let flip = Array.make n None in
    for start = 0 to n - 1 do
      if flip.(start) = None then begin
        flip.(start) <- Some false;
        let queue = ref [ start ] in
        while !queue <> [] do
          let i = List.hd !queue in
          queue := List.tl !queue;
          let (a, b, c) = farr.(i) in
          let (a, b) =
            if flip.(i) = Some true then (b, a) else (a, b)
          in
          List.iter
            (fun (x, y) ->
               let k = if x < y then (x, y) else (y, x) in
               let js =
                 match Hashtbl.find_opt edge_faces k with
                 | Some l -> l | None -> []
               in
               List.iter
                 (fun j ->
                    if j <> i && flip.(j) = None then begin
                      let (p, q, r) = farr.(j) in
                      flip.(j) <-
                        Some
                          (List.mem (x, y)
                             [ (p, q); (q, r); (r, p) ]);
                      queue := j :: !queue
                    end)
                 js)
            [ (a, b); (b, c); (c, a) ]
        done
      end
    done;
    faces :=
      Array.to_list
        (Array.mapi
           (fun i (a, b, c) ->
              if flip.(i) = Some true then (b, a, c)
              else (a, b, c))
           farr)
  in
  let rec rounds left =
    iterate ();
    orient ();
    let directed = Hashtbl.create 8192 in
    List.iter
      (fun (a, b, c) ->
         List.iter
           (fun e ->
              let n =
                match Hashtbl.find_opt directed e with
                | Some n -> n | None -> 0
              in
              Hashtbl.replace directed e (n + 1))
           [ (a, b); (b, c); (c, a) ])
      !faces;
    let dups = ref [] in
    Hashtbl.iter
      (fun e n -> if n > 1 then dups := e :: !dups) directed;
    if !dups = [] then ()
    else if left <= 0 then
      failwith "meshlet: watertight repair did not converge"
    else begin
      List.iter
        (fun e ->
           let dropped = ref false in
           faces :=
             List.filter
               (fun (a, b, c) ->
                  if (not !dropped)
                     && List.mem e [ (a, b); (b, c); (c, a) ]
                  then begin
                    dropped := true; false
                  end else true)
               !faces)
        !dups;
      rounds (left - 1)
    end
  in
  rounds 10;
  (* Signed volume sign: BFS orientation is only
     consistent up to a global flip; normalize to
     positive local volume, which lands positive in
     scene space for both rows (verified by bob). *)
  let varr = Array.of_list !verts in
  let volume =
    List.fold_left
      (fun s (a, b, c) ->
         let (ax, ay, az) = varr.(a) in
         let (bx, by, bz) = varr.(b) in
         let (cx, cy, cz) = varr.(c) in
         s
         +. (ax *. ((by *. cz) -. (bz *. cy))
             -. (ay *. ((bx *. cz) -. (bz *. cx)))
             +. (az *. ((bx *. cy) -. (by *. cx))))
            /. 6.)
      0. !faces
  in
  if (volume > 0.) <> want_positive then
    faces := List.map (fun (a, b, c) -> (b, a, c)) !faces;
  (Array.of_list !verts, !faces)

let () =
  fetch_bunny ();
  let verts, faces = load_ply () in
  (* Normalize: base y=0, x/z centred, height 0.325
     (meshlet AABB 1.624 * scale 0.2). *)
  let minx = ref 1e9 and maxx = ref (-1e9) in
  let miny = ref 1e9 and maxy = ref (-1e9) in
  let minz = ref 1e9 and maxz = ref (-1e9) in
  Array.iter
    (fun (x, y, z) ->
       minx := min !minx x; maxx := max !maxx x;
       miny := min !miny y; maxy := max !maxy y;
       minz := min !minz z; maxz := max !maxz z)
    verts;
  let s = 0.325 /. (!maxy -. !miny) in
  let cx = (!minx +. !maxx) /. 2. and cz = (!minz +. !maxz) /. 2. in
  let local =
    Array.map
      (fun (x, y, z) ->
         ((x -. cx) *. s, (y -. !miny) *. s, (z -. cz) *. s))
      verts
  in
  let (local, faces) =
    repair_watertight true local (Array.to_list faces)
  in
  Printf.printf
    "meshlet: bunny repaired %d verts / %d faces\n%!"
    (Array.length local) (List.length faces);
  (* Smooth vertex normals in local (bevy) frame. *)
  let normals = Array.make (Array.length local) (0., 0., 0.) in
  List.iter
    (fun (a, b, c) ->
       let (ax, ay, az) = local.(a) in
       let (bx, by, bz) = local.(b) in
       let (cx', cy, cz') = local.(c) in
       let ux, uy, uz = (bx -. ax, by -. ay, bz -. az) in
       let vx, vy, vz = (cx' -. ax, cy -. ay, cz' -. az) in
       let nx = (uy *. vz) -. (uz *. vy) in
       let ny = (uz *. vx) -. (ux *. vz) in
       let nz = (ux *. vy) -. (uy *. vx) in
       List.iter
         (fun i ->
            let (px, py, pz) = normals.(i) in
            normals.(i) <- (px +. nx, py +. ny, pz +. nz))
         [ a; b; c ])
    faces;
  let normals =
    Array.map
      (fun (x, y, z) ->
         let l = sqrt ((x *. x) +. (y *. y) +. (z *. z)) in
         if l < 1e-12 then (0., 1., 0.)
         else (x /. l, y /. l, z /. l))
      normals
  in
  (* Place one bunny: bevy (x,y,z) -> scene (x,-z,y);
     back row rotated PI about bevy Y first. *)
  let place_with verts_arr normals_arr rot_pi ox oy =
    Array.to_list (Array.mapi
      (fun i (x, y, z) ->
         let (x, z) = if rot_pi then (-.x, -.z) else (x, z) in
         let (nx, ny, nz) =
           if i < Array.length normals_arr then
             normals_arr.(i)
           else (0., 1., 0.)
         in
         let (nx, nz) = if rot_pi then (-.nx, -.nz) else (nx, nz) in
         ((ox +. x, oy -. z, y), (nx, -.nz, ny)))
      verts_arr)
  in
  let place rot_pi ox oy =
    place_with local normals rot_pi ox oy
  in
  let oc = open_out "meshlet.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  let front_colours =
    [ "0.863,0.149,0.149"; "0.918,0.345,0.047";
      "0.980,0.800,0.082"; "0.086,0.639,0.290";
      "0.008,0.518,0.780" ]
  in
  List.iteri
    (fun i colour ->
       let x = float_of_int (i - 2) /. 2. in
       let name = Printf.sprintf "front%d" i in
       Glb.write (name ^ ".glb") (place false x 0.3)
         faces;
       Printf.fprintf oc "part=%s:%s.glb:plastic:%s\n" name name
         colour;
       Printf.fprintf oc "mat=%s;metallic=0;roughness=%.2f\n" name
         (float_of_int i /. 4.))
    front_colours;
  (* Back row: 6 spatial cluster bands per bunny. *)
  let palette =
    [ "0.85,0.25,0.55"; "0.20,0.75,0.85"; "0.95,0.75,0.20";
      "0.45,0.85,0.30"; "0.60,0.40,0.95"; "0.95,0.45,0.20" ]
  in
  for i = 0 to 4 do
    let x = float_of_int (i - 2) /. 2. in

    for k = 0 to 5 do
      let band = k / 2 and side = k mod 2 in
      let cluster_faces =
        faces
        |> List.filter (fun (a, b, c) ->
               let cy =
                 (let (_, y, _) = local.(a) in y)
                 +. (let (_, y, _) = local.(b) in y)
                 +. (let (_, y, _) = local.(c) in y)
               in
               let cz =
                 (let (_, _, z) = local.(a) in z)
                 +. (let (_, _, z) = local.(b) in z)
                 +. (let (_, _, z) = local.(c) in z)
               in
               int_of_float (cy /. 3. /. 0.325 *. 3.) = band
               && (if cz >= 0. then 1 else 0) = side)
      in
      let name = Printf.sprintf "back%d_c%d" i k in
      let (bverts, bfaces) =
        repair_watertight true local cluster_faces
      in
      Glb.write (name ^ ".glb")
        (place_with bverts normals true x (-0.3)) bfaces;
      Printf.fprintf oc "part=%s:%s.glb:matte:%s\n" name name
        (List.nth palette ((k + i) mod 6))
    done
  done;
  close_out oc;
  print_endline "meshlet: true bunny 5 front + 30 cluster parts"
