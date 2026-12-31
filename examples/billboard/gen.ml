(* Generator for examples/billboard: Bevy examples/3d/
   billboard.rs semantic copy (MIT/Apache-2.0 bevy). Upstream:
   18 BillboardMaterial 1x1 quads (9 per row, spacing 1.5,
   rows z=-2/+2, y=1) cycling 3 alpha-masked textures
   (branding/icon.png, branding/bevy_bird_dark.png,
   textures/rpg/chars/hat-guy/hat-guy.png nearest), always
   facing the auto-orbiting camera (0,5,12)->(0,1,0); 20x20
   green ground, 12x3x0.2 red-brown wall at y=1.5 splitting
   the rows, floating 3x0.2x2 blue slab at (1.5,4,5) casting
   the warm SpotLight (0,7,8)->(0,0,2), inner 0.4/outer 0.5,
   intensity 3e6, srgb(1,0.7,0.4) shadow across the middle
   billboards; DirectionalLight illuminance 1000 from
   (4,8,2). Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   Redo line2 (similarity 87): real textures (pinned fetch
   size+md5 via tools/bevy_asset.ml, never committed) with
   alpha uv=true on the cards, replacing pale card + emblem
   proxies; real spot form in main.rt (3006 = 3e6/998).
   Blocked: BillboardMaterial camera-facing/lock_y/unlit/
   receive-shadows toggles + auto-orbit + radio UI (cards
   fixed facing the fixed camera, t=0 frame); bob uv=true
   vertical flip residual.
   Run: (cd examples/billboard && ocaml gen.ml)
   Geometry via hb_geometry (tools/hb_geometry.ml glue). *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let () =
  Hb_geometry.box_scene (path "ground.glb") (0., 0., -0.05)
    (20., 20., 0.1) 0.;
  Hb_geometry.box_scene (path "wall.glb") (0., 0., 1.5)
    (12., 0.2, 3.) 0.;
  Hb_geometry.box_scene (path "slab.glb") (1.5, -5., 4.)
    (3., 2., 0.2) 0.;
  List.iter
    (fun (row, y) ->
      for x = 0 to 8 do
        let cx = (float_of_int x *. 1.5) -. 6. in
        let card = Printf.sprintf "card_r%d_%d" row x in
        (* 180 deg about depth axis: cancels bob uv=true
           vertical flip (residual: horizontal mirror).
           Line6: card 1.0->1.12 (half 0.56) framing
           compensation, cards read small at 854x480. *)
        Hb_geometry.obox_scene (path (card ^ ".glb")) (cx, y, 1.)
          ((-1., 0., 0.), (0., 0., -1.), (0., -1., 0.))
          (0.56, 0.56, 0.02)
      done)
    [ (0, -2.); (1, 2.) ];
  Bevy_asset.fetch "assets/branding"
    [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd");
      ("bevy_bird_dark.png", 10450,
       "7d5f57e1b8378d5be1da8368ffd74d65") ];
  Bevy_asset.fetch "assets/textures/rpg/chars/hat-guy"
    [ ("hat-guy.png", 456, "006356771e077dc107856ee65dec9cd5") ];
  print_endline "billboard: 18 textured cards + wall/slab/ground written"
