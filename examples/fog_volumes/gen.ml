(* Generator for examples/fog_volumes: Bevy examples/3d/
   fog_volumes.rs semantic copy (MIT/Apache-2.0 bevy).
   Upstream: a FogVolume with the voxelised Stanford bunny
   density texture (volumes/bunny.ktx2) in a unit cube at
   bevy (0,0.5,0), density_factor 1, scattering 1, lit by
   a directional light at (1,1,-0.3) -> (0,0.5,0),
   illuminance 32000, plus VolumetricLight; camera
   (-0.75,1,2) -> origin, Hdr, VolumetricFog step_count
   64, ambient_intensity 0, GlobalAmbientLight::NONE;
   camera rotates 0.01 rad/frame.
   Line2 residual 2026-12-31: TRUE density. The upstream
   bunny.ktx2 (64^3 R32F, binary 0/1 density, 53970
   occupied voxels, pinned size+md5 fetch, never
   committed; ktx2 is gitignored) is decoded here -- the
   scrolling_fog fog_noise.ktx2 precedent. The binary
   field is box-blurred ([1,2,1]/4 separable, 2 passes)
   and its iso-0.5 surface extracted with naive surface
   nets (shared vertices, gradient normals), so the
   bunny silhouette/ears/haunches are the real Stanford
   voxel shape, replacing the procedural ellipsoid proxy
   (89, capped). Internal brightness variation upstream
   is path-length through the binary volume; here SSS
   (subsurface=1, sss_radius=0.16) + real bob fog carry
   that read -- raymarch/FogVolume separation stay
   blocked, registered in fog_volumes.humanoc, not faked.
   Voxel (i,j,k) -> bevy ((i+.5)/64-.5, (j+.5)/64,
   (k+.5)/64-.5) (unit cube centred (0,0.5,0)); bevy
   y-up -> scene z-up (x,y,z)->(x,-z,y). A finite black
   backdrop plane behind the bunny caps the global bob
   fog path so the background stays black.
   Run: (cd examples/fog_volumes && ocaml gen.ml)
   Parts are GLB (AGENTS.md default) via tools/glb.ml. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/glb.ml";;
#use "../../tools/bevy_asset.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

(* Padded sample grid: index 0..65, voxel i at sample i+1,
   zero padding so the iso surface closes at the cube. *)
let n = 66
let idx i j k = ((k * n) + j) * n + i

let load_density () =
  Bevy_asset.fetch "assets/volumes"
    [ ("bunny.ktx2", 1048776,
       "9309ec3287d07e48c0e61a79eaaaa545") ];
  let ic = open_in_bin (path "bunny.ktx2") in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic;
  if String.length s <> 1048776 then
    failwith "fog_volumes: bunny.ktx2 size mismatch";
  let u32 i =
    Char.code s.[i]
    lor (Char.code s.[i + 1] lsl 8)
    lor (Char.code s.[i + 2] lsl 16)
    lor (Char.code s.[i + 3] lsl 24)
  in
  (* KTX2: vkFormat 100 = R32_SFLOAT, 64^3, no
     supercompression, level 0 at offset 200. *)
  if u32 12 <> 100 || u32 20 <> 64 || u32 24 <> 64
     || u32 28 <> 64 || u32 44 <> 0 || u32 80 <> 200 then
    failwith "fog_volumes: bunny.ktx2 header mismatch";
  let f = Array.make (n * n * n) 0. in
  let occupied = ref 0 in
  for k = 0 to 63 do
    for j = 0 to 63 do
      for i = 0 to 63 do
        let d =
          Int32.float_of_bits
            (Int32.of_int
               (u32 (200 + (((k * 64) + j) * 64 + i) * 4)))
        in
        if d > 0.5 then incr occupied;
        f.(idx (i + 1) (j + 1) (k + 1)) <- d
      done
    done
  done;
  if !occupied <> 53970 then
    failwith
      (Printf.sprintf
         "fog_volumes: occupied voxels %d <> 53970"
         !occupied);
  f

(* Separable [1,2,1]/4 blur, [passes] times per axis. *)
let blur f passes =
  let cur = ref f in
  for _ = 1 to passes do
    for axis = 0 to 2 do
      let src = !cur in
      let dst = Array.copy src in
      let at i j k =
        if i < 0 || j < 0 || k < 0 || i >= n || j >= n
           || k >= n
        then 0.
        else src.(idx i j k)
      in
      for k = 0 to n - 1 do
        for j = 0 to n - 1 do
          for i = 0 to n - 1 do
            let (di, dj, dk) =
              match axis with
              | 0 -> (1, 0, 0)
              | 1 -> (0, 1, 0)
              | _ -> (0, 0, 1)
            in
            dst.(idx i j k) <-
              (at (i - di) (j - dj) (k - dk)
               +. (2. *. at i j k)
               +. at (i + di) (j + dj) (k + dk))
              /. 4.
          done
        done
      done;
      cur := dst
    done
  done;
  !cur

(* Trilinear field sample at fractional sample coords. *)
let sample f x y z =
  let clamp v = max 0. (min (float (n - 1)) v) in
  let x = clamp x and y = clamp y and z = clamp z in
  let x0 = int_of_float x and y0 = int_of_float y
  and z0 = int_of_float z in
  let x1 = min (n - 1) (x0 + 1)
  and y1 = min (n - 1) (y0 + 1)
  and z1 = min (n - 1) (z0 + 1) in
  let fx = x -. float x0 and fy = y -. float y0
  and fz = z -. float z0 in
  let g i j k = f.(idx i j k) in
  let lerp a b t = a +. ((b -. a) *. t) in
  lerp
    (lerp (lerp (g x0 y0 z0) (g x1 y0 z0) fx)
       (lerp (g x0 y1 z0) (g x1 y1 z0) fx) fy)
    (lerp (lerp (g x0 y0 z1) (g x1 y0 z1) fx)
       (lerp (g x0 y1 z1) (g x1 y1 z1) fx) fy)
    fz

(* Sample coords -> scene (z-up) position. *)
let to_scene (sx, sy, sz) =
  let bx = ((sx -. 0.5) /. 64.) -. 0.5 in
  let by = (sy -. 0.5) /. 64. in
  let bz = ((sz -. 0.5) /. 64.) -. 0.5 in
  (bx, -.bz, by)

let normal_at f (sx, sy, sz) =
  let e = 0.75 in
  let gx =
    sample f (sx +. e) sy sz -. sample f (sx -. e) sy sz
  in
  let gy =
    sample f sx (sy +. e) sz -. sample f sx (sy -. e) sz
  in
  let gz =
    sample f sx sy (sz +. e) -. sample f sx sy (sz -. e)
  in
  (* outward = -gradient; bevy (gx,gy,gz) -> scene
     (gx,-gz,gy), negated *)
  let (nx, ny, nz) = (-.gx, gz, -.gy) in
  let l = sqrt ((nx *. nx) +. (ny *. ny) +. (nz *. nz)) in
  if l < 1e-9 then (0., 0., 1.)
  else (nx /. l, ny /. l, nz /. l)

(* Naive surface nets at iso 0.5. *)
let surface_nets f =
  let iso = 0.5 in
  let inside i j k = f.(idx i j k) > iso in
  let cell_v = Array.make (n * n * n) (-1) in
  let verts = ref [] in
  let nverts = ref 0 in
  let corners =
    [ (0, 0, 0); (1, 0, 0); (0, 1, 0); (1, 1, 0);
      (0, 0, 1); (1, 0, 1); (0, 1, 1); (1, 1, 1) ]
  in
  let edges =
    [ (0, 1); (2, 3); (4, 5); (6, 7); (0, 2); (1, 3);
      (4, 6); (5, 7); (0, 4); (1, 5); (2, 6); (3, 7) ]
  in
  for k = 0 to n - 2 do
    for j = 0 to n - 2 do
      for i = 0 to n - 2 do
        let vals =
          List.map
            (fun (di, dj, dk) ->
               f.(idx (i + di) (j + dj) (k + dk)))
            corners
        in
        let any_in = List.exists (fun v -> v > iso) vals in
        let any_out =
          List.exists (fun v -> v <= iso) vals
        in
        if any_in && any_out then begin
          let sum = ref (0., 0., 0.) and cnt = ref 0 in
          List.iter
            (fun (a, b) ->
               let va = List.nth vals a
               and vb = List.nth vals b in
               if (va > iso) <> (vb > iso) then begin
                 let t = (iso -. va) /. (vb -. va) in
                 let (ax, ay, az) = List.nth corners a in
                 let (bx, by, bz) = List.nth corners b in
                 let (sx, sy, sz) = !sum in
                 sum :=
                   ( sx +. float i +. float ax
                     +. (t *. float (bx - ax)),
                     sy +. float j +. float ay
                     +. (t *. float (by - ay)),
                     sz +. float k +. float az
                     +. (t *. float (bz - az)) );
                 incr cnt
               end)
            edges;
          let (sx, sy, sz) = !sum in
          let c = float !cnt in
          let p = (sx /. c, sy /. c, sz /. c) in
          cell_v.(idx i j k) <- !nverts;
          incr nverts;
          verts := (p, to_scene p, normal_at f p) :: !verts
        end
      done
    done
  done;
  (* cell_v holds assignment order; rev puts the first
     assigned vertex at index 0, so indices already match. *)
  let verts = Array.of_list (List.rev !verts) in
  let tris = ref [] in
  let quad a b c d =
    let (_, pa, na) = verts.(a)
    and (_, pb, _) = verts.(b) in
    let (_, pc, _) = verts.(c) in
    let (ax, ay, az) = pa and (bx, by, bz) = pb in
    let (cx, cy, cz) = pc in
    let ux, uy, uz = (bx -. ax, by -. ay, bz -. az) in
    let vx, vy, vz = (cx -. ax, cy -. ay, cz -. az) in
    let (nx, ny, nz) = na in
    let dot =
      (((uy *. vz) -. (uz *. vy)) *. nx)
      +. (((uz *. vx) -. (ux *. vz)) *. ny)
      +. (((ux *. vy) -. (uy *. vx)) *. nz)
    in
    if dot >= 0. then
      tris := (a, b, c) :: (a, c, d) :: !tris
    else tris := (a, c, b) :: (a, d, c) :: !tris
  in
  let cell i j k =
    if i < 0 || j < 0 || k < 0 || i > n - 2 || j > n - 2
       || k > n - 2
    then -1
    else cell_v.(idx i j k)
  in
  for k = 0 to n - 1 do
    for j = 0 to n - 1 do
      for i = 0 to n - 1 do
        if i < n - 1 && inside i j k <> inside (i + 1) j k
        then begin
          let a = cell i (j - 1) (k - 1)
          and b = cell i j (k - 1) in
          let c = cell i j k and d = cell i (j - 1) k in
          if a >= 0 && b >= 0 && c >= 0 && d >= 0 then
            quad a b c d
        end;
        if j < n - 1 && inside i j k <> inside i (j + 1) k
        then begin
          let a = cell (i - 1) j (k - 1)
          and b = cell i j (k - 1) in
          let c = cell i j k and d = cell (i - 1) j k in
          if a >= 0 && b >= 0 && c >= 0 && d >= 0 then
            quad a b c d
        end;
        if k < n - 1 && inside i j k <> inside i j (k + 1)
        then begin
          let a = cell (i - 1) (j - 1) k
          and b = cell i (j - 1) k in
          let c = cell i j k and d = cell (i - 1) j k in
          if a >= 0 && b >= 0 && c >= 0 && d >= 0 then
            quad a b c d
        end
      done
    done
  done;
  (verts, !tris)

let () =
  let f = blur (load_density ()) 2 in
  let (verts, tris) = surface_nets f in
  let glb_verts =
    Array.to_list
      (Array.map (fun (_, p, nrm) -> (p, nrm)) verts)
  in
  Glb.write (path "bunny.glb") glb_verts tris;
  (* finite black backdrop plane behind the bunny, rotated
     to face the camera: caps the global bob fog path so
     the background stays black like the original clear
     colour *)
  Hb_geometry.box_scene (path "backdrop.glb")
    (-0.64, 2.6, 0.5) (11., 0.3, 8.) (-20.);
  Printf.printf
    "fog_volumes: true bunny.ktx2 iso surface %d verts \
     %d tris + backdrop\n"
    (Array.length verts) (List.length tris)
