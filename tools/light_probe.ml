(* light_probe.ml -- full bob 1.4 light response curves for the
   Bevy->bob calibration (docs/LIGHT_CALIBRATION.md).
   OCaml glue only (AGENTS.md): drives the real bob binary, reads
   pixels via ffmpeg PNG->PPM.  Usage:
     ocaml tools/light_probe.ml [bob-path] [out-dir]
   Geometry: white matte panel (box front face y=2.9, normal -y),
   camera (0,0,1.5) -> (0,3,1.5) fov=45, 256x144,
   render(exposure=0, tonemap=none, bloom=0) unless stated.
   Centre 20x20 px mean, sRGB-decoded (gamma 2.2 as fog_probe).
   Spot radial rows sample the centre row; pixel->world at the
   panel: height 2*3*tan(22.5deg)=2.485 m over 144 px. *)

let bob = if Array.length Sys.argv > 1 then Sys.argv.(1) else "build/bob"
let outdir =
  if Array.length Sys.argv > 2 then Sys.argv.(2) else "/tmp/light_probe"

let run cmd =
  let code = Sys.command cmd in
  if code <> 0 then failwith (Printf.sprintf "command failed (%d): %s" code cmd)

let write_file path text =
  let oc = open_out path in
  output_string oc text;
  close_out oc

let render name scene =
  let base = Filename.concat outdir name in
  write_file (base ^ ".pipe") scene;
  run
    (Printf.sprintf "%s eval --strict --fast --render %s.png %s.pipe >/dev/null 2>&1"
       bob base base);
  run (Printf.sprintf "ffmpeg -v error -i %s.png %s.ppm -y" base base);
  base ^ ".ppm"

let read_ppm path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let data = Bytes.create n in
  really_input ic data 0 n;
  close_in ic;
  let pos = ref 0 in
  let token () =
    while
      !pos < n
      && (Bytes.get data !pos = ' ' || Bytes.get data !pos = '\n'
         || Bytes.get data !pos = '\t' || Bytes.get data !pos = '\r')
    do
      incr pos
    done;
    let start = !pos in
    while !pos < n && Bytes.get data !pos > ' ' do
      incr pos
    done;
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

(* Proper sRGB piecewise decode (gamma-2.2 decode underestimates
   dark values and faked a colour darkening in the first run). *)
let lin v =
  let c = float_of_int v /. 255. in
  if c <= 0.04045 then c /. 12.92 else ((c +. 0.055) /. 1.055) ** 2.4

let rect_mean ppm x0 x1 y0 y1 =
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

let centre ppm = rect_mean ppm 118 138 62 82

(* panel_w: panel box width; render_line overrides the default. *)
let scene ?(panel_w = 2.) ?(mat = "mat(color=(1,1,1), roughness=1)")
    ?(world = "world(color=(0,0,0), strength=0)")
    ?(render_line =
      "render(size=(256,144), spp=16, ground=false, exposure=0, tonemap=none, bloom=0)")
    light_line =
  Printf.sprintf
    "%s\n%s\n\
     panel = box(%g,0.2,2, at=(0,3,1.5)) | %s\n\
     camera((0,0,1.5),(0,3,1.5), fov=45)\n%s\n"
    world light_line panel_w mat render_line

let case name sc =
  let ppm = read_ppm (render name sc) in
  let r, g, b = centre ppm in
  Printf.printf "%s,%.4f,%.4f,%.4f\n%!" name r g b;
  ppm

let pi = 4. *. atan 1.

let () =
  run (Printf.sprintf "mkdir -p %s" outdir);
  Printf.printf "probe,linear_r,linear_g,linear_b\n%!";
  ignore (case "off" (scene ""));
  (* sun: power curve + incidence cos (dir tilted from +y) *)
  List.iter
    (fun p ->
      ignore
        (case
           (Printf.sprintf "sun_p%g" p)
           (scene
              (Printf.sprintf
                 "light(\"sun\", dir=(0,1,0), color=(1,1,1), power=%g)" p))))
    [ 0.1; 0.3; 1.; 3.; 10. ];
  List.iter
    (fun deg ->
      let t = deg *. pi /. 180. in
      ignore
        (case
           (Printf.sprintf "sun_cos%g" deg)
           (scene
              (Printf.sprintf
                 "light(\"sun\", dir=(%g,%g,0), color=(1,1,1), power=1)"
                 (sin t) (cos t)))))
    [ 30.; 60.; 80. ];
  (* sun colour linearity: is bob color linear or sRGB-encoded? *)
  ignore
    (case "sun_color_0.5_0.25_0.1"
       (scene "light(\"sun\", dir=(0,1,0), color=(0.5,0.25,0.1), power=1)"));
  (* material colour linearity under unit sun *)
  ignore
    (case "mat_color_0.5_0.25_0.1"
       (scene ~mat:"mat(color=(0.5,0.25,0.1), roughness=1)"
          "light(\"sun\", dir=(0,1,0), color=(1,1,1), power=1)"));
  (* point: distance attenuation (face y=2.9, light y=2.9-d) *)
  List.iter
    (fun d ->
      ignore
        (case
           (Printf.sprintf "point_d%g_p30" d)
           (scene
              (Printf.sprintf
                 "light(\"point\", at=(0,%g,1.5), color=(1,1,1), power=30)"
                 (2.9 -. d)))))
    [ 0.5; 1.; 2.; 4.; 8. ];
  (* point radius (sphere light) effect on diffuse *)
  List.iter
    (fun r ->
      ignore
        (case
           (Printf.sprintf "point_d2_p30_r%g" r)
           (scene
              (Printf.sprintf
                 "light(\"point\", at=(0,0.9,1.5), color=(1,1,1), power=30, radius=%g)"
                 r))))
    [ 0.1; 0.5; 1. ];
  (* spot centre vs point, then radial profile per angle/blend.
     Wide panel; sample centre row at pixel offsets; angle from
     spot axis atan(offset_m / 2), offset_m = px * 2.485/144. *)
  List.iter
    (fun (angle, blend) ->
      let name = Printf.sprintf "spot_a%g_b%g" angle blend in
      let ppm =
        case name
          (scene ~panel_w:8.
             (Printf.sprintf
                "light(\"spot\", at=(0,0.9,1.5), look=(0,3,1.5), color=(1,1,1), power=30, angle=%g, blend=%g)"
                angle blend))
      in
      List.iter
        (fun dx ->
          let r, _, _ = rect_mean ppm (128 + dx - 2) (128 + dx + 2) 70 74 in
          let off_m = float_of_int dx *. 2.485 /. 144. in
          let deg = atan (off_m /. 2.) *. 180. /. pi in
          Printf.printf "%s_radial_dx%d_deg%.1f,%.4f,,\n%!" name dx deg r)
        [ 0; 10; 20; 30; 40; 55; 70; 90; 110 ])
    [ (30., 0.); (30., 0.5); (30., 1.); (60., 0.); (60., 0.25); (60., 0.5);
      (60., 1.); (90., 0.); (90., 0.25); (90., 1.); (45., 0.15) ];
  (* area: size + distance (power fixed) *)
  List.iter
    (fun s ->
      ignore
        (case
           (Printf.sprintf "area_d2_p30_s%g" s)
           (scene
              (Printf.sprintf
                 "light(\"area\", at=(0,0.9,1.5), look=(0,3,1.5), color=(1,1,1), power=30, size=%g)"
                 s))))
    [ 0.1; 0.5; 1.; 2.; 4. ];
  List.iter
    (fun d ->
      ignore
        (case
           (Printf.sprintf "area_d%g_p30_s1" d)
           (scene
              (Printf.sprintf
                 "light(\"area\", at=(0,%g,1.5), look=(0,3,1.5), color=(1,1,1), power=30, size=1)"
                 (2.9 -. d)))))
    [ 1.; 4. ];
  (* ambient/world: strength curve + colour *)
  List.iter
    (fun s ->
      ignore
        (case
           (Printf.sprintf "world_s%g" s)
           (scene ~world:(Printf.sprintf "world(color=(1,1,1), strength=%g)" s)
              "")))
    [ 0.01; 0.03; 0.0802; 0.3; 1. ];
  ignore
    (case "world_color_0.5_0.25_0.1_s0.3"
       (scene ~world:"world(color=(0.5,0.25,0.1), strength=0.3)" ""));
  ignore (case "world_default" (scene ~world:"" ""));
  (* exposure stops (tonemap none) + default tonemap response *)
  List.iter
    (fun e ->
      ignore
        (case
           (Printf.sprintf "sun_p1_exp%g" e)
           (scene
              ~render_line:
                (Printf.sprintf
                   "render(size=(256,144), spp=16, ground=false, exposure=%g, tonemap=none, bloom=0)"
                   e)
              "light(\"sun\", dir=(0,1,0), color=(1,1,1), power=1)")))
    [ -2.; -1.; 1.; 2. ];
  (* colour grey sweep: sun / world / mat input encoding *)
  List.iter
    (fun c ->
      ignore
        (case
           (Printf.sprintf "sun_grey%g" c)
           (scene
              (Printf.sprintf
                 "light(\"sun\", dir=(0,1,0), color=(%g,%g,%g), power=1)" c c c)));
      ignore
        (case
           (Printf.sprintf "mat_grey%g" c)
           (scene
              ~mat:(Printf.sprintf "mat(color=(%g,%g,%g), roughness=1)" c c c)
              "light(\"sun\", dir=(0,1,0), color=(1,1,1), power=1)"));
      ignore
        (case
           (Printf.sprintf "world_grey%g_s0.3" c)
           (scene
              ~world:
                (Printf.sprintf "world(color=(%g,%g,%g), strength=0.3)" c c c)
              "")))
    [ 0.1; 0.25; 0.5; 0.75 ];
  (* point far attenuation, power scaled to stay in range *)
  List.iter
    (fun (d, p) ->
      ignore
        (case
           (Printf.sprintf "point_d%g_p%g" d p)
           (scene
              (Printf.sprintf
                 "light(\"point\", at=(0,%g,1.5), color=(1,1,1), power=%g)"
                 (2.9 -. d) p))))
    [ (6., 120.); (10., 300.); (15., 700.); (20., 1200.) ];
  (* world gradient: can horizon (visible bg) decouple from ambient?
     Sample centre (panel) and corner (background). *)
  List.iter
    (fun (name, world) ->
      let ppm = case name (scene ~world "") in
      let r, g, b = rect_mean ppm 5 25 5 25 in
      Printf.printf "%s_bgcorner,%.4f,%.4f,%.4f\n%!" name r g b;
      let r, g, b = rect_mean ppm 5 25 62 82 in
      Printf.printf "%s_bgside,%.4f,%.4f,%.4f\n%!" name r g b)
    [ ("world_grad_dark_horizon",
       "world(top=(1,1,1), horizon=(0.17,0.17,0.18), bottom=(1,1,1), strength=0.16)");
      ("world_grad_s0.08",
       "world(top=(1,1,1), horizon=(0.17,0.17,0.18), bottom=(1,1,1), strength=0.08)");
      ("world_grad_s0.12",
       "world(top=(1,1,1), horizon=(0.17,0.17,0.18), bottom=(1,1,1), strength=0.12)");
      ("world_grad_top_only",
       "world(top=(1,1,1), horizon=(0.17,0.17,0.18), bottom=(0,0,0), strength=0.16)");
      ("world_flat_ambient80", "world(color=(1,1,1), strength=0.0802)");
      ("world_flat_clear", "world(color=(0.17,0.17,0.18), strength=1)") ];
  (* spot blend fit sweep at bevy lighting cone inner34.4/outer45.8:
     bob angle fixed 91.67, vary blend, radial ratios *)
  List.iter
    (fun blend ->
      let name = Printf.sprintf "spotfit_b%g" blend in
      let ppm =
        case name
          (scene ~panel_w:8.
             (Printf.sprintf
                "light(\"spot\", at=(0,0.9,1.5), look=(0,3,1.5), color=(1,1,1), power=30, angle=91.67, blend=%g)"
                blend))
      in
      List.iter
        (fun dx ->
          let r, _, _ = rect_mean ppm (128 + dx - 2) (128 + dx + 2) 70 74 in
          Printf.printf "%s_radial_dx%d,%.4f,,\n%!" name dx r)
        [ 0; 40; 55; 70; 85; 100; 115 ])
    [ 0.05; 0.1; 0.15; 0.25; 0.4 ];
  List.iter
    (fun p ->
      ignore
        (case
           (Printf.sprintf "sun_p%g_default_render" p)
           (scene
              ~render_line:
                "render(size=(256,144), spp=16, ground=false, bloom=0)"
              (Printf.sprintf
                 "light(\"sun\", dir=(0,1,0), color=(1,1,1), power=%g)" p))))
    [ 0.3; 1.; 3.; 10.; 30. ]
