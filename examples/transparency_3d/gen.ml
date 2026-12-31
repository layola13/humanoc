(* Generator for examples/transparency_3d: Bevy
   examples/3d/transparency_3d.rs semantic copy
   (MIT/Apache-2.0 bevy). Upstream scene: opaque 6x6 plane
   srgb(0.3,0.5,0.3); r=0.5 sphere srgba(0.2,0.7,0.1,alpha)
   AlphaMode::Mask(0.5) at (1,0.5,-1.5); same sphere unlit
   Mask(0.1) at (-1,0.5,-1.5); unit cube srgba(0.5,0.5,1,
   alpha) AlphaMode::Blend (implicit via colour conversion)
   at (0,0.5,0); unit cube srgba(0.5,1,0.5,alpha)
   AlphaMode::AlphaToCoverage at (-1.5,0.5,0); opaque r=0.5
   sphere srgb(0.7,0.2,0.1) at (0,0.5,-1.5). PointLight
   (shadows on) at (4,8,4), camera (-2,3,5) looking at the
   origin. An Update system fades every material's alpha as
   sin(t)/2+0.5: Opaque ignores it, Mask pops at its
   threshold, Blend fades smoothly, AlphaToCoverage steps
   with MSAA sample count.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): plane z=0,
   mask spheres (1,1.5,0.5) / (-1,1.5,0.5), blend cube
   (0,0,0.5), coverage cube (-1.5,0,0.5), opaque sphere
   (0,1.5,0.5), light (4,-4,8), camera (-2,-5,3).
   Static frame baked at alpha = 0.55 (mid-fade): both Mask
   spheres are above threshold, hence fully opaque upstream.
   Blocked / approximated (static rig=none project):
   - ALPHA BLOCKED: bob project form is preset+colour only,
     no alpha surface (bob mat alpha= exists but pipe_writer
     / .humanoc cannot express it), so true Mask/Blend/
     AlphaToCoverage compositing is blocked, not faked.
     Blend cube -> glass preset tinted its base colour
     (real see-through, but refraction instead of alpha
     compositing); AlphaToCoverage cube -> paler glass
     (stepped MSAA coverage not reproduced, no dither);
     Mask spheres -> plastic (lit) / neon (unlit) at full
     base colour, exact for the baked alpha above both
     thresholds; the pop-in below threshold is not shown.
   - fade_transparency animation: static project, one
     alpha baked; no per-frame material mutation surface.
   - PointLight default intensity -> bob watts tuned for
     this scale; default ambient -> weak frontal area.
     Transparency not affecting shadows upstream is moot
     here (glass casts bob path-traced shadow).
   Run: (cd examples/transparency_3d && ocaml gen.ml)
   Parts are GLB via hb_geometry (tools/hb_geometry.ml glue) (AGENTS.md default). *)
#use "../../tools/hb_geometry.ml";;

(* Scene composition lives in main.rt (Extract equivalence
   against the committed .humanoc); this file only states
   part geometry presets for hb_geometry. *)
let () =
  (* bevy (x,y,z) -> scene (x,-z,y) centres, as before *)
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.025) (6., 6., 0.05) 0.;
  Hb_geometry.sphere_scene "sphere_mask.glb" (1., 1.5, 0.5) 0.5 48 32;
  Hb_geometry.sphere_scene "sphere_mask_unlit.glb" (-1., 1.5, 0.5) 0.5 48 32;
  Hb_geometry.box_scene "cube_blend.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  Hb_geometry.box_scene "cube_coverage.glb" (-1.5, 0., 0.5) (1., 1., 1.) 0.;
  Hb_geometry.sphere_scene "sphere_opaque.glb" (0., 1.5, 0.5) 0.5 48 32;
  print_endline "transparency_3d: plane + 3 spheres + 2 cubes written"
