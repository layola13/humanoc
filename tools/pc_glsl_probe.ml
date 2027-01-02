(* pc_glsl_probe.ml -- empirical GLSL compilation-path probe for
   hb_pc_graphics (line5, playcanvas branch).

   Why: chunk bodies + conditional preprocessing landed as text
   assembly, but shader compilation is registered blocked
   (crates/hb_pc_graphics/src/backend.rt BLOCKED_ITEMS +
   COMPILE_PATHS, docs/PC_GRAPHICS.md). This tool re-checks that
   claim on the current machine instead of trusting the doc:

   1. Census: glslangValidator / glslc / spirv-val / tint / naga
      in PATH; SwiftShader Vulkan ICD; Chromium ANGLE
      libEGL/libGLESv2; Mesa libGL/libGLX + swrast; Xvfb; cc.
   2. Real compile: the one path found usable on 2026-12-31 is
      Mesa GLX (llvmpipe, OpenGL ES 3.2) under Xvfb. A minimal
      C harness is GENERATED into build/pc-glsl-probe/ (build/
      is gitignored; no .c file enters the tree -- OCaml glue
      driving the system toolchain, same shape as driving bob /
      rattle; the production home for GL/Vulkan externs stays
      hb_gpu per AGENTS.md extern isolation). It compiles a
      vertex + fragment GLSL ES 3.00 pair and must REJECT a bad
      fragment with a driver log (negative probe).

   Honest scope: Mesa compiles GLSL for a GL context. It emits
   no SPIR-V for the hb_gpu Vulkan face, so a green probe is a
   validation oracle for assembled PlayCanvas GLSL, NOT a wired
   shader compiler; Shader.ready stays false. SwiftShader is a
   SPIR-V executor, ANGLE here exports nothing usable, and
   glslang-class tools are absent -- the census prints each.

   Usage:
     ocaml tools/pc_glsl_probe.ml [--vert FILE] [--frag FILE]
   --vert/--frag replace the built-in positive samples (feed it
   preprocessor-assembled sources); the negative sample is
   always the built-in bad fragment.
   Exit: 0 = Mesa path compiles + negative rejected;
         3 = BLOCKED (cc/Xvfb/Mesa missing, loud);
         1 = compile verdict mismatch. *)

#load "unix.cma";;

let work_dir = "build/pc-glsl-probe"

let file_exists p = try ignore (Unix.stat p); true with _ -> false

let in_path name =
  match Sys.getenv_opt "PATH" with
  | None -> None
  | Some path ->
      let dirs = String.split_on_char ':' path in
      let rec go = function
        | [] -> None
        | d :: rest ->
            let p = (if d = "" then "." else d) ^ "/" ^ name in
            if file_exists p then Some p else go rest
      in
      go dirs

let census () =
  let tools =
    [ "glslangValidator"; "glslc"; "spirv-val"; "tint"; "naga";
      "Xvfb"; "xvfb-run"; "cc" ]
  in
  List.iter
    (fun t ->
       Printf.printf "census tool %-18s %s\n%!" t
         (match in_path t with
          | Some p -> p
          | None -> "ABSENT"))
    tools;
  let files =
    [ ("/opt/meta-chromium/vk_swiftshader_icd.json",
       "SwiftShader Vulkan ICD (SPIR-V executor, not a GLSL compiler)");
      ("/opt/meta-chromium/libEGL.so", "Chromium ANGLE libEGL");
      ("/opt/meta-chromium/libGLESv2.so", "Chromium ANGLE libGLESv2");
      ("/usr/lib/x86_64-linux-gnu/libGL.so.1", "Mesa libGL");
      ("/usr/lib/x86_64-linux-gnu/libGLX.so.0", "Mesa libGLX");
      ("/usr/lib/x86_64-linux-gnu/dri/swrast_dri.so",
       "Mesa swrast/llvmpipe DRI driver") ]
  in
  List.iter
    (fun (p, what) ->
       Printf.printf "census file %-52s %s (%s)\n%!" p
         (if file_exists p then "present" else "ABSENT") what)
    files

let read_file p =
  let ic = open_in_bin p in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic;
  s

let write_file p s =
  let oc = open_out_bin p in
  output_string oc s;
  close_out oc

(* Built-in positive samples: PlayCanvas WebGL2 shape after
   preprocessing (defines resolved, includes inlined). The
   fragment mirrors the gammaPS/decodePS assembled form
   (chunk_bodies_post.rt) wrapped in a main; it is a sample,
   not a second source of truth for the chunk body. *)
let sample_vert =
  "#version 300 es\n\
   layout(location = 0) in vec3 vertex_position;\n\
   uniform mat4 matrix_model;\n\
   uniform mat4 matrix_viewProjection;\n\
   out vec3 vPositionW;\n\
   void main(void) {\n\
   \  vec4 posW = matrix_model * vec4(vertex_position, 1.0);\n\
   \  vPositionW = posW.xyz;\n\
   \  gl_Position = matrix_viewProjection * posW;\n\
   }\n"

let sample_frag =
  "#version 300 es\n\
   precision highp float;\n\
   in vec3 vPositionW;\n\
   layout(location = 0) out vec4 pc_fragColor;\n\
   float decodeGamma(float raw) {\n\
   \  return raw <= 0.04045 ? raw * 0.0773993808\n\
   \                        : pow(raw * 0.9478672986 + 0.0521327014, 2.4);\n\
   }\n\
   vec3 gammaCorrectInput(vec3 color) {\n\
   \  return vec3(decodeGamma(color.r), decodeGamma(color.g),\n\
   \              decodeGamma(color.b));\n\
   }\n\
   void main(void) {\n\
   \  vec3 color = gammaCorrectInput(abs(normalize(vPositionW)));\n\
   \  pc_fragColor = vec4(color, 1.0);\n\
   }\n"

let sample_bad =
  "#version 300 es\n\
   precision mediump float;\n\
   layout(location = 0) out vec4 pc_fragColor;\n\
   void main(void) { pc_fragColor = vec4(nonexistent_symbol); }\n"

(* Generated harness: dlopen Mesa GLX, GLES 3.0 context on the
   Xvfb root window, compile argv[1]=vert argv[2]=frag
   argv[3]=bad-frag, print one COMPILE line each plus driver
   identity. Exit 0 iff vert+frag compile and bad is rejected. *)
let harness_c = {|
#include <stdio.h>
#include <stdlib.h>
#include <dlfcn.h>
typedef unsigned int GLuint;
typedef int GLint;
typedef char GLchar;
typedef struct _XDisplay Display;
static char *slurp(const char *path) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    fseek(f, 0, SEEK_SET);
    char *buf = malloc(n + 1);
    if (fread(buf, 1, n, f) != (size_t)n) { fclose(f); return NULL; }
    buf[n] = 0;
    fclose(f);
    return buf;
}
static void *sym(void *h, const char *n) {
    void *p = dlsym(h, n);
    if (!p) printf("MISSING symbol %s\n", n);
    return p;
}
static int compile_one(void *gl, unsigned int stage, const char *src,
                       const char *label) {
    GLuint (*create)(unsigned int) = sym(gl, "glCreateShader");
    void (*source)(GLuint, GLint, const GLchar *const *,
                   const GLint *) = sym(gl, "glShaderSource");
    void (*compile)(GLuint) = sym(gl, "glCompileShader");
    void (*getiv)(GLuint, unsigned int, GLint *) =
        sym(gl, "glGetShaderiv");
    void (*getlog)(GLuint, GLint, GLint *, GLchar *) =
        sym(gl, "glGetShaderInfoLog");
    if (!create || !source || !compile || !getiv) return -1;
    GLuint s = create(stage);
    source(s, 1, &src, NULL);
    compile(s);
    GLint ok = 0;
    getiv(s, 0x8B81 /* GL_COMPILE_STATUS */, &ok);
    char log[1024] = {0};
    if (getlog) getlog(s, sizeof log - 1, NULL, log);
    printf("COMPILE %s status=%d log=[%.200s]\n", label, ok, log);
    return ok;
}
int main(int argc, char **argv) {
    if (argc != 4) { printf("usage: harness vert frag bad\n"); return 2; }
    char *vs = slurp(argv[1]);
    char *fs = slurp(argv[2]);
    char *bad = slurp(argv[3]);
    if (!vs || !fs || !bad) { printf("cannot read shader files\n"); return 2; }
    void *x11 = dlopen("libX11.so.6", RTLD_NOW);
    void *gl = dlopen("libGL.so.1", RTLD_NOW);
    if (!x11 || !gl) { printf("dlopen failed: %s\n", dlerror()); return 2; }
    Display *(*xopen)(const char *) = sym(x11, "XOpenDisplay");
    void *(*choosefb)(Display *, int, const int *, int *) =
        sym(gl, "glXChooseFBConfig");
    void *(*getproc)(const char *) = sym(gl, "glXGetProcAddressARB");
    int (*makecur)(Display *, unsigned long, void *) =
        sym(gl, "glXMakeCurrent");
    unsigned long (*rootwin)(Display *, int) = sym(x11, "XRootWindow");
    int (*defscreen)(Display *) = sym(x11, "XDefaultScreen");
    if (!xopen || !choosefb || !getproc || !makecur) return 2;
    void *(*mkctx)(Display *, void *, void *, int, const int *) =
        getproc("glXCreateContextAttribsARB");
    if (!mkctx) { printf("no glXCreateContextAttribsARB\n"); return 2; }
    Display *dpy = xopen(NULL);
    if (!dpy) { printf("XOpenDisplay failed (DISPLAY?)\n"); return 2; }
    int scr = defscreen(dpy);
    /* GLX_RENDER_TYPE/GLX_RGBA_BIT, GLX_DRAWABLE_TYPE/GLX_WINDOW_BIT,
       GLX_DOUBLEBUFFER=5 */
    int fb_attr[] = {0x8011, 0x1, 0x8010, 0x1, 5, 0, 0};
    int nfb = 0;
    void **fbs = choosefb(dpy, scr, fb_attr, &nfb);
    if (!fbs || nfb == 0) { printf("no FBConfig\n"); return 2; }
    /* GLES 3.0: major 0x2091, minor 0x2092, profile mask 0x9126,
       ES profile bit 0x4 */
    int ctx_attr[] = {0x2091, 3, 0x2092, 0, 0x9126, 0x4, 0};
    void *ctx = mkctx(dpy, fbs[0], NULL, 1, ctx_attr);
    if (!ctx) { printf("GLES3 context creation failed\n"); return 2; }
    if (!makecur(dpy, rootwin(dpy, scr), ctx)) {
        printf("glXMakeCurrent failed\n");
        return 2;
    }
    const unsigned char *(*getstr)(unsigned int) = sym(gl, "glGetString");
    if (getstr)
        printf("DRIVER version=[%s] renderer=[%s] glsl=[%s]\n",
               getstr(0x1F02), getstr(0x1F01), getstr(0x8B8C));
    int a = compile_one(gl, 0x8B31, vs, "vertex");
    int b = compile_one(gl, 0x8B30, fs, "fragment");
    int c = compile_one(gl, 0x8B30, bad, "bad-fragment");
    int ok = (a == 1 && b == 1 && c == 0);
    printf("HARNESS verdict=%s\n", ok ? "COMPILES" : "MISMATCH");
    return ok ? 0 : 1;
}
|}

let run cmd =
  Printf.printf "+ %s\n%!" cmd;
  Sys.command cmd

let () =
  let vert_file = ref None in
  let frag_file = ref None in
  let args = Array.to_list Sys.argv |> List.tl in
  let rec parse = function
    | [] -> ()
    | "--vert" :: f :: rest -> vert_file := Some f; parse rest
    | "--frag" :: f :: rest -> frag_file := Some f; parse rest
    | other :: _ ->
        Printf.eprintf "pc_glsl_probe: unknown argument %s\n" other;
        exit 2
  in
  parse args;
  census ();
  let missing =
    List.filter
      (fun t -> in_path t = None)
      [ "cc"; "xvfb-run" ]
  in
  let mesa =
    file_exists "/usr/lib/x86_64-linux-gnu/libGL.so.1"
    && file_exists "/usr/lib/x86_64-linux-gnu/dri/swrast_dri.so"
  in
  if missing <> [] || not mesa then begin
    Printf.printf
      "BLOCKED: Mesa GLX compile path unavailable (missing: %s; \
       mesa libs: %s). Shader compilation stays blocked; no \
       fallback compiler is claimed.\n%!"
      (String.concat "," missing)
      (if mesa then "present" else "ABSENT");
    print_endline "PROBE_RESULT=blocked";
    exit 3
  end;
  ignore (run ("mkdir -p " ^ Filename.quote work_dir));
  let harness_c_path = work_dir ^ "/glx_harness.c" in
  let harness = work_dir ^ "/glx_harness" in
  write_file harness_c_path harness_c;
  write_file (work_dir ^ "/probe.vert")
    (match !vert_file with
     | Some f -> read_file f
     | None -> sample_vert);
  write_file (work_dir ^ "/probe.frag")
    (match !frag_file with
     | Some f -> read_file f
     | None -> sample_frag);
  write_file (work_dir ^ "/probe_bad.frag") sample_bad;
  let cc_code =
    run
      (Printf.sprintf "cc -O1 -o %s %s -ldl"
         (Filename.quote harness)
         (Filename.quote harness_c_path))
  in
  if cc_code <> 0 then begin
    Printf.printf "BLOCKED: cc failed to build the probe harness\n%!";
    print_endline "PROBE_RESULT=blocked";
    exit 3
  end;
  let code =
    run
      (Printf.sprintf
         "xvfb-run -a -s '-screen 0 640x480x24' %s %s %s %s"
         (Filename.quote harness)
         (Filename.quote (work_dir ^ "/probe.vert"))
         (Filename.quote (work_dir ^ "/probe.frag"))
         (Filename.quote (work_dir ^ "/probe_bad.frag")))
  in
  if code = 0 then begin
    print_endline
      "PROBE_RESULT=mesa-glx-compiles (validation oracle only; \
       no SPIR-V, Shader.ready stays false)";
    exit 0
  end else begin
    Printf.printf
      "MISMATCH: harness exit %d; Mesa path did not compile the \
       positive samples and/or reject the bad one\n%!" code;
    print_endline "PROBE_RESULT=mismatch";
    exit 1
  end
