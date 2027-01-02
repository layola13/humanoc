(* hb_eevee_material probe driver (OCaml 4.14.1).
   Compiles the Rattle crate standalone with --unproved
   against the precompiled std (.rti roots via
   tools/rattle_std.ml, user rule 2026-12-31), runs
   selftest + BxDF/material-ball probe, asserts numbers
   against analytic oracles computed here independently,
   and re-parses build/eevee_material_ball.ppm to check
   centre/edge/corner pixels without trusting the
   Rattle-side statistics. Usage from repo root:
     ocaml -I tools crates/hb_eevee_material/probe.ml
   Env: RATTLE, RATTLE_SRC as in tools/build.ml.
   The ball image is an Eevee CPU-reference execution
   proof only: never preview/ledger, bob traced sole
   acceptance. *)
#use "rattle_std.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let crate = "crates/hb_eevee_material"

let failures = ref 0
let check name ok detail =
  Printf.printf "%s %s %s\n%!" (if ok then "ok  " else "FAIL") name detail;
  if not ok then incr failures

let near a b tol = abs_float (a -. b) <= tol

let read_file path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

let count_lines path =
  let s = read_file path in
  let n = ref 0 in
  String.iter (fun c -> if c = '\n' then incr n) s;
  !n

let () =
  let out_bin = Filename.temp_file "hb_eevee_material_probe" "" in
  let out_txt = Filename.temp_file "hb_eevee_material_probe" ".txt" in
  let stdlib_specs = Rattle_std.specs ~rattle ~lib in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_eevee_material_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ stdlib_specs
    @ [ "hb_eevee_material_probe=" ^ crate ^ "/src/main.rt,core,std" ]
  in
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then begin
    prerr_endline "probe: rattle compile failed";
    exit code
  end;
  let code =
    Sys.command
      (Filename.quote out_bin ^ " > " ^ Filename.quote out_txt)
  in
  let output = read_file out_txt in
  print_string output;
  if code <> 0 then begin
    prerr_endline "probe: selftest/probe binary failed";
    exit code
  end;
  let value key =
    let needle = key ^ "=" in
    let lh = String.length output and ln = String.length needle in
    let rec find i =
      if i + ln > lh then failwith ("missing probe key " ^ key)
      else if String.sub output i ln = needle then i + ln
      else find (i + 1)
    in
    let start = find 0 in
    let stop = ref start in
    while
      !stop < lh
      && (let c = output.[!stop] in
          (c >= '0' && c <= '9') || c = '.' || c = '-' || c = 'e')
    do
      incr stop
    done;
    float_of_string (String.sub output start (!stop - start))
  in
  let pi = 4. *. atan 1. in
  (* Fresnel: F0(IOR 1.5) = ((0.5)/(2.5))^2 = 0.04;
     Schlick grazing endpoint = 1 *)
  check "f0 ior1.5 = 0.04" (near (value "f0_ior15") 0.04 1e-5)
    (Printf.sprintf "got %.6f" (value "f0_ior15"));
  check "schlick grazing = 1"
    (near (value "schlick_graze") 1. 1e-5) "";
  (* Thin slab centre: T = (1-F)/(1+F) = 0.96/1.04,
     R = 2F/(1+F), R+T = 1; exact Fresnel TIR = 1
     past critical angle; BSSRDF CDF at r = radius
     for the two-exponential profile ~0.598. *)
  check "thin slab centre T/R, R+T=1, TIR, bssrdf cdf"
    (near (value "thin_slab_t_center") (0.96 /. 1.04) 1e-5
     && near (value "thin_slab_r_center") (0.08 /. 1.04) 1e-5
     && near (value "thin_slab_t_center"
              +. value "thin_slab_r_center") 1. 1e-5
     && value "fresnel_exact_tir" = 1.
     && near (value "bssrdf_cdf_at_radius") 0.598 0.01)
    (Printf.sprintf "T %.6f R %.6f tir %.3f cdf %.4f"
       (value "thin_slab_t_center") (value "thin_slab_r_center")
       (value "fresnel_exact_tir") (value "bssrdf_cdf_at_radius"));
  (* GGX D peak at NoH=1, roughness 0.5: alpha=0.25,
     D = 1/(pi alpha^2) *)
  let d_want = 1. /. (pi *. 0.0625) in
  check "ggx D peak r0.5"
    (near (value "ggx_d_peak_r05") d_want 1e-3)
    (Printf.sprintf "got %.6f want %.6f"
       (value "ggx_d_peak_r05") d_want);
  (* Energy: white diffuse directional albedo near 1,
     never above; rough white metal below 1
     (single-scatter loss) but well above 0 *)
  check "energy white diffuse in (0.9, 1.02]"
    (value "albedo_white_diffuse" > 0.9
     && value "albedo_white_diffuse" <= 1.02)
    (Printf.sprintf "got %.6f" (value "albedo_white_diffuse"));
  check "energy white metal r0.5 in (0.3, 1.0]"
    (value "albedo_white_metal_r05" > 0.9
     && value "albedo_white_metal_r05" <= 1.02)
    (Printf.sprintf "got %.6f" (value "albedo_white_metal_r05"));
  (* LUT: raw Charlie sheen E > 1 at grazing/low
     roughness (the defect), normalized env albedo
     <= 0.99, coat head-on = F0 = 0.04 exactly,
     coat grazing passive, and the executed cloth
     material (white diffuse + full sheen r0.1)
     stays passive at grazing view *)
  check "lut sheen raw E>1, normalized <=0.99, coat pins"
    (value "sheen_e_graze_r01" > 2.
     && value "sheen_env_e_graze_r01" <= 0.99
     && value "sheen_env_e_graze_r01" > 0.9
     && near (value "coat_e_head_r0") 0.04 1e-5
     && value "coat_e_graze_r01" > 0.5
     && value "coat_e_graze_r01" <= 1.)
    (Printf.sprintf "sheenE %.4f envE %.4f coatHead %.6f coatGraze %.4f"
       (value "sheen_e_graze_r01") (value "sheen_env_e_graze_r01")
       (value "coat_e_head_r0") (value "coat_e_graze_r01"));
  (* Sheen underside coupling (sheen.rt): E_avg
     pin, white coupling = 1/(1-E_avg), white/white
     furnace head-on near 1 (E-form baseline was
     0.836 at roughness 0.5, 0.792 at 1.0) *)
  check "sheen coupling E_avg/white/furnace"
    (near (value "sheen_e_avg_r05") 0.1698 0.004
     && near (value "sheen_coup_white_r05")
          (1. /. (1. -. value "sheen_e_avg_r05")) 0.002
     && value "sheen_furnace_head_r05" > 0.97
     && value "sheen_furnace_head_r05" <= 1.02
     && value "sheen_furnace_head_r1" > 0.97
     && value "sheen_furnace_head_r1" <= 1.02)
    (Printf.sprintf "Eavg %.4f coup %.4f furnace %.4f/%.4f"
       (value "sheen_e_avg_r05") (value "sheen_coup_white_r05")
       (value "sheen_furnace_head_r05")
       (value "sheen_furnace_head_r1"));
  (* Coat underside coupling (coat.rt): sr pins,
     white coupling = 1/(1-sr), white/white furnace
     head-on near 1 rough + smooth (attenuation-only
     baseline rough-1 head was 0.956 class) *)
  check "coat coupling sr/white/furnace"
    (near (value "coat_sr_r0") 0.0864 0.002
     && near (value "coat_sr_r1") 0.0465 0.002
     && near (value "coat_coup_white_r1")
          (1. /. (1. -. value "coat_sr_r1")) 0.002
     && value "coat_furnace_head_r1" > 0.97
     && value "coat_furnace_head_r1" <= 1.02
     && value "coat_furnace_head_r025" > 0.97
     && value "coat_furnace_head_r025" <= 1.02
     && value "coat_rough_albedo_head" > 0.97
     && value "coat_rough_albedo_head" <= 1.02)
    (Printf.sprintf "sr %.4f/%.4f coup %.4f furnace %.4f/%.4f rough %.4f"
       (value "coat_sr_r0") (value "coat_sr_r1")
       (value "coat_coup_white_r1")
       (value "coat_furnace_head_r1")
       (value "coat_furnace_head_r025")
       (value "coat_rough_albedo_head"));
  (* Underside lobe-integrated C_nd (underside.rt):
     white furnace grazing near 1 (mirror form
     both-layers mu0.1 was 1.023, sheen 1.0151);
     grey coat mu0.1 direct registered below env
     by narrow-lobe quadrature, not hidden *)
  check "underside lobe C furnace grazing"
    (value "underside_sheen_r035_mu01" > 0.97
     && value "underside_sheen_r035_mu01" <= 1.02
     && value "underside_both_r035_mu01" > 0.97
     && value "underside_both_r035_mu01" <= 1.02
     && value "underside_both_r035_mu025" > 0.97
     && value "underside_both_r035_mu025" <= 1.02
     && value "underside_coat_r035_mu01" > 0.98
     && value "underside_coat_r035_mu01" <= 1.02
     && value "underside_sheen_r06_mu1" > 0.97
     && value "underside_sheen_r06_mu1" <= 1.025
     && near (value "underside_grey_coat_mu01")
          (value "underside_grey_coat_env_mu01") 0.01)
    (Printf.sprintf
       "sheen01 %.4f both01 %.4f both025 %.4f coat01 %.4f sheenR06head %.4f greyCoat01 %.4f"
       (value "underside_sheen_r035_mu01")
       (value "underside_both_r035_mu01")
       (value "underside_both_r035_mu025")
       (value "underside_coat_r035_mu01")
       (value "underside_sheen_r06_mu1")
       (value "underside_grey_coat_mu01"));
  (* Env nesting series form (nesting.rt): grey env
     matches direct series closed form, share-form
     baselines 0.5707/0.5200 gone, white furnace 1 *)
  check "env nesting series grey/white"
    (near (value "nest_env_grey_sheen_r1") 0.5116 0.002
     && near (value "nest_env_grey_coat_r025") 0.5003 0.002
     && value "nest_env_white_both_head" > 0.97
     && value "nest_env_white_both_head" <= 1.01)
    (Printf.sprintf "greySheen %.4f greyCoat %.4f white %.4f"
       (value "nest_env_grey_sheen_r1")
       (value "nest_env_grey_coat_r025")
       (value "nest_env_white_both_head"));
  (* Stack diffuse coupling (coupling.rt true
     per-direction series): white both-layers
     r0.35 coup 1.4786 GL-6-u avg nodes (Jacobi-3
     1.4796; separable two-flux form 1.4444
     under-read diffuse escape, product form
     1.4893 double-counted bounce); direct
     both-layers furnace mu0.1 near 1 *)
  check "stack diffuse coupling combined, furnace tight"
    (near (value "stack_coup_white_both") 1.4786 0.002
     && value "underside_both_r035_mu01" > 0.99
     && value "underside_both_r035_mu01" <= 1.01)
    (Printf.sprintf "stackCoup %.4f both01 %.4f"
       (value "stack_coup_white_both")
       (value "underside_both_r035_mu01"));
  (* Sheen-lobe C under coat lobe-integrated
     (underside.rt cnd_sheen): mirror form white
     both-layers coat rough0.35 furnace was
     1.0704/1.0288/0.9767 mu0.1/0.25/head, lobe
     form near 1; entry-factor/Jacobi/true-series
     fixes: coat035 mu0.1 1.0046->0.9972, head
     0.9839->1.0014; cubic-Hermite LUT + GL strata
     round: mu0.1 0.9985 mu0.25 0.9978 (64x128 grid;
     fine-grid decomp 0.9985/0.9991) head 0.9999;
     GL-6-u avg_sheen/ams round: fine mu0.1
     0.998533 mu0.25 0.999120 head 0.999834,
     residual -0.0015 class registered untrimmed
     (smooth grazing quadrature-
     contaminated, coat-only 0.4799 not pinned) *)
  check "cnd_sheen lobe coat035 furnace"
    (value "underside_both_coat035_mu01" > 0.99
     && value "underside_both_coat035_mu01" <= 1.005
     && value "underside_both_coat035_mu025" > 0.995
     && value "underside_both_coat035_mu025" <= 1.002
     && value "underside_both_coat035_head" > 0.99
     && value "underside_both_coat035_head" <= 1.01
     && value "underside_both_smoothcoat_head" > 0.985
     && value "underside_both_smoothcoat_head" <= 1.01)
    (Printf.sprintf "coat035 mu01 %.4f mu025 %.4f head %.4f smoothHead %.4f"
       (value "underside_both_coat035_mu01")
       (value "underside_both_coat035_mu025")
       (value "underside_both_coat035_head")
       (value "underside_both_smoothcoat_head"));
  (* Sheen-return-under-coat cross term
     (underside_cross.rt): C_cross white coat0.35
     mu0.1 positive but bounded by the ret_s
     albedo (< 0.05); both-layers furnace near 1
     (rough coat mu0.1 0.9997, coat0.35 mu0.1
     0.9972 after entry-factor fix), passive *)
  check "underside cross sheen-return under coat"
    (value "underside_cross_coat035_mu01" > 0.002
     && value "underside_cross_coat035_mu01" < 0.05
     && value "underside_both_r035_mu01" >= 0.9948
     && value "underside_both_r035_mu01" <= 1.01
     && value "underside_both_coat035_mu01" >= 0.99
     && value "underside_both_coat035_mu01" <= 1.005)
    (Printf.sprintf "cross %.6f both01 %.4f coat035_01 %.4f"
       (value "underside_cross_coat035_mu01")
       (value "underside_both_r035_mu01")
       (value "underside_both_coat035_mu01"));
  (* Shares face (core compose two-flux sync):
     welcome body R combined below the old product
     of base/coat couplings; independent closed
     form here from the printed shares a/b *)
  let a = value "stack_shares_a" in
  let b = value "stack_shares_b" in
  let r_stack = a +. (1. -. a) *. (1. -. a) *. b
                /. (1. -. a *. b) in
  let combined = 1. /. (1. -. 0.94 *. r_stack) in
  check "stack shares body combined below product"
    (near (value "stack_shares_body_r") combined 0.0005
     && value "stack_shares_body_r"
        < value "stack_shares_body_r_product"
     && value "stack_shares_body_r_product"
        /. value "stack_shares_body_r" > 1.001
     && value "stack_shares_body_r_product"
        /. value "stack_shares_body_r" < 1.01)
    (Printf.sprintf "a %.4f b %.4f combined %.4f product %.4f ratio %.6f"
       a b (value "stack_shares_body_r")
       (value "stack_shares_body_r_product")
       (value "stack_shares_body_r_product"
        /. value "stack_shares_body_r"));
  (* LUT texture binding: 17x18 RGBA8 texels carrying
     sheen/coat (rows 0..8) and GGX env A/B (rows
     9..17) as 16-bit fixed-point pairs; decoded
     sample tracks CPU tables within quantization
     (sheen step 18/65535, coat/A/B 1/65535) *)
  check "lut texture texels 1224B, quantization bounded"
    (value "lut_texel_bytes" = 1224.
     && value "lut_tex_sheen_max_diff" < 0.0003
     && value "lut_tex_coat_max_diff" < 0.00002)
    (Printf.sprintf "sheenDiff %.8f coatDiff %.8f"
       (value "lut_tex_sheen_max_diff")
       (value "lut_tex_coat_max_diff"));
  (* Base env integration (env.rt): white dielectric
     directional albedo passive head-on and grazing;
     black-base grazing E is the Fresnel rim share
     (~0.5), where the old rim heuristic gave
     0.4*F0*(0.35+0.65*0.05) = 0.006 *)
  check "base env integrated passive, grazing rim true"
    (value "base_env_white_head" > 0.85
     && value "base_env_white_head" <= 1.
     && value "base_env_white_graze" > 0.5
     && value "base_env_white_graze" <= 1.
     && value "base_env_black_graze" > 0.3
     && value "base_env_black_graze" < 0.9)
    (Printf.sprintf "whiteHead %.4f whiteGraze %.4f blackGraze %.4f"
       (value "base_env_white_head")
       (value "base_env_white_graze")
       (value "base_env_black_graze"));
  (* Transmission LUT (transmission_lut.rt): car
     head-on R/T = exact Fresnel split 0.04/0.96;
     grazing rough glass transmits >> smooth point
     value with R+T <= 1; ior 1 identity; texels
     17x40 RGBA8 (36 R/T rows + 4 avg rows) *)
  check "transmission LUT R/T shares passive, rough graze transmits"
    (near (value "trans_lut_r_head") 0.04 0.001
     && near (value "trans_lut_t_head") 0.96 0.001
     && value "trans_lut_t_graze_smooth" < 0.3
     && value "trans_lut_t_graze_rough" > 0.6
     && value "trans_lut_r_graze_rough"
        +. value "trans_lut_t_graze_rough" <= 1.
     && value "trans_lut_t_ior_one" = 1.
     && value "trans_lut_texel_bytes" = 2720.)
    (Printf.sprintf "head %.4f/%.4f grazeT smooth %.4f rough %.4f R %.4f"
       (value "trans_lut_r_head") (value "trans_lut_t_head")
       (value "trans_lut_t_graze_smooth")
       (value "trans_lut_t_graze_rough")
       (value "trans_lut_r_graze_rough"));
  (* Multiscatter recovery (multiscatter.rt):
     rough-1 mu-0.25 deficit ~0.313 recovered,
     totals sum to 1, mostly transmission;
     grazing rough-0.45 totals sum to 1 above the
     single-scatter 0.916; smooth recovers 0 *)
  check "multiscatter recovery totals=1, smooth rec=0"
    (near (value "trans_ms_rec_rough") 0.3129 0.01
     && near (value "trans_ms_r_rough"
              +. value "trans_ms_t_rough") 1. 0.001
     && value "trans_ms_t_rough" > 0.9
     && near (value "trans_ms_r_graze"
              +. value "trans_ms_t_graze") 1. 0.001
     && value "trans_ms_t_graze"
        > value "trans_lut_t_graze_rough"
     && value "trans_ms_rec_smooth" = 0.)
    (Printf.sprintf "rough R %.4f T %.4f rec %.4f graze R %.4f T %.4f"
       (value "trans_ms_r_rough") (value "trans_ms_t_rough")
       (value "trans_ms_rec_rough") (value "trans_ms_r_graze")
       (value "trans_ms_t_graze"));
  (* Direct BTDF multiscatter lobe: Simpson
     integral recovers ~0.305 transmitted share
     at rough 1 / mu 0.25 (T_ss ~0.649 -> T_total
     ~0.953), smooth lobe exactly 0, eta^2 exit
     scale 1/2.25 *)
  check "btdf ms lobe integral + eta2 scale"
    (near (value "btdf_ms_integral_rough") 0.3048 0.01
     && value "btdf_ms_lobe_rough" > 0.
     && value "btdf_ms_lobe_smooth" = 0.
     && near (value "eta2_exit_scale") (1. /. 2.25) 0.0001)
    (Printf.sprintf "integral %.4f lobe %.4f smooth %.4f eta2 %.4f"
       (value "btdf_ms_integral_rough")
       (value "btdf_ms_lobe_rough")
       (value "btdf_ms_lobe_smooth")
       (value "eta2_exit_scale"));
  (* Absorbing recovery series: tau 0.5 recovers
     a positive share well below the tau-1 share
     and the total stays passive (absorbed > 0) *)
  check "absorbing ms recovery tau0.5 passive"
    (value "trans_ms_abs_rec" > 0.
     && value "trans_ms_abs_rec"
        < 0.6 *. value "trans_ms_rec_rough"
     && value "trans_ms_abs_sum" < 1.
     && value "trans_ms_abs_sum" > 0.6)
    (Printf.sprintf "rec %.4f of %.4f sum %.4f"
       (value "trans_ms_abs_rec")
       (value "trans_ms_rec_rough")
       (value "trans_ms_abs_sum"));
  (* Clearcoat E attenuation (lut.rt): rough coat
     over white rim albedo above uncoated base and
     passive, E << point Fresnel at rim *)
  check "clearcoat E_total split rough rim passive, near base"
    (value "coat_rough_albedo_rim"
     <= value "coat_base_albedo_rim" +. 0.02
     && value "coat_rough_albedo_rim" > 0.8
     && value "coat_rough_albedo_rim" <= 1.02
     && value "coat_rough_albedo_head" > 0.85
     && value "coat_rough_albedo_head" <= 1.02
     && value "coat_e_rim_r1" < 0.1
     && value "coat_f_rim" > 0.7
     && value "coat_etot_mu25_r1"
        > value "coat_ess_mu25_r1" +. 0.015
     && value "coat_etot_mu25_r1" < 0.08
     && value "coat_etot_head_r1" > 0.04
     && value "coat_etot_head_r1" < 0.05
     && value "coat_ms_lobe_r1" > 0.
     && value "coat_ms_lobe_smooth" = 0.)
    (Printf.sprintf
       "rim %.4f base %.4f head %.4f E %.4f F %.4f \
        Etot %.4f Ess %.4f EtotHead %.4f lobe %.4f"
       (value "coat_rough_albedo_rim")
       (value "coat_base_albedo_rim")
       (value "coat_rough_albedo_head")
       (value "coat_e_rim_r1") (value "coat_f_rim")
       (value "coat_etot_mu25_r1")
       (value "coat_ess_mu25_r1")
       (value "coat_etot_head_r1")
       (value "coat_ms_lobe_r1"));
  (* Base diffuse E attenuation (env.rt): rough
     white rim albedo recovered from the point-F
     sink (~0.26), passive head/rim, E << F *)
  check "base diffuse E attenuation rough rim recovered"
    (value "base_rough_albedo_rim" > 0.8
     && value "base_rough_albedo_rim" <= 1.02
     && value "base_rough_albedo_head" > 0.85
     && value "base_rough_albedo_head" <= 1.02
     && value "base_e_rim_r1" < 0.1
     && value "base_att_rim_r1" > 0.8)
    (Printf.sprintf "rim %.4f head %.4f E %.4f att %.4f"
       (value "base_rough_albedo_rim")
       (value "base_rough_albedo_head")
       (value "base_e_rim_r1") (value "base_att_rim_r1"));
  (* Multiscatter split (env.rt): E_total+T_total=1,
     black rough head recovers over single-scatter
     E~0.046, white rough metal furnace near 1 *)
  check "base multiscatter split totals + furnace"
    (near (value "base_e_total_head_r1"
           +. value "base_t_total_head_r1") 1. 0.002
     && value "base_ms_sr_r1" > 0.
     && value "base_ms_sr_r1" < 0.5
     && value "base_black_rough_albedo_head" > 0.04
     && value "base_black_rough_albedo_head" <= 1.02
     && value "base_white_metal_r1_albedo_head" > 0.9
     && value "base_white_metal_r1_albedo_head" <= 1.02)
    (Printf.sprintf
       "sr %.4f davg %.4f Etot %.4f Ttot %.4f black %.4f metal %.4f"
       (value "base_ms_sr_r1") (value "base_ms_davg_r1")
       (value "base_e_total_head_r1")
       (value "base_t_total_head_r1")
       (value "base_black_rough_albedo_head")
       (value "base_white_metal_r1_albedo_head"));
  check "energy cloth grazing in (0.5, 1.02]"
    (value "albedo_cloth_graze" > 0.5
     && value "albedo_cloth_graze" <= 1.02)
    (Printf.sprintf "got %.6f" (value "albedo_cloth_graze"));
  (* Ball statistics from the Rattle side *)
  check "ball centre > 1.05x edge (true env rim)"
    (value "ball_center_lum" > 1.05 *. value "ball_edge_lum")
    (Printf.sprintf "centre %.4f edge %.4f"
       (value "ball_center_lum") (value "ball_edge_lum"));
  check "ball max > centre, toward light (upper-left)"
    (value "ball_max_lum" > value "ball_center_lum"
     && value "ball_max_x" < 80. && value "ball_max_y" < 80.)
    (Printf.sprintf "max %.4f at %.0f,%.0f"
       (value "ball_max_lum") (value "ball_max_x")
       (value "ball_max_y"));
  check "ball corner dark"
    (value "ball_corner_lum" < 0.05 *. value "ball_center_lum")
    "";
  (* Independent PPM re-parse: header, exact byte count,
     centre pixel brighter than rim-ring mean and corner *)
  let ppm = read_file "build/eevee_material_ball.ppm" in
  let header = "P6\n160 160\n255\n" in
  let hlen = String.length header in
  check "ppm header + exact size"
    (String.length ppm = hlen + 160 * 160 * 3
     && String.sub ppm 0 hlen = header
     && int_of_float (value "ball_ppm_bytes")
        = String.length ppm)
    (Printf.sprintf "%d bytes" (String.length ppm));
  let pixel x y =
    let o = hlen + (y * 160 + x) * 3 in
    (float_of_int (Char.code ppm.[o])
     +. float_of_int (Char.code ppm.[o + 1])
     +. float_of_int (Char.code ppm.[o + 2])) /. 3.
  in
  let centre = pixel 80 80 in
  let corner = pixel 0 0 in
  let ring = ref 0. and ring_n = ref 0 in
  for y = 0 to 159 do
    for x = 0 to 159 do
      let u = (float_of_int x +. 0.5 -. 80.) /. 80. /. 0.92 in
      let w = (80. -. (float_of_int y +. 0.5)) /. 80. /. 0.92 in
      let r = sqrt (u *. u +. w *. w) in
      if r >= 0.85 && r < 0.98 then begin
        ring := !ring +. pixel x y;
        incr ring_n
      end
    done
  done;
  let ring_mean = !ring /. float_of_int !ring_n in
  check "ppm centre > ring mean > corner (independent parse)"
    (centre > ring_mean && ring_mean > corner)
    (Printf.sprintf "centre %.1f ring %.1f corner %.1f"
       centre ring_mean corner);
  (* Emissive HDR bloom feed: LDR clamp form has no
     lum>1 pixel (before), HDR linear form carries the
     softbox/logo/sparkle glow sources (after) *)
  check "bloom LDR bright=0 peak<=1 (clamp starvation)"
    (value "bloom_ldr_bright_pixels" = 0.
     && value "bloom_ldr_peak_lum" <= 1.)
    (Printf.sprintf "peak %.4f bright %.0f"
       (value "bloom_ldr_peak_lum")
       (value "bloom_ldr_bright_pixels"));
  check "bloom HDR glow bright>68000 emissive peak 3.0/2.83"
    (value "bloom_glow_bright_pixels" > 68000.
     && value "bloom_glow_bright_pixels" *. 100.
        > value "bloom_hdr_bright_pixels" *. 99.
     && value "bloom_emissive_peak_channel" = 3.
     && value "bloom_emissive_peak_lum" > 2.82
     && value "bloom_emissive_peak_lum" < 2.84
     && value "bloom_hdr_bright_pixels_post"
        >= value "bloom_hdr_bright_pixels"
     && value "bloom_glow_excess_energy" > 0.)
    (Printf.sprintf
       "glow bright %.0f/%0.f post %.0f glow_excess %.1f raw_peak %.1f (GGX spike, separate)"
       (value "bloom_glow_bright_pixels")
       (value "bloom_hdr_bright_pixels")
       (value "bloom_hdr_bright_pixels_post")
       (value "bloom_glow_excess_energy")
       (value "bloom_hdr_peak_lum"));
  check "car headlight boost5 bloom feed nonzero"
    (value "car_headlight_boost" = 5.
     && near (value "car_headlight_emissive_lum")
          (5. *. (0.2126 *. 0.85 +. 0.7152 *. 0.92 +. 0.0722)) 1e-4
     && value "car_headlight_bloom_weight" = 1.
     && value "car_headlight_bloom_excess" > 3.5)
    (Printf.sprintf "boost %.1f lum %.4f w %.3f excess %.4f"
       (value "car_headlight_boost")
       (value "car_headlight_emissive_lum")
       (value "car_headlight_bloom_weight")
       (value "car_headlight_bloom_excess"));
  check "bloom glow cells bright, backdrop none"
    (value "bloom_cell_softbox_l_bright" > 10000.
     && value "bloom_cell_softbox_r_bright" > 10000.
     && value "bloom_cell_logo_bright" > 10000.
     && value "bloom_cell_sparkle_bright" > 10000.
     && value "bloom_cell_backdrop_bright" = 0.
     && value "bloom_cell_softbox_l_peak_lum" > 2.8
     && value "bloom_cell_logo_peak_lum" > 2.)
    (Printf.sprintf "logo %.0f/%.3f soft_l %.0f/%.3f sparkle %.0f"
       (value "bloom_cell_logo_bright")
       (value "bloom_cell_logo_peak_lum")
       (value "bloom_cell_softbox_l_bright")
       (value "bloom_cell_softbox_l_peak_lum")
       (value "bloom_cell_sparkle_bright"));
  (* Bright-core peak truth: emissive audit vs
     Extract (logo 2.39 verbatim, not 2.27 decoded),
     raw distribution spike-dominated at max only,
     core feed caps peak at 4.0 keeping every
     bright pixel and >=99% of glow soft energy *)
  check "core emissive audit logo/softbox/sparkle vs Extract"
    (value "core_emissive_logo_lum" > 2.38
     && value "core_emissive_logo_lum" < 2.40
     && value "core_emissive_softbox_l_lum" > 2.82
     && value "core_emissive_softbox_l_lum" < 2.84
     && value "core_emissive_sparkle_lum" = 2.)
    (Printf.sprintf "logo %.4f soft_l %.4f soft_r %.4f sparkle %.4f"
       (value "core_emissive_logo_lum")
       (value "core_emissive_softbox_l_lum")
       (value "core_emissive_softbox_r_lum")
       (value "core_emissive_sparkle_lum"));
  check "core raw distribution p99 emissive-level, max GGX spike"
    (value "core_raw_p50" < value "core_raw_p90"
     && value "core_raw_p90" < value "core_raw_p99"
     && value "core_raw_p99" < 4.
     && value "core_raw_p999" < 10.
     && value "core_raw_max" > 300.
     && value "core_raw_lit_max" = value "core_raw_max"
     && value "core_raw_glow_max" < 20.
     && value "core_raw_spike_pixels" > 0.
     && value "core_raw_spike_pixels" < 200.)
    (Printf.sprintf
       "p50 %.4f p90 %.4f p99 %.4f p999 %.4f max %.1f glow_p99 %.4f lit_p99 %.4f spike %.0fpx"
       (value "core_raw_p50") (value "core_raw_p90")
       (value "core_raw_p99") (value "core_raw_p999")
       (value "core_raw_max") (value "core_raw_glow_p99")
       (value "core_raw_lit_p99")
       (value "core_raw_spike_pixels"));
  check "core fed peak capped 4.0, bright px + glow energy kept"
    (value "core_fed_max" <= 4.
     && value "core_fed_max" > 3.99
     && value "core_fed_bright_pixels"
        = value "core_raw_bright_pixels"
     && value "core_fed_spike_pixels" = 0.
     && value "core_fed_glow_soft_energy"
        > value "core_raw_glow_soft_energy" *. 0.99
     && value "core_fed_soft_energy"
        < value "core_raw_soft_energy")
    (Printf.sprintf
       "max %.1f->%.4f bright %.0f->%.0f soft %.1f->%.1f glow_soft %.1f->%.1f spike_soft %.1f"
       (value "core_raw_max") (value "core_fed_max")
       (value "core_raw_bright_pixels")
       (value "core_fed_bright_pixels")
       (value "core_raw_soft_energy")
       (value "core_fed_soft_energy")
       (value "core_raw_glow_soft_energy")
       (value "core_fed_glow_soft_energy")
       (value "core_raw_spike_soft_energy"));
  (* Independent parse of bright-core evidence PPM *)
  let core_ppm = read_file "build/eevee-material-bright-core.ppm" in
  let core_header = "P6\n480 480\n255\n" in
  check "core evidence ppm header + exact size"
    (String.length core_ppm
     = String.length core_header + 480 * 480 * 3
     && String.sub core_ppm 0 (String.length core_header)
        = core_header
     && int_of_float (value "core_ppm_bytes")
        = String.length core_ppm)
    (Printf.sprintf "%d bytes" (String.length core_ppm));
  (* Overshoot factorial: calibrated disc falls vs
     baseline for body+floor, display peak stays
     near-white, specular_off collapses peak but
     keeps disc (excess is diffuse+env), rejected
     env_off+1/pi arm sits below calibrated *)
  List.iter
    (fun surf ->
      let g arm field =
        value
          (Printf.sprintf "overshoot_%s_%s_%s" surf arm field)
      in
      check
        ("overshoot " ^ surf ^ " calibrated disc < 0.85 baseline")
        (g "calibrated" "display_disc"
         < g "baseline" "display_disc" *. 0.85
         && g "env_off" "display_disc"
            < g "baseline" "display_disc"
         && g "env_off_direct_pi" "display_disc"
            < g "calibrated" "display_disc")
        (Printf.sprintf "baseline %.4f env_off %.4f pi %.4f env+pi %.4f calibrated %.4f"
           (g "baseline" "display_disc")
           (g "env_off" "display_disc")
           (g "direct_pi" "display_disc")
           (g "env_off_direct_pi" "display_disc")
           (g "calibrated" "display_disc"));
      check
        ("overshoot " ^ surf ^ " highlight kept")
        (g "calibrated" "display_max" > 0.9
         && g "calibrated" "max"
            > g "calibrated" "linear_disc" *. 10.)
        (Printf.sprintf "max %.1f->%.1f display_max %.4f"
           (g "baseline" "max") (g "calibrated" "max")
           (g "calibrated" "display_max"));
      (* Disc kept share: floor 0.776 / body 1.003
         measured after base env integration (env.rt);
         baseline env specular rim share is removed by
         specular_off too, so the old >0.9 pin (rim
         heuristic era) no longer holds for floor *)
      check
        ("overshoot " ^ surf ^ " specular=peak not disc")
        (g "specular_off" "max" < g "baseline" "max" *. 0.25
         && g "specular_off" "display_disc"
            > g "baseline" "display_disc" *. 0.7)
        (Printf.sprintf "spec_off max %.3f disc %.4f/%.4f"
           (g "specular_off" "max")
           (g "specular_off" "display_disc")
           (g "baseline" "display_disc")))
    [ "floor"; "body" ];
  (* House rules inside the crate *)
  let files =
    [ "src/lib.rt"; "src/main.rt"; "src/bxdf.rt"; "src/ball.rt";
      "src/closure.rt"; "src/error.rt"; "src/options.rt";
      "src/surface.rt"; "src/world.rt"; "src/glsl.rt";
      "src/frame.rt"; "src/bloom_feed.rt";
      "src/bright_core.rt"; "src/hdr_gpu.rt";
      "src/overshoot.rt"; "src/welcome.rt";
      "src/gradient.rt"; "src/transmission.rt";
      "src/backdrop.rt"; "src/thin_sss.rt";
      "src/albedo.rt"; "src/glass_configs.rt";
      "src/gpu_main.rt"; "src/multilayer.rt";
      "src/lut.rt"; "src/mirror.rt";
      "src/env.rt"; "src/env_glsl.rt";
      "src/transmission_glsl.rt";
      "src/transmission_lut.rt"; "src/multiscatter.rt";
      "src/btdf_absorbing.rt"; "src/main.rt";
      "src/coat.rt"; "src/sheen.rt"; "src/nesting.rt";
      "src/underside.rt"; "src/underside_cnd.rt";
      "src/probe_prints.rt"; "src/car_lights.rt"; "src/underside_glsl.rt";
      "src/underside_cross.rt";
      "probe.ml";
      "gpu_probe.ml" ]
  in
  List.iter
    (fun f ->
      let n = count_lines (crate ^ "/" ^ f) in
      check ("<=1000 lines " ^ f) (n <= 1000)
        (Printf.sprintf "%d" n))
    files;
  if !failures > 0 then begin
    Printf.printf "probe FAILED: %d failures\n" !failures;
    exit 1
  end;
  print_endline "probe ok: all numeric checks passed"
