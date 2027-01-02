(* Bevy examples/3d/animated_material.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: 3x3 grid of
   Cuboid(0.5,0.5,0.5) at (x,0,z), x,z in -1..1, each with
   its own StandardMaterial whose base_color is
   Hsla(hue,1,0.5); hue starts 0 and rotates by the golden
   angle 137.50777 degrees per cube in x-outer/z-inner
   spawn order. Camera3d (3,1,3) looking at (0,-0.5,0)
   lives in animated_material.humanoc (written by this
   script, bloom_3d precedent, since colours are computed).
   BLOCKED / approximation (registered, not faked):
   - animate_materials rotates every material hue by
     100 deg/s: bob / the .humanoc project form has no
     per-part material animation surface (rig=none parts
     are static load()|mat()), so t=0 hues are baked and
     the 5 s video holds that frame.
   - EnvironmentMapLight pisa diffuse/specular ktx2
     (intensity 2000): no env-map/IBL surface; approximated
     by a large frontal area fill + weak sun in the
     .humanoc, so lighting is even but not image-based.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y), so cube
   centres below are scene (x,-z,0). HSL->sRGB is the
   standard conversion Bevy's Hsla uses at s=1,l=0.5
   (pure hue wheel). Parts are GLB (AGENTS.md default,
   not OBJ) via tools/glb.ml; run with cwd = this
   directory; generated .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Hsla(h,1,0.5) -> sRGB triple, h in degrees *)
let hsl_rgb h =
  let h = mod_float (mod_float h 360. +. 360.) 360. in
  let c = 1. in (* (1-|2l-1|)*s with l=0.5,s=1 *)
  let x = c *. (1. -. abs_float (mod_float (h /. 60.) 2. -. 1.)) in
  if h < 60. then (c, x, 0.)
  else if h < 120. then (x, c, 0.)
  else if h < 180. then (0., c, x)
  else if h < 240. then (0., x, c)
  else if h < 300. then (x, 0., c)
  else (c, 0., x)

let header = {|
# Bevy examples/3d/animated_material.rs semantic copy
# (MIT/Apache bevy): 3x3 Cuboid(0.5) at (x,0,z), x,z in
# -1..1, per-cube StandardMaterial Hsla(hue,1,0.5), hue
# from 0 rotating golden angle 137.50777 deg per cube
# (x-outer/z-inner); Camera3d (3,1,3)->(0,-0.5,0) fov 45
# (Bevy default). Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y)
# for camera/lights below; cube geometry baked into GLB
# parts by gen.ml (which also writes this file).
# BLOCKED / approximation (registered, not faked):
# - animate_materials (hue +100 deg/s on every material):
#   no per-part material animation surface in bob/project
#   form; t=0 hues baked, 5 s video holds that frame.
# - EnvironmentMapLight pisa ktx2 intensity 2000: no
#   env-map/IBL surface; large frontal area fill + weak
#   sun stand in (even light, not image-based).
# - ground=false: upstream clear colour only, no plane;
#   bob background stands in for the clear colour.
# Regenerate: (cd examples/animated_material && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/animated_material/animated_material.humanoc \
#     --out build/examples/animated_material --fast --size 854x480 \
#     --frames 150 --fps 30 --render animated_material.gif
schema=humanoc-project/1
character_id=16
topology=bevy-animated-material/1
params_hash=animated_material
rig=none
ground=false
camera=3,-3,1:0,0,-0.5:45
light=area:2,-6,4:0,0,0:1,0.98,0.94:260:9,6
light=sun:-0.4,0.35,-0.85:1,1,1:1.4
background=0.169,0.173,0.184:2.5
exposure=0.4
|}

(* %.4f with trailing zeros/dot trimmed, matching hb_example_host
   Extract fmt_num spelling (1, 0.2918) for main.rt equivalence. *)
let fmt_num v =
  let s = Printf.sprintf "%.4f" v in
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '0' do decr n done;
  if !n > 0 && s.[!n - 1] = '.' then decr n;
  String.sub s 0 !n

let () =
  let oc = open_out (Filename.concat dir "animated_material.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let hue = ref 0. in
  for x = -1 to 1 do
    for z = -1 to 1 do
      let tag n = if n < 0 then Printf.sprintf "m%d" (-n)
                  else Printf.sprintf "p%d" n in
      let name = Printf.sprintf "cube_%s_%s" (tag x) (tag z) in
      Glb.write_box (Filename.concat dir (name ^ ".glb"))
        (float x, float (-z), 0.) (0.5, 0.5, 0.5) 0.;
      let (r, g, b) = hsl_rgb !hue in
      Printf.fprintf oc "part=%s:%s.glb:plastic:%s,%s,%s\n"
        name name (fmt_num r) (fmt_num g) (fmt_num b);
      hue := !hue +. 137.50777
    done
  done;
  close_out oc;
  print_endline "animated_material: 9 glb parts + humanoc written"
