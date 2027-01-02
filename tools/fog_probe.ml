(* fog_probe.ml -- pixel probe of bob fog(amount=, height=) against
   Bevy DistanceFog falloff curves (docs/FOG_CALIBRATION.md).

   Scene: black panel (left) + white panel (right) at distance D,
   scaled with D so both fill the same pixels at every distance.
   Contrast transmittance T = (W-B)/(W0-B0) in linearised pixels
   (amount=0 baseline at the same D) cancels the fog inscatter
   term and the panel lighting; Bevy intensity = 1 - T.  The black
   panel alone reads the inscattered fog colour/level.

   OCaml glue only (AGENTS.md): drives the real bob binary, reads
   pixels via ffmpeg PNG->PPM.  Usage:
     ocaml tools/fog_probe.ml [bob-path] [out-dir]
   Prints CSV rows: variant,amount,distance,black_rgb,white_rgb
   (linearised 0..1 means over the panel centres). *)

let bob = if Array.length Sys.argv > 1 then Sys.argv.(1) else "build/bob"
let outdir = if Array.length Sys.argv > 2 then Sys.argv.(2) else "/tmp/fog_probe"

let run cmd =
  let code = Sys.command cmd in
  if code <> 0 then failwith (Printf.sprintf "command failed (%d): %s" code cmd)

let write_file path text =
  let oc = open_out path in
  output_string oc text;
  close_out oc

(* One probe scene. [world] is the world() line, [fog] the fog line
   ("" for none), panels at distance [d]. *)
let scene ~world ~fog ~d =
  let w = 0.35 *. d and cx = 0.185 *. d in
  Printf.sprintf
    "%s\n\
     light(\"sun\", dir=(0,0.3,-1), color=(1,1,1), power=3)\n\
     black = box(%g,0.2,%g, at=(%g,%g,2)) | mat(color=(0,0,0), roughness=1)\n\
     white = box(%g,0.2,%g, at=(%g,%g,2)) | mat(color=(1,1,1), roughness=1)\n\
     %s\n\
     camera((0,0,2),(0,%g,2), fov=45)\n\
     render(size=(256,144), spp=16, ground=false, exposure=0, tonemap=none, bloom=0)\n"
    world w w (-.cx) d w w cx d fog d

(* Read a P6 PPM, return linearised mean RGB over a pixel rect. *)
let ppm_mean path x0 x1 y0 y1 =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let data = Bytes.create n in
  really_input ic data 0 n;
  close_in ic;
  (* header: P6 <w> <h> <max> single whitespace *)
  let pos = ref 0 in
  let token () =
    while !pos < n && (Bytes.get data !pos = ' ' || Bytes.get data !pos = '\n'
                       || Bytes.get data !pos = '\t' || Bytes.get data !pos = '\r')
    do incr pos done;
    let start = !pos in
    while !pos < n && Bytes.get data !pos > ' ' do incr pos done;
    Bytes.sub_string data start (!pos - start)
  in
  let magic = token () in
  if magic <> "P6" then failwith ("not P6: " ^ path);
  let w = int_of_string (token ()) in
  let _h = int_of_string (token ()) in
  let _max = int_of_string (token ()) in
  incr pos;
  let lin v = (float_of_int v /. 255.) ** 2.2 in
  let sr = ref 0. and sg = ref 0. and sb = ref 0. and cnt = ref 0 in
  for y = y0 to y1 do
    for x = x0 to x1 do
      let i = !pos + (y * w + x) * 3 in
      sr := !sr +. lin (Char.code (Bytes.get data i));
      sg := !sg +. lin (Char.code (Bytes.get data (i + 1)));
      sb := !sb +. lin (Char.code (Bytes.get data (i + 2)));
      incr cnt
    done
  done;
  let c = float_of_int !cnt in
  (!sr /. c, !sg /. c, !sb /. c)

let probe name ~world ~fog ~amount ~d =
  let base = Filename.concat outdir name in
  write_file (base ^ ".pipe") (scene ~world ~fog ~d);
  run (Printf.sprintf "%s eval --strict --fast --render %s.png %s.pipe >/dev/null 2>&1"
         bob base base);
  run (Printf.sprintf "ffmpeg -v error -i %s.png %s.ppm -y" base base);
  (* panel centres: black x in [40,90], white x in [166,216], y mid *)
  let br, bg, bb = ppm_mean (base ^ ".ppm") 40 90 57 87 in
  let wr, wg, wb = ppm_mean (base ^ ".ppm") 166 216 57 87 in
  Printf.printf "%s,%.4f,%.1f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f\n%!"
    name amount d br bg bb wr wg wb

let mode = if Array.length Sys.argv > 3 then Sys.argv.(3) else "all"

let () =
  run (Printf.sprintf "mkdir -p %s" outdir);
  Printf.printf "variant,amount,distance,black_r,black_g,black_b,white_r,white_g,white_b\n%!";
  let world = "world(color=(0.5,0.5,0.5), strength=1)" in
  if mode = "color" then begin
    (* background/ambient compensation: world colour = Bevy fog
       colour, swept strength; d=40 amount=0.08 is ~fully fogged
       (T~0.04) so black reads the inscatter asymptote *)
    List.iter
      (fun (name, w) ->
        List.iter
          (fun d ->
            probe (Printf.sprintf "%s_d%g" name d) ~world:w
              ~fog:"fog(amount=0.08)" ~amount:0.08 ~d)
          [ 10.; 40. ])
      [ ("bg_gray25_s01", "world(color=(0.25,0.25,0.25), strength=0.1)");
        ("bg_gray25_s03", "world(color=(0.25,0.25,0.25), strength=0.3)");
        ("bg_gray25_s1", "world(color=(0.25,0.25,0.25), strength=1)");
        ("bg_atm_s03", "world(color=(0.35,0.48,0.66), strength=0.3)");
        ("bg_atm_s06", "world(color=(0.35,0.48,0.66), strength=0.6)");
        ("bg_atm_s1", "world(color=(0.35,0.48,0.66), strength=1)");
        ("bg_default", "") ];
    exit 0
  end;
  (* amount x distance grid, no height ceiling *)
  List.iter
    (fun amount ->
      List.iter
        (fun d ->
          let fog =
            if amount = 0. then "" else Printf.sprintf "fog(amount=%g)" amount
          in
          probe (Printf.sprintf "grid_a%g_d%g" amount d)
            ~world ~fog ~amount ~d)
        [ 5.; 10.; 20.; 40. ])
    [ 0.; 0.01; 0.02; 0.04; 0.08; 0.16; 0.2 ];
  (* height ceiling: ray at z=2, ceilings below/above it *)
  List.iter
    (fun h ->
      probe (Printf.sprintf "height_%g" h) ~world
        ~fog:(Printf.sprintf "fog(amount=0.08, height=%g)" h)
        ~amount:0.08 ~d:10.)
    [ 0.5; 1.; 1.4; 3.; 10. ];
  (* colour response: world/ambient colour compensation attempts *)
  let colour_cases =
    [ ("world_red", "world(color=(1,0.1,0.1), strength=1)", "fog(amount=0.08)");
      ("world_blue", "world(color=(0.1,0.2,1), strength=1)", "fog(amount=0.08)");
      ("world_dark", "world(color=(0.05,0.05,0.05), strength=1)", "fog(amount=0.08)");
      ("world_fogcolor_red",
       "world(color=(0.5,0.5,0.5), strength=1, fog=0.08, fog_color=(1,0,0))", "");
      ("world_fogcolor_red_plus_fog",
       "world(color=(0.5,0.5,0.5), strength=1, fog=0.08, fog_color=(1,0,0))",
       "fog(amount=0.08)");
      ("world_fog_only",
       "world(color=(0.5,0.5,0.5), strength=1, fog=0.08)", "") ]
  in
  List.iter
    (fun (name, w, fog) -> probe name ~world:w ~fog ~amount:0.08 ~d:10.)
    colour_cases
