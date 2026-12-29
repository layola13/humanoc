(* Generator for examples/depth_of_field: Bevy examples/3d/
   depth_of_field.rs semantic copy (MIT/Apache-2.0 bevy).
   Upstream: DepthOfFieldExample.glb scene (circuit board with
   lightmap) under Camera3d at (0,4.5,8.25) -> origin,
   TonyMcMapface tonemapping + Bloom::NATURAL, DepthOfField
   default Bokeh mode, focal_distance 7 m, aperture f/0.125
   (1/8, deliberately unrealistic), max_depth 14; ArrowUp/Down
   focal distance, ArrowLeft/Right f-number, Space cycles
   Bokeh/Gaussian/Off, help text UI; tweak_scene enables
   directional-light shadows and a CircuitBoard lightmap
   (exposure 10000). Bevy Y-up (x,y,z) -> humanoc Z-up
   (x,-z,y): camera (0,-8.25,4.5) -> origin, fov 45 (Bevy
   PerspectiveProjection default). The board is rebuilt
   procedurally with components staged near/mid/far along the
   view axis and neon LEDs at both depth extremes, so the
   focal plane (~7 m, near board edge) reads sharp against
   the blurred far rows. Blur is wired for real via the
   .humanoc aperture=/focus= knobs -> bob camera(aperture=,
   focus=) thin-lens DoF; conversion + residual blocked
   items are registered in depth_of_field.humanoc.
   Run: (cd examples/depth_of_field && ocaml gen.ml)
   Parts are GLB (AGENTS.md default) via tools/glb.ml; each part
   is a single connected component (verify rejects multi). *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

let write_mesh path verts faces =
  let nv = Array.length verts in
  let normals = Array.make nv (0., 0., 0.) in
  List.iter
    (fun (a, b, c) ->
      let n = cross (sub verts.(b) verts.(a)) (sub verts.(c) verts.(a)) in
      List.iter
        (fun i ->
          let x, y, z = normals.(i) in
          let nx, ny, nz = n in
          normals.(i) <- (x +. nx, y +. ny, z +. nz))
        [ a; b; c ])
    faces;
  let vertices =
    Array.to_list
      (Array.mapi
         (fun i p ->
           let x, y, z = normals.(i) in
           let l = sqrt ((x *. x) +. (y *. y) +. (z *. z)) in
           let l = if l < 1e-12 then 1. else l in
           (p, (x /. l, y /. l, z /. l)))
         verts)
  in
  Glb.write path vertices faces

let grid rows segs point flip =
  let verts = ref [] in
  for j = 0 to rows - 1 do
    for i = 0 to segs - 1 do
      verts := point j i :: !verts
    done
  done;
  let verts = Array.of_list (List.rev !verts) in
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rows - 2 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      if flip then faces := (a, c, b) :: (a, d, c) :: !faces
      else faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (verts, List.rev !faces)

(* Ellipsoid, winding for positive volume (contact_shadows). *)
let ellipsoid cx cy cz rx ry rz segs rings =
  grid (rings + 1) segs
    (fun j i ->
      let phi = pi *. float_of_int j /. float_of_int rings in
      let th = 2. *. pi *. float_of_int i /. float_of_int (segs - 1) in
      ( cx +. (rx *. sin phi *. sin th),
        cy +. (ry *. sin phi *. cos th),
        cz +. (rz *. cos phi) ))
    true

(* Lathe (radius,z) profile around Z at (cx,cy), bottom->top:
   capacitors, LED domes' bases, knob. *)
let lathe cx cy profile segs =
  let prof = Array.of_list profile in
  grid (Array.length prof) segs
    (fun j i ->
      let r, z = prof.(j) in
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      (cx +. (r *. cos th), cy +. (r *. sin th), z))
    true

(* Deterministic LCG so the board layout is stable. *)
let seed = ref 123456789

let rand () =
  seed := ((!seed * 1103515245) + 12345) land 0x3fffffff;
  float_of_int !seed /. float_of_int 0x3fffffff

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let parts = ref [] in
  let counter = ref 0 in
  let add name preset colour write_fn =
    incr counter;
    let file = Printf.sprintf "%s%02d.glb" name !counter in
    write_fn (dir ^ "/" ^ file);
    parts :=
      Printf.sprintf "part=%s%02d:%s:%s:%s\n" name !counter file preset colour
      :: !parts
  in
  let box name preset colour centre size rot =
    add name preset colour (fun p -> Glb.write_box p centre size rot)
  in
  let mesh name preset colour m =
    add name preset colour (fun p ->
        let verts, faces = m in
        write_mesh p verts faces)
  in
  (* table + circuit board (top face z=0) *)
  box "table" "matte" "0.16,0.15,0.14" (0., 0.2, -0.55) (11., 8.5, 0.9) 0.;
  box "board" "plastic" "0.04,0.32,0.16" (0., 0., -0.06) (6.8, 5.2, 0.12) 0.;
  (* pale silkscreen / trace strips lying on the board *)
  for i = 0 to 11 do
    let y = -2.3 +. (0.42 *. float_of_int i) in
    box "trace" "matte" "0.55,0.75,0.45"
      (-1.6 +. (2.6 *. rand ()), y, 0.006)
      (1.2 +. (2.4 *. rand ()), 0.045, 0.012) 0.
  done;
  (* component rows staged along depth: near row y~-2.1 (well
     inside the 7 m focal distance), mid rows around the focal
     plane, far row y~2.3 (beyond it). Kinds cycle chip / cap /
     resistor / LED so every depth has sharp-edged and glowing
     subjects, as upstream's bokeh highlights need. *)
  let rows = [ -2.15; -1.45; -0.75; -0.05; 0.65; 1.35; 2.05 ] in
  List.iteri
    (fun ri y ->
      for ci = 0 to 6 do
        let x = -2.85 +. (0.95 *. float_of_int ci) +. (0.22 *. (rand () -. 0.5)) in
        let yy = y +. (0.18 *. (rand () -. 0.5)) in
        match (ri + ci) mod 4 with
        | 0 ->
            (* IC chip *)
            box "chip" "plastic" "0.08,0.08,0.09" (x, yy, 0.09)
              (0.62, 0.34, 0.18) (if rand () < 0.5 then 0. else 90.)
        | 1 ->
            (* electrolytic capacitor *)
            let h = 0.42 +. (0.3 *. rand ()) in
            mesh "cap" "plastic"
              (if ci mod 2 = 0 then "0.10,0.16,0.55" else "0.45,0.08,0.10")
              (lathe x yy
                 [ (0.0, 0.0); (0.16, 0.0); (0.17, 0.05); (0.17, h -. 0.04);
                   (0.14, h); (0.0, h) ]
                 36)
        | 2 ->
            (* resistor / ceramic block *)
            box "res" "ceramic" "0.76,0.62,0.38" (x, yy, 0.07)
              (0.5, 0.16, 0.14) (30. *. (rand () -. 0.5))
        | _ ->
            (* glowing LED dome: bokeh highlight subject *)
            let colour =
              match ci mod 3 with
              | 0 -> "1,0.25,0.12"
              | 1 -> "0.25,0.9,0.35"
              | _ -> "0.3,0.55,1"
            in
            mesh "led" "neon" colour
              (ellipsoid x yy 0.10 0.13 0.13 0.17 32 22)
      done)
    rows;
  (* hero chip + heatsink near the focal plane, board centre *)
  box "hero" "plastic" "0.10,0.10,0.11" (0., 0.1, 0.14) (1.5, 1.5, 0.28) 0.;
  for i = 0 to 5 do
    box "fin" "aluminum" "0.62,0.64,0.67"
      (-0.55 +. (0.22 *. float_of_int i), 0.1, 0.52) (0.07, 1.3, 0.5) 0.
  done;
  (* tall far-corner transformer + near-corner knob: the two
     depth extremes that upstream blur hits hardest *)
  box "xfmr" "plastic" "0.85,0.55,0.10" (-2.7, 2.15, 0.45) (0.8, 0.8, 0.9) 15.;
  mesh "knob" "rubber" "0.12,0.12,0.13"
    (lathe 2.75 (-2.1)
       [ (0.0, 0.0); (0.30, 0.0); (0.33, 0.08); (0.33, 0.42); (0.26, 0.52);
         (0.0, 0.52) ]
       48);
  let oc = open_out (dir ^ "/depth_of_field.humanoc") in
  output_string oc
    "# Bevy examples/3d/depth_of_field.rs semantic copy\n\
     # (MIT/Apache-2.0 bevy): DepthOfFieldExample.glb circuit-\n\
     # board scene, camera bevy (0,4.5,8.25)->origin fov 45,\n\
     # TonyMcMapface + Bloom::NATURAL, DepthOfField Bokeh by\n\
     # default, focal_distance 7 m, aperture f/0.125, max_depth\n\
     # 14; directional shadows on, CircuitBoard lightmap\n\
     # exposure 10000. Bevy Y-up -> humanoc Z-up (x,-z,y):\n\
     # camera (0,-8.25,4.5)->origin. Board rebuilt procedurally:\n\
     # chip/cap/resistor/LED rows staged near (y~-2.1) to far\n\
     # (y~2.1) across the focal plane, hero chip+heatsink at\n\
     # centre, transformer/knob at the depth extremes.\n\
     # DepthOfField wired via aperture=/focus= knobs -> bob\n\
     # camera(aperture=, focus=) thin-lens DoF (project_knobs).\n\
     # Conversion: focus = focal_distance = 7 m verbatim.\n\
     # bob aperture is a lens diameter in metres, bevy gives\n\
     # an f-number: D = f/N. f from bevy default sensor\n\
     # height 18.66 mm + fov 45 deg: f = 9.33/tan(22.5 deg)\n\
     # = 22.5 mm, so D = 22.5/0.125 = 180 mm -> aperture=0.18\n\
     # (deliberately unrealistic upstream, kept 1:1; probe\n\
     # spp16 board-crop mean |grad| far third 9.54 -> 9.38\n\
     # -> 8.96 for aperture 0/0.09/0.18, near third flat\n\
     # 11.35/11.30/11.33: far blurs, focal plane sharp).\n\
     # Residual blocked / approximations:\n\
     # - Bokeh vs Gaussian mode, max_circle_of_confusion_\n\
     #   diameter cap (64 px) and max_depth 14 have no bob\n\
     #   knob: bob's own thin-lens kernel stands in, so blur\n\
     #   amount is calibrated by the D=f/N conversion above,\n\
     #   not pixel-identical to bevy's post-process CoC.\n\
     # - --fast draws no lens blur (bob warning, fail-closed\n\
     #   in humanoc verify): this example must render without\n\
     #   --fast, unlike the other examples; full path tracing\n\
     #   at --spp 2 + denoise keeps 150 frames tractable\n\
     #   (spp16 probe frames took ~45 s each under load).\n\
     # - DepthOfFieldExample.glb + CircuitBoardLightmap.hdr:\n\
     #   glTF/lightmap blocked, board approximated; shadow-\n\
     #   casting is bob path tracing's own.\n\
     # - TonyMcMapface tonemapping + HDR: blocked; Bloom::\n\
     #   NATURAL wired as bloom=0.15 (bob render(bloom=), own\n\
     #   blur/threshold), LED domes use the neon preset.\n\
     # - Arrow/Space focus+mode keys, help text UI: interactive/\n\
     #   UI, blocked/excluded; default Bokeh settings above are\n\
     #   the registered state.\n\
     # Regenerate: (cd examples/depth_of_field && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/depth_of_field/depth_of_field.humanoc \\\n\
     #     --out build/examples/depth_of_field --spp 2 --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render depth_of_field.gif\n\
     schema=humanoc-project/1\n\
     character_id=12\n\
     topology=bevy-depth-of-field/1\n\
     params_hash=depth_of_field\n\
     rig=none\n\
     camera=0,-8.25,4.5:0,0,0:45\n\
     light=sun:0.35,0.45,-1:1,0.98,0.94:2.4\n\
     light=area:-3.5,-5,5:0,0,0:0.9,0.95,1:420:6,3.5\n\
     bloom=0.15\n\
     aperture=0.18\n\
     focus=7\n";
  List.iter (output_string oc) (List.rev !parts);
  close_out oc;
  Printf.printf "depth_of_field: board (%d parts) + depth_of_field.humanoc written\n"
    !counter
