(* calibration_probe.ml -- bob 1.4 re-verification pixel probes for
   the light / bloom / lightmap calibrations (docs/LIGHT_CALIBRATION.md,
   docs/BLOOM_CALIBRATION.md, docs/tracks/line-lightmap.md).
   Fog has its own tool: tools/fog_probe.ml.

   OCaml glue only (AGENTS.md): drives the real bob binary, reads
   pixels via ffmpeg PNG->PPM.  Usage:
     ocaml tools/calibration_probe.ml [bob-path] [out-dir] [mode]
   mode = light | bloom | lightmap | all (default all).
   Prints CSV rows: probe,variant,values... (see each section). *)

let bob = if Array.length Sys.argv > 1 then Sys.argv.(1) else "build/bob"
let outdir = if Array.length Sys.argv > 2 then Sys.argv.(2) else "/tmp/calibration_probe"
let mode = if Array.length Sys.argv > 3 then Sys.argv.(3) else "all"

let run cmd =
  let code = Sys.command cmd in
  if code <> 0 then failwith (Printf.sprintf "command failed (%d): %s" code cmd)

let write_file path text =
  let oc = open_out path in
  output_string oc text;
  close_out oc

(* Render one .pipe scene, return the PPM path. *)
let render name scene =
  let base = Filename.concat outdir name in
  write_file (base ^ ".pipe") scene;
  run (Printf.sprintf "%s eval --strict --fast --render %s.png %s.pipe >/dev/null 2>&1"
         bob base base);
  run (Printf.sprintf "ffmpeg -v error -i %s.png %s.ppm -y" base base);
  base ^ ".ppm"

(* Read a P6 PPM into (w, h, pixel offset, bytes). *)
let read_ppm path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let data = Bytes.create n in
  really_input ic data 0 n;
  close_in ic;
  let pos = ref 0 in
  let token () =
    while !pos < n && (Bytes.get data !pos = ' ' || Bytes.get data !pos = '\n'
                       || Bytes.get data !pos = '\t' || Bytes.get data !pos = '\r')
    do incr pos done;
    let start = !pos in
    while !pos < n && Bytes.get data !pos > ' ' do incr pos done;
    Bytes.sub_string data start (!pos - start)
  in
  if token () <> "P6" then failwith ("not P6: " ^ path);
  let w = int_of_string (token ()) in
  let h = int_of_string (token ()) in
  let _max = int_of_string (token ()) in
  incr pos;
  (w, h, !pos, data)

let chan (w, _h, off, data) x y c =
  Char.code (Bytes.get data (off + (y * w + x) * 3 + c))

(* Linearised (gamma 2.2, as fog_probe) mean RGB over a rect. *)
let rect_mean ppm x0 x1 y0 y1 =
  let lin v = (float_of_int v /. 255.) ** 2.2 in
  let sr = ref 0. and sg = ref 0. and sb = ref 0. and cnt = ref 0 in
  for y = y0 to y1 do
    for x = x0 to x1 do
      sr := !sr +. lin (chan ppm x y 0);
      sg := !sg +. lin (chan ppm x y 1);
      sb := !sb +. lin (chan ppm x y 2);
      incr cnt
    done
  done;
  let c = float_of_int !cnt in
  (!sr /. c, !sg /. c, !sb /. c)

(* Byte mean of one channel over an annulus around (cx, cy). *)
let annulus_mean ppm cx cy r0 r1 c =
  let (w, h, _, _) = ppm in
  let s = ref 0. and cnt = ref 0 in
  for y = 0 to h - 1 do
    for x = 0 to w - 1 do
      let dx = float_of_int (x - cx) and dy = float_of_int (y - cy) in
      let r = sqrt (dx *. dx +. dy *. dy) in
      if r >= r0 && r < r1 then begin
        s := !s +. float_of_int (chan ppm x y c);
        incr cnt
      end
    done
  done;
  if !cnt = 0 then 0. else !s /. float_of_int !cnt

(* ---- light: white panel, exposure=0 tonemap=none, black world ---- *)

let light_scene light_line =
  Printf.sprintf
    "world(color=(0,0,0), strength=0)\n%s\n\
     panel = box(2,0.2,2, at=(0,3,1.5)) | mat(color=(1,1,1), roughness=1)\n\
     camera((0,0,1.5),(0,3,1.5), fov=45)\n\
     render(size=(256,144), spp=16, ground=false, exposure=0, tonemap=none, bloom=0)\n"
    light_line

let probe_light () =
  Printf.printf "probe,variant,linear_r,linear_g,linear_b\n%!";
  let case name line =
    let ppm = read_ppm (render name (light_scene line)) in
    let r, g, b = rect_mean ppm 118 138 62 82 in
    Printf.printf "light,%s,%.4f,%.4f,%.4f\n%!" name r g b
  in
  case "off" "";
  (* sun: power = lux/276; 3.62 = 1000 lux anchor (Bevy linear 0.319) *)
  List.iter
    (fun p -> case (Printf.sprintf "sun_p%g" p)
        (Printf.sprintf "light(\"sun\", dir=(0,1,0), color=(1,1,1), power=%g)" p))
    [ 0.3; 1.; 3.; 3.62 ];
  (* point 2 m from panel face (y=2.9): power = lumens/276 *)
  List.iter
    (fun p -> case (Printf.sprintf "point2m_p%g" p)
        (Printf.sprintf "light(\"point\", at=(0,0.9,1.5), color=(1,1,1), power=%g)" p))
    [ 3.; 10.; 30.; 100.; 362. ];
  (* spot same position/aim: centre should match point *)
  case "spot2m_p30"
    "light(\"spot\", at=(0,0.9,1.5), look=(0,3,1.5), color=(1,1,1), power=30, angle=45, blend=1)";
  (* area 1x1 at 2 m *)
  List.iter
    (fun p -> case (Printf.sprintf "area2m_p%g" p)
        (Printf.sprintf "light(\"area\", at=(0,0.9,1.5), look=(0,3,1.5), color=(1,1,1), power=%g, size=1)" p))
    [ 10.; 30. ];
  (* ambient: world strength = brightness/820; 0.098 = Bevy default 80 *)
  List.iter
    (fun s ->
      let scene =
        Printf.sprintf
          "world(color=(1,1,1), strength=%g)\n\
           panel = box(2,0.2,2, at=(0,3,1.5)) | mat(color=(1,1,1), roughness=1)\n\
           camera((0,0,1.5),(0,3,1.5), fov=45)\n\
           render(size=(256,144), spp=16, ground=false, exposure=0, tonemap=none, bloom=0)\n"
          s
      in
      let ppm = read_ppm (render (Printf.sprintf "world_s%g" s) scene) in
      let r, g, b = rect_mean ppm 118 138 62 82 in
      Printf.printf "light,world_s%g,%.4f,%.4f,%.4f\n%!" s r g b)
    [ 0.03; 0.098; 0.3 ]

(* ---- bloom: blue emissive sphere r~24px, black world, default
   tonemap/exposure (the shipped-example surface) ---- *)

let probe_bloom () =
  Printf.printf "probe,emission,k,core_b,halo25_45_b,halo45_90_b,halo90_180_b\n%!";
  List.iter
    (fun e ->
      List.iter
        (fun k ->
          let name = Printf.sprintf "bloom_e%g_k%g" e k in
          let scene =
            Printf.sprintf
              "world(color=(0,0,0), strength=0)\n\
               ball = sphere(0.12, at=(0,3,1.5)) | mat(color=(0,0,0), emissive=(0,0,1), emission=%g)\n\
               camera((0,0,1.5),(0,3,1.5), fov=45)\n\
               render(size=(854,480), spp=8, ground=false, bloom=%g)\n"
              e k
          in
          let ppm = read_ppm (render name scene) in
          Printf.printf "bloom,%g,%g,%.1f,%.1f,%.1f,%.1f\n%!" e k
            (annulus_mean ppm 427 240 0. 25. 2)
            (annulus_mean ppm 427 240 25. 45. 2)
            (annulus_mean ppm 427 240 45. 90. 2)
            (annulus_mean ppm 427 240 90. 180. 2))
        [ 0.; 0.15; 0.3; 0.8 ])
    [ 1.; 5.; 40.5; 150. ]

(* ---- lightmap: baked gradient texture as emissive, zero lights ---- *)

let probe_lightmap () =
  (* gradient texture: black->white left to right, red band on top *)
  let ppm_path = Filename.concat outdir "lm_tex.ppm" in
  let oc = open_out_bin ppm_path in
  Printf.fprintf oc "P6\n96 96\n255\n";
  for y = 0 to 95 do
    for x = 0 to 95 do
      let v = x * 255 / 95 in
      if y < 16 then begin
        output_byte oc 255; output_byte oc 0; output_byte oc 0
      end else begin
        output_byte oc v; output_byte oc v; output_byte oc v
      end
    done
  done;
  close_out oc;
  run (Printf.sprintf "ffmpeg -v error -i %s %s/lm_tex.png -y" ppm_path outdir);
  Printf.printf "probe,variant,left_linear,right_linear,top_r_linear\n%!";
  let case name mat_line =
    let scene =
      Printf.sprintf
        "world(color=(0,0,0), strength=0)\n\
         panel = plane(2,2,t=0) | rot(90,0,0) | move(0,3,1.5) | %s\n\
         camera((0,0,1.5),(0,3,1.5), fov=45)\n\
         render(size=(256,144), spp=16, ground=false, exposure=0, tonemap=none, bloom=0)\n"
        mat_line
    in
    (* texture path resolves relative to the .pipe directory *)
    let ppm = read_ppm (render name scene) in
    let lr, _, _ = rect_mean ppm 70 90 62 82 in
    let rr, _, _ = rect_mean ppm 166 186 62 82 in
    let tr, _, _ = rect_mean ppm 118 138 30 40 in
    Printf.printf "lightmap,%s,%.4f,%.4f,%.4f\n%!" name lr rr tr
  in
  case "tex_only_no_emissive"
    (Printf.sprintf
       "mat(color=(1,1,1), roughness=1, texture=\"%s/lm_tex.png\", uv=true)"
       outdir);
  List.iter
    (fun e -> case (Printf.sprintf "emission_%g" e)
        (Printf.sprintf
           "mat(color=(0,0,0), roughness=1, emissive=(1,1,1), emission=%g, texture=\"%s/lm_tex.png\", uv=true)"
           e outdir))
    [ 0.; 0.5; 1.; 2. ]

let () =
  run (Printf.sprintf "mkdir -p %s" outdir);
  if mode = "light" || mode = "all" then probe_light ();
  if mode = "bloom" || mode = "all" then probe_bloom ();
  if mode = "lightmap" || mode = "all" then probe_lightmap ()
