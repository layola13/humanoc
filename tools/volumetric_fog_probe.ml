(* volumetric_fog_probe.ml -- light-shaft probe for
   examples/volumetric_fog (docs/FOG_CALIBRATION.md,
   "volumetric_fog 光柱重平衡").

   OCaml glue only (AGENTS.md): drives the real bob binary,
   reads pixels via ffmpeg PNG->PPM. Three modes:

     ocaml tools/volumetric_fog_probe.ml [bob] [out-dir]
       phase function + fog/light keyword surface (fast)
     ocaml tools/volumetric_fog_probe.ml variants [bob] [out-dir]
       shaft/off-shaft/cone/halo region means for parameter
       variants of build/examples_rattle/volumetric_fog/
       mount.pipe (run build_example.ml volumetric_fog first;
       320x400 spp8 traced, ~15 s per variant)

   Regions (320x400): shaft sheet mid-left x45-105 y230-320,
   off-shaft right wall x240-300 y190-290, spot cone
   x45-90 y150-225, red halo x215-250 y225-260. *)

let argv = Array.to_list Sys.argv |> List.tl
let mode, rest =
  match argv with
  | "variants" :: r -> ("variants", r)
  | r -> ("phase", r)
let bob = match rest with b :: _ -> b | [] -> "build/bob"
let outdir = match rest with _ :: o :: _ -> o | _ -> "/tmp/volumetric_fog_probe"
let mount_dir = "build/examples_rattle/volumetric_fog"

let run cmd =
  let code = Sys.command cmd in
  if code <> 0 then failwith (Printf.sprintf "command failed (%d): %s" code cmd)

let read path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let b = Bytes.create n in
  really_input ic b 0 n; close_in ic; Bytes.to_string b

let write path s =
  let oc = open_out path in output_string oc s; close_out oc

let replace s a b =
  let la = String.length a in
  let rec go i acc =
    if i + la <= String.length s && String.sub s i la = a
    then go (i + la) (acc ^ b)
    else if i < String.length s then go (i + 1) (acc ^ String.make 1 s.[i])
    else acc
  in
  let r = go 0 "" in
  if r = s then failwith ("replace: not found: " ^ a) else r

let ppm_mean path x0 x1 y0 y1 =
  let data = read path in
  let n = String.length data in
  let pos = ref 0 in
  let token () =
    while !pos < n
          && (data.[!pos] = ' ' || data.[!pos] = '\n'
              || data.[!pos] = '\t' || data.[!pos] = '\r')
    do incr pos done;
    let st = !pos in
    while !pos < n && data.[!pos] > ' ' do incr pos done;
    String.sub data st (!pos - st)
  in
  let _ = token () in
  let w = int_of_string (token ()) in
  let _ = token () in
  let _ = token () in
  incr pos;
  let sr = ref 0. and sg = ref 0. and sb = ref 0. and cnt = ref 0 in
  for y = y0 to y1 do
    for x = x0 to x1 do
      let i = !pos + (y * w + x) * 3 in
      sr := !sr +. float_of_int (Char.code data.[i]);
      sg := !sg +. float_of_int (Char.code data.[i + 1]);
      sb := !sb +. float_of_int (Char.code data.[i + 2]);
      incr cnt
    done
  done;
  let c = float_of_int !cnt in
  (!sr /. c, !sg /. c, !sb /. c)

let lum (r, g, b) = 0.2126 *. r +. 0.7152 *. g +. 0.0722 *. b

let render name pipe w h spp =
  write (outdir ^ "/" ^ name ^ ".pipe") pipe;
  run (Printf.sprintf
         "cd %s && %s eval --strict --spp %d --size %dx%d --frames 1 \
          --render %s/%s.png %s/%s.pipe >%s/%s.log 2>&1"
         mount_dir
         (if Filename.is_relative bob
          then Filename.concat (Sys.getcwd ()) bob else bob)
         spp w h outdir name outdir name outdir name);
  run (Printf.sprintf "ffmpeg -v error -i %s/%s.png %s/%s.ppm -y"
         outdir name outdir name)

(* Phase: fog inscatter vs sun direction, black world, fixed
   exposure. Camera looks +y; forward = sun travelling toward
   the camera (looking into the light). *)
let phase name sun_dir =
  let pipe = Printf.sprintf
      "world(color=(0,0,0))\n\
       light(\"sun\", dir=%s, color=(1,1,1), power=1)\n\
       part = box(0.1,0.1,0.1, at=(5,5,-5)) | mat(color=(0,0,0))\n\
       fog(amount=0.1)\n\
       camera((0,0,1.5),(0,10,1.5), fov=45)\n\
       render(size=(128,128), spp=8, ground=false, exposure=0, \
       tonemap=none, bloom=0)\n" sun_dir in
  render name pipe 128 128 8;
  let c = ppm_mean (outdir ^ "/" ^ name ^ ".ppm") 44 84 44 84 in
  Printf.printf "%-16s centre lum=%.1f\n%!" name (lum c)

(* Keyword surface: --strict must reject every volumetric
   control Bevy has that bob does not. *)
let keyword line =
  let pipe = line
    ^ "\npart = box(0.1,0.1,0.1, at=(0,0,-5)) | mat(color=(0,0,0))\n"
    ^ "camera((0,-5,1),(0,0,1))\n"
    ^ "render(size=(64,64), spp=1, ground=false)\n" in
  write (outdir ^ "/kw.pipe") pipe;
  let code = Sys.command (Printf.sprintf
      "%s eval --strict --render %s/kw.png %s/kw.pipe >%s/kw.log 2>&1"
      bob outdir outdir outdir) in
  let log = read (outdir ^ "/kw.log") in
  let first =
    match String.split_on_char '\n' log with
    | l :: _ -> l | [] -> "" in
  Printf.printf "%-52s exit=%d %s\n%!" line code first

let variant name pipe =
  render name pipe 320 400 8;
  let shaft = ppm_mean (outdir ^ "/" ^ name ^ ".ppm") 45 105 230 320 in
  let off = ppm_mean (outdir ^ "/" ^ name ^ ".ppm") 240 300 190 290 in
  let cone = ppm_mean (outdir ^ "/" ^ name ^ ".ppm") 45 90 150 225 in
  let halo = ppm_mean (outdir ^ "/" ^ name ^ ".ppm") 215 250 225 260 in
  Printf.printf
    "%-24s shaft=%6.1f off=%6.1f ratio=%5.2f cone=%6.1f halo=(%.0f,%.0f,%.0f)\n%!"
    name (lum shaft) (lum off) (lum shaft /. max 1. (lum off)) (lum cone)
    (let (r, _, _) = halo in r)
    (let (_, g, _) = halo in g)
    (let (_, _, b) = halo in b)

let variants () =
  let base = read (mount_dir ^ "/mount.pipe") in
  (* final: sun68 spot50 angle108 point10 fog0.06 bounces1 *)
  variant "final" base;
  variant "fog009" (replace base "fog(amount=0.06)" "fog(amount=0.09)");
  variant "fog012" (replace base "fog(amount=0.06)" "fog(amount=0.12)");
  variant "bounces2" (replace base "bounces=1" "bounces=2");
  variant "bounces6" (replace base "bounces=1" "bounces=6");
  variant "angle54" (replace base "angle=108" "angle=54");
  (* pre-rebalance: sun4 spot300 angle54 point25 fog0.06 b6 *)
  let old =
    let s = replace base "power=10)" "power=25, radius=0.11)" in
    let s = replace s "power=50" "power=300" in
    let s = replace s "angle=108" "angle=54" in
    let s = replace s "power=68)" "power=4)" in
    
    replace s ", bounces=1" "" in
  variant "pre_rebalance" old

let () =
  run (Printf.sprintf "mkdir -p %s" outdir);
  if mode = "variants" then variants ()
  else begin
    phase "phase_forward" "(0,-1,-0.2)";
    phase "phase_side" "(1,0,-0.2)";
    phase "phase_back" "(0,1,-0.2)";
    phase "phase_down" "(0,0,-1)";
    List.iter keyword
      [ "fog(amount=0.09, anisotropy=0.5)";
        "fog(amount=0.09, asymmetry=0.5)";
        "fog(amount=0.09, scattering=0.3)";
        "fog(amount=0.09, absorption=0.3)";
        "fog(amount=0.09, phase=0.5)";
        "fog(amount=0.09, color=(1,0,0))";
        "fog(density=0.09)";
        "light(\"sun\", dir=(0,0,-1), power=3, volumetric=true)" ]
  end
