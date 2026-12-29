(* Bevy examples/3d/scrolling_fog.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Semantics
   copied: ground Cuboid(64,1,64) black roughness 1 at bevy
   (0,-0.5,0); pillar Cuboid(2,9,2) black at bevy
   (-10,4.5,-11) standing between camera and sun. Bevy
   y-up -> bob z-up (x,y,z)->(x,-z,y): ground box centred
   (0,0,-0.5) size (64,64,1), pillar centred (-10,11,4.5)
   size (2,2,9). Two stand-ins, registered in
   scrolling_fog.humanoc: a dark backdrop sphere r=60 (the
   upstream black-ish clear colour / sky behind the fog)
   and a warm neon sun disc r=2.2 far behind the pillar
   along the light direction, so the sun peeking past the
   pillar + Bloom glow is visible (upstream has no disc
   mesh; the directional light itself + volumetric fog
   make the glow). The FogVolume density texture, its
   scrolling offset and VolumetricFog are blocked /
   approximated by fog= in the .humanoc, not geometry.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

(* UV sphere, scene Z-up centre + radius, smooth outward
   normals; [segs] around Z, [rings] pole to pole. *)
let write_sphere path (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      verts :=
        ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), (nx, ny, nz))
        :: !verts
    done
  done;
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  Glb.write path (List.rev !verts) !faces

let () =
  Glb.write_box "ground.glb" (0., 0., -0.5) (64., 64., 1.) 0.;
  Glb.write_box "pillar.glb" (-10., 11., 4.5) (2., 2., 9.) 0.;
  write_sphere "backdrop.glb" (0., 0., 0.) 60. 48 32;
  (* Sun disc: pillar centre + 26 * (direction to the sun).
     Sun at bevy (-5,5,-7) shining at origin, so toward-sun
     bevy (-0.495,0.495,-0.693) -> scene (-0.495,0.693,0.495);
     disc centre (-10,11,4.5) + 26*that, offset +x a touch
     so it peeks past the pillar edge as upstream. *)
  write_sphere "sun_disc.glb" (-20.9, 29., 17.4) 2.2 32 24;
  print_endline "scrolling_fog: 4 glb parts written"
