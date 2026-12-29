(* Cornell box OBJ parts: axis boxes, tall/short rotated about Z. *)
let pi = 4.0 *. atan 1.0
let write_box path (cx,cy,cz) (sx,sy,sz) rot_deg =
  let th = rot_deg *. pi /. 180.0 in
  let c = cos th and s = sin th in
  let corners = [(-0.5,-0.5,-0.5);(0.5,-0.5,-0.5);(0.5,0.5,-0.5);(-0.5,0.5,-0.5);
                 (-0.5,-0.5,0.5);(0.5,-0.5,0.5);(0.5,0.5,0.5);(-0.5,0.5,0.5)] in
  let oc = open_out path in
  List.iter (fun (x,y,z) ->
    let lx = x*.sx and ly = y*.sy in
    Printf.fprintf oc "v %.6f %.6f %.6f\n" (cx +. lx*.c -. ly*.s) (cy +. lx*.s +. ly*.c) (cz +. z*.sz)) corners;
  List.iter (fun (a,b,c2,d) -> Printf.fprintf oc "f %d %d %d %d\n" a b c2 d)
    [(1,4,3,2);(5,6,7,8);(1,2,6,5);(2,3,7,6);(3,4,8,7);(4,1,5,8)];
  close_out oc
let () =
  let d = "" in
  write_box (d^"floor.obj") (0.,0.,-0.01) (1.,1.,0.02) 0.;
  write_box (d^"ceiling.obj") (0.,0.,1.01) (1.,1.,0.02) 0.;
  write_box (d^"back.obj") (0.,0.51,0.5) (1.,0.02,1.) 0.;
  write_box (d^"left.obj") (-0.51,0.,0.5) (0.02,1.,1.) 0.;
  write_box (d^"right.obj") (0.51,0.,0.5) (0.02,1.,1.) 0.;
  write_box (d^"tall.obj") (-0.18,0.18,0.3) (0.3,0.3,0.6) 15.;
  write_box (d^"short.obj") (0.2,-0.15,0.15) (0.3,0.3,0.3) (-18.)
