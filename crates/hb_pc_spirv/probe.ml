(* hb_pc_spirv probe driver (OCaml 4.14.1 glue only).

   1. Compile the crate standalone with rattle --unproved
      against the precompiled std (tools/rattle_std.ml, user
      rule 2026-12-31) and run its selftest.
   2. Emit the proof modules (fullscreen vertex + solid
      fragment .spv) and the GLSL-subset-lowered
      lit-minimal pair (glsl.vert/glsl.frag .spv) into
      build/pc-spirv-probe/ (gitignored; generated .spv
      never enters the tree). Both pairs go through the
      SwiftShader harness in step 3.
   3. SwiftShader loadability: generate a minimal Vulkan C
      harness into build/pc-spirv-probe/ (same shape as
      tools/pc_glsl_probe.ml: OCaml driving the system
      toolchain, no .c in the tree, production Vulkan externs
      stay in hb_gpu per AGENTS.md), compile with cc against
      libvulkan.so.1, and run it with VK_ICD_FILENAMES pinned
      to the SwiftShader ICD. The harness must create shader
      modules + a graphics pipeline from the emitted words
      and must REJECT a corrupted fragment module (negative
      probe). This proves the emitter's words load and link
      in a real SPIR-V executor; it is not acceptance
      evidence (bob traced remains sole truth, GPU frames
      never enter preview/ledger).

   Usage from repo root: ocaml -I tools crates/hb_pc_spirv/probe.ml
   Exit: 0 selftest + SwiftShader load + negative rejected;
         3 BLOCKED (cc/libvulkan/SwiftShader ICD missing, loud);
         1 verdict mismatch. *)
#load "unix.cma";;
#use "rattle_std.ml";;
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let lib = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
          ^ "/library"
let work_dir = "build/pc-spirv-probe"
let icd = "/opt/meta-chromium/vk_swiftshader_icd.json"
let libvulkan = "/usr/lib/x86_64-linux-gnu/libvulkan.so.1"

let file_exists p = try ignore (Unix.stat p); true with _ -> false

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  Sys.command (String.concat " " (List.map Filename.quote args))

let write_file path content =
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let c_harness = {|
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <sys/wait.h>
typedef void* Handle;
typedef int32_t VkResult;
extern VkResult vkCreateInstance(const void*, const void*, Handle*);
extern VkResult vkEnumeratePhysicalDevices(Handle, uint32_t*, Handle*);
extern void vkGetPhysicalDeviceQueueFamilyProperties(Handle, uint32_t*, void*);
extern VkResult vkCreateDevice(Handle, const void*, const void*, Handle*);
extern VkResult vkCreateShaderModule(Handle, const void*, const void*, Handle*);
extern VkResult vkCreateDescriptorSetLayout(Handle, const void*, const void*, Handle*);
extern VkResult vkCreatePipelineLayout(Handle, const void*, const void*, Handle*);
extern void vkDestroyDescriptorSetLayout(Handle, Handle, const void*);
extern VkResult vkCreateRenderPass(Handle, const void*, const void*, Handle*);
extern VkResult vkCreateGraphicsPipelines(Handle, Handle, uint32_t, const void*, const void*, Handle*);
extern void vkDestroyPipeline(Handle, Handle, const void*);
extern void vkDestroyRenderPass(Handle, Handle, const void*);
extern void vkDestroyPipelineLayout(Handle, Handle, const void*);
extern void vkDestroyShaderModule(Handle, Handle, const void*);
extern void vkDestroyDevice(Handle, const void*);
extern void vkDestroyInstance(Handle, const void*);

static uint32_t* read_spv(const char* path, size_t* out_words) {
    FILE* f = fopen(path, "rb");
    if (!f) { fprintf(stderr, "cannot open %s\n", path); exit(2); }
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    fseek(f, 0, SEEK_SET);
    if (n <= 0 || n % 4 != 0) { fprintf(stderr, "bad spv size %ld\n", n); exit(2); }
    uint32_t* buf = malloc(n);
    if (fread(buf, 1, n, f) != (size_t)n) { fprintf(stderr, "short read\n"); exit(2); }
    fclose(f);
    *out_words = n / 4;
    return buf;
}

struct AppInfo { uint32_t sType; const void* pNext; const char* pApp;
    uint32_t appVer; const char* pEngine; uint32_t engVer; uint32_t apiVer; };
struct InstanceCI { uint32_t sType; const void* pNext; uint32_t flags;
    const void* pAppInfo; uint32_t layerCount; const char* const* ppLayers;
    uint32_t extCount; const char* const* ppExts; };
struct QueueFamilyProps { uint32_t flags; uint32_t count; uint32_t tsBits;
    uint32_t gran[3]; };
struct DeviceQueueCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t family; uint32_t count; const float* pPriorities; };
struct DeviceCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t queueCount; const void* pQueues; uint32_t layerCount;
    const char* const* ppLayers; uint32_t extCount;
    const char* const* ppExts; const void* pFeatures; };
struct ShaderModuleCI { uint32_t sType; const void* pNext; uint32_t flags;
    size_t codeSize; const uint32_t* pCode; };
struct StageCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t stage; Handle module; const char* pName; const void* pSpec; };
struct VertexInputCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t bindingCount; const void* pBindings; uint32_t attrCount;
    const void* pAttrs; };
struct InputAssemblyCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t topology; uint32_t restart; };
struct Viewport { float x, y, w, h, minD, maxD; };
struct Rect2D { int32_t x, y; uint32_t w, h; };
struct ViewportCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t viewportCount; const void* pViewports; uint32_t scissorCount;
    const void* pScissors; };
struct RasterCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t depthClamp; uint32_t discard; uint32_t polygonMode;
    uint32_t cullMode; uint32_t frontFace; uint32_t depthBias;
    float biasConst; float biasClamp; float biasSlope; float lineWidth; };
struct MultisampleCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t samples; uint32_t sampleShading; float minShading;
    const uint32_t* pMask; uint32_t alphaCov; uint32_t alphaOne; };
struct BlendAttach { uint32_t blend; uint32_t srcC, dstC, opC;
    uint32_t srcA, dstA, opA; uint32_t writeMask; };
struct BlendCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t logicOpEnable; uint32_t logicOp; uint32_t attachCount;
    const void* pAttach; float constants[4]; };
struct LayoutCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t setCount; const void* pSets; uint32_t pushCount;
    const void* pPush; };
struct DescBinding { uint32_t binding; uint32_t type; uint32_t count;
    uint32_t stageFlags; const void* pImmutable; };
struct DescLayoutCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t bindingCount; const void* pBindings; };
struct AttachDesc { uint32_t flags; uint32_t format; uint32_t samples;
    uint32_t loadOp; uint32_t storeOp; uint32_t stencilLoad;
    uint32_t stencilStore; uint32_t initial; uint32_t final; };
struct AttachRef { uint32_t attachment; uint32_t layout; };
struct SubpassDesc { uint32_t flags; uint32_t bindPoint; uint32_t inputCount;
    const void* pInputs; uint32_t colorCount; const void* pColors;
    const void* pResolve; const void* pDepth; uint32_t preserveCount;
    const uint32_t* pPreserve; };
struct RenderPassCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t attachCount; const void* pAttach; uint32_t subpassCount;
    const void* pSubpasses; uint32_t depCount; const void* pDeps; };
struct GraphicsPipelineCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t stageCount; const void* pStages; const void* pVertexInput;
    const void* pInputAssembly; const void* pTessellation;
    const void* pViewport; const void* pRaster; const void* pMultisample;
    const void* pDepthStencil; const void* pBlend; const void* pDynamic;
    Handle layout; Handle renderPass; uint32_t subpass;
    Handle basePipeline; int32_t baseIndex; };

static Handle make_module(Handle dev, const uint32_t* words, size_t nwords,
                          VkResult* out) {
    struct ShaderModuleCI ci = {16, NULL, 0, nwords * 4, words};
    Handle m = NULL;
    *out = vkCreateShaderModule(dev, &ci, NULL, &m);
    return m;
}

int main(int argc, char** argv) {
    setvbuf(stdout, NULL, _IONBF, 0);
    int lit = (argc == 4 && strcmp(argv[3], "lit") == 0);
    /* Optional 4th arg: "lit" (uniform-block layout) or N
       combined-image-sampler bindings (set 0, bindings
       0..N-1, fragment stage) declared in the fragment
       shader; the pipeline layout must carry a matching
       descriptor set layout. */
    int nsamplers = (argc == 4 && !lit) ? atoi(argv[3]) : 0;
    if (argc != 3 && argc != 4) { fprintf(stderr, "usage: harness vert.spv frag.spv [lit|frag_sampler_bindings]\n"); return 2; }
    size_t vwords, fwords;
    uint32_t* vert = read_spv(argv[1], &vwords);
    uint32_t* frag = read_spv(argv[2], &fwords);
    printf("vert %zu words, frag %zu words\n", vwords, fwords);

    struct AppInfo app = {0, NULL, "hb_pc_spirv_probe", 1, "hb_pc_spirv", 1,
                          (1u << 22)};
    struct InstanceCI ici = {1, NULL, 0, &app, 0, NULL, 0, NULL};
    Handle instance = NULL;
    VkResult r = vkCreateInstance(&ici, NULL, &instance);
    if (r != 0) { printf("BLOCKED vkCreateInstance -> %d\n", r); return 3; }
    uint32_t ndev = 0;
    vkEnumeratePhysicalDevices(instance, &ndev, NULL);
    if (ndev == 0) { printf("BLOCKED no physical device\n"); return 3; }
    Handle* devs = malloc(ndev * sizeof(Handle));
    vkEnumeratePhysicalDevices(instance, &ndev, devs);
    printf("physical devices: %u\n", ndev);
    Handle phys = devs[0];
    uint32_t nq = 0;
    vkGetPhysicalDeviceQueueFamilyProperties(phys, &nq, NULL);
    struct QueueFamilyProps* qprops = malloc(nq * sizeof(*qprops));
    vkGetPhysicalDeviceQueueFamilyProperties(phys, &nq, qprops);
    uint32_t family = UINT32_MAX;
    for (uint32_t i = 0; i < nq; i++)
        if (qprops[i].flags & 1) { family = i; break; } /* GRAPHICS */
    if (family == UINT32_MAX) { printf("BLOCKED no graphics queue\n"); return 3; }
    float prio = 1.0f;
    struct DeviceQueueCI qci = {2, NULL, 0, family, 1, &prio};
    struct DeviceCI dci = {3, NULL, 0, 1, &qci, 0, NULL, 0, NULL, NULL};
    Handle dev = NULL;
    r = vkCreateDevice(phys, &dci, NULL, &dev);
    if (r != 0) { printf("BLOCKED vkCreateDevice -> %d\n", r); return 3; }

    VkResult vr, fr;
    Handle vmod = make_module(dev, vert, vwords, &vr);
    Handle fmod = make_module(dev, frag, fwords, &fr);
    printf("vkCreateShaderModule vert -> %d, frag -> %d\n", vr, fr);
    if (vr != 0 || fr != 0) { printf("FAIL module creation\n"); return 1; }

    /* Lit mode: descriptor set 0 with uniform buffers at
       bindings 0 (synthesized loose-uniform block) and 1
       (explicit block), plus an 80-byte vertex push range,
       matching the lit pair's std140 layout. Sampler mode:
       N combined-image-sampler bindings, fragment stage. */
    struct DslBinding { uint32_t binding; uint32_t type;
        uint32_t count; uint32_t stages; const void* samplers; };
    struct DslCI { uint32_t sType; const void* pNext; uint32_t flags;
        uint32_t count; const void* bindings; };
    struct PushRange { uint32_t stages; uint32_t offset; uint32_t size; };
    struct DslBinding dsl_bindings[2] = {
        {0, 6, 1, 0x11, NULL}, /* UNIFORM_BUFFER, VERTEX|FRAGMENT */
        {1, 6, 1, 0x11, NULL},
    };
    struct DescBinding* dbind = NULL;
    Handle dsl = NULL;
    struct PushRange push_range = {1, 0, 80};
    struct LayoutCI lci = {30, NULL, 0, 0, NULL, 0, NULL};
    if (lit) {
        struct DslCI dslci = {32, NULL, 0, 2, dsl_bindings};
        r = vkCreateDescriptorSetLayout(dev, &dslci, NULL, &dsl);
        printf("vkCreateDescriptorSetLayout -> %d\n", r);
        if (r != 0) { printf("FAIL descriptor set layout\n"); return 1; }
        lci.setCount = 1; lci.pSets = &dsl;
        lci.pushCount = 1; lci.pPush = &push_range;
    } else if (nsamplers > 0) {
        dbind = malloc(nsamplers * sizeof(*dbind));
        for (int i = 0; i < nsamplers; i++) {
            dbind[i].binding = i;
            dbind[i].type = 1; /* COMBINED_IMAGE_SAMPLER */
            dbind[i].count = 1;
            dbind[i].stageFlags = 16; /* FRAGMENT */
            dbind[i].pImmutable = NULL;
        }
        struct DescLayoutCI dci2 = {32, NULL, 0, (uint32_t)nsamplers, dbind};
        r = vkCreateDescriptorSetLayout(dev, &dci2, NULL, &dsl);
        printf("vkCreateDescriptorSetLayout (%d sampler bindings) -> %d\n",
               nsamplers, r);
        if (r != 0) { printf("FAIL descriptor set layout -> %d\n", r); return 1; }
        lci.setCount = 1; lci.pSets = &dsl;
    }
    Handle layout = NULL;
    r = vkCreatePipelineLayout(dev, &lci, NULL, &layout);
    if (r != 0) { printf("FAIL pipeline layout -> %d\n", r); return 1; }
    struct AttachDesc attach = {0, 44, 1, 1, 0, 2, 1, 0, 2};
    struct AttachRef ref = {0, 2};
    struct SubpassDesc sub = {0, 0, 0, NULL, 1, &ref, NULL, NULL, 0, NULL};
    struct RenderPassCI rpci = {38, NULL, 0, 1, &attach, 1, &sub, 0, NULL};
    Handle rp = NULL;
    r = vkCreateRenderPass(dev, &rpci, NULL, &rp);
    if (r != 0) { printf("FAIL render pass -> %d\n", r); return 1; }

    struct StageCI stages[2] = {
        {18, NULL, 0, 1, vmod, "main", NULL},
        {18, NULL, 0, 16, fmod, "main", NULL},
    };
    struct VertexBinding { uint32_t binding; uint32_t stride;
        uint32_t rate; };
    struct VertexAttr { uint32_t location; uint32_t binding;
        uint32_t format; uint32_t offset; };
    struct VertexBinding vbinding = {0, 28, 0};
    struct VertexAttr vattrs[2] = {
        {0, 0, 109, 0},  /* R32G32B32A32_SFLOAT */
        {1, 0, 106, 16}, /* R32G32B32_SFLOAT */
    };
    struct VertexInputCI vi = {19, NULL, 0, 0, NULL, 0, NULL};
    if (lit) {
        vi.bindingCount = 1; vi.pBindings = &vbinding;
        vi.attrCount = 2; vi.pAttrs = vattrs;
    }
    struct InputAssemblyCI ia = {20, NULL, 0, 3, 0};
    struct Viewport vp = {0, 0, 64, 64, 0, 1};
    struct Rect2D sc = {0, 0, 64, 64};
    struct ViewportCI vpc = {22, NULL, 0, 1, &vp, 1, &sc};
    struct RasterCI raster = {23, NULL, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1.0f};
    struct MultisampleCI ms = {24, NULL, 0, 1, 0, 1.0f, NULL, 0, 0};
    struct BlendAttach ba = {0, 1, 0, 0, 1, 0, 0, 0xf};
    struct BlendCI blend = {26, NULL, 0, 0, 0, 1, &ba, {0, 0, 0, 0}};
    struct GraphicsPipelineCI pci = {28, NULL, 0, 2, stages, &vi, &ia, NULL,
        &vpc, &raster, &ms, NULL, &blend, NULL, layout, rp, 0, NULL, -1};
    Handle pipeline = NULL;
    r = vkCreateGraphicsPipelines(dev, NULL, 1, &pci, NULL, &pipeline);
    printf("vkCreateGraphicsPipelines -> %d\n", r);
    if (r != 0) { printf("FAIL pipeline creation\n"); return 1; }

    /* Negative: corrupted fragment (unknown opcode word) must
       not be accepted. SwiftShader segfaults on this input
       instead of returning an error (observed 2026-12-31:
       "SPIR-V ERROR Invalid opcode: 9999" then SIGSEGV), so
       the attempt runs in a forked child: error return OR
       death by signal both count as rejection, acceptance
       (child exit 0) is the failure. The parent never feeds
       corrupted words to the driver in-process. */
    uint32_t* bad = malloc(fwords * 4);
    memcpy(bad, frag, fwords * 4);
    bad[5] = (2u << 16) | 9999u;
    fflush(stdout);
    pid_t pid = fork();
    if (pid == 0) {
        VkResult br;
        Handle bmod = make_module(dev, bad, fwords, &br);
        printf("corrupted vkCreateShaderModule -> %d\n", br);
        fflush(stdout);
        if (br != 0) _exit(10);
        stages[1].module = bmod;
        Handle bpipeline = NULL;
        VkResult pr = vkCreateGraphicsPipelines(dev, NULL, 1, &pci, NULL,
                                                &bpipeline);
        printf("corrupted vkCreateGraphicsPipelines -> %d\n", pr);
        fflush(stdout);
        _exit(pr != 0 ? 10 : 0);
    }
    int status = 0;
    waitpid(pid, &status, 0);
    int rejected = 0;
    if (WIFEXITED(status)) {
        printf("corrupted child exit %d\n", WEXITSTATUS(status));
        rejected = (WEXITSTATUS(status) == 10);
    } else if (WIFSIGNALED(status)) {
        printf("corrupted child killed by signal %d (driver crash on "
               "invalid SPIR-V, counted as rejection)\n", WTERMSIG(status));
        rejected = 1;
    }
    if (!rejected) { printf("FAIL corrupted module accepted\n"); return 1; }
    printf("corrupted module rejected\n");

    vkDestroyPipeline(dev, pipeline, NULL);
    vkDestroyRenderPass(dev, rp, NULL);
    vkDestroyPipelineLayout(dev, layout, NULL);
    if (dsl) vkDestroyDescriptorSetLayout(dev, dsl, NULL);
    vkDestroyShaderModule(dev, vmod, NULL);
    vkDestroyShaderModule(dev, fmod, NULL);
    vkDestroyDevice(dev, NULL);
    vkDestroyInstance(instance, NULL);
    printf("swiftshader load ok\n");
    return 0;
}
|}

let () =
  ignore (Sys.command ("mkdir -p " ^ Filename.quote work_dir));
  let out_bin = work_dir ^ "/hb_pc_spirv_probe" in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_pc_spirv_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ Rattle_std.specs ~rattle ~lib
    @ [ "hb_pc_spirv_probe=crates/hb_pc_spirv/src/main.rt,core,std" ]
  in
  let code = run args in
  if code <> 0 then exit code;
  let code = run [ out_bin ] in
  if code <> 0 then exit code;
  let code = run [ out_bin; "emit"; work_dir ] in
  if code <> 0 then exit code;
  (* SwiftShader census: loud BLOCKED, never silent skip. *)
  let cc_ok = Sys.command "command -v cc >/dev/null 2>&1" = 0 in
  Printf.printf "census cc %s\n%!" (if cc_ok then "present" else "ABSENT");
  Printf.printf "census libvulkan %s\n%!"
    (if file_exists libvulkan then libvulkan else "ABSENT");
  Printf.printf "census swiftshader icd %s\n%!"
    (if file_exists icd then icd else "ABSENT");
  if not (cc_ok && file_exists libvulkan && file_exists icd) then begin
    prerr_endline
      "BLOCKED: SwiftShader load probe needs cc + libvulkan.so.1 + \
       vk_swiftshader_icd.json; emitter selftest passed, loadability \
       NOT verified";
    exit 3
  end;
  (* cc scratch under build/: /tmp is a small tmpfs other
     lines fill; the probe must not depend on it. *)
  Unix.putenv "TMPDIR" (Filename.concat (Sys.getcwd ()) work_dir);
  let c_path = work_dir ^ "/spirv_load_harness.c" in
  let harness = work_dir ^ "/spirv_load_harness" in
  write_file c_path c_harness;
  let code =
    run [ "cc"; "-O1"; "-Wall"; "-o"; harness; c_path;
          "-Wl,-rpath,/usr/lib/x86_64-linux-gnu";
          "-l:libvulkan.so.1" ]
  in
  if code <> 0 then exit code;
  Unix.putenv "VK_ICD_FILENAMES" icd;
  let code =
    run [ harness; work_dir ^ "/fullscreen.vert.spv";
          work_dir ^ "/solid.frag.spv" ]
  in
  if code <> 0 then exit code;
  (* Same harness, GLSL-subset-lowered lit-minimal pair:
     the frontend's words must also load and link. *)
  print_endline "lowered GLSL pair through SwiftShader:";
  let code =
    run [ harness; work_dir ^ "/glsl.vert.spv";
          work_dir ^ "/glsl.frag.spv" ]
  in
  if code <> 0 then exit code;
  (* Lit pair: loose mat4/mat3 uniforms in the synthesized
     std140 block + push constants + explicit block, loaded
     with a matching descriptor-set/push/vertex-input
     layout so the driver validates the block layout. *)
  print_endline "lowered lit pair (uniform blocks + matrices) through SwiftShader:";
  let code =
    run [ harness; work_dir ^ "/lit.vert.spv";
          work_dir ^ "/lit.frag.spv"; "lit" ]
  in
  if code <> 0 then exit code;
  (* Textured pair: four combined samplers at bindings
     0..3 in the fragment; the harness builds the matching
     descriptor set layout. Pipeline creation failing here
     means the sampler lowering's decorations/types do not
     link against a real descriptor layout. *)
  print_endline "textured GLSL pair (4 sampler bindings) through SwiftShader:";
  let code =
    run [ harness; work_dir ^ "/tex.vert.spv";
          work_dir ^ "/tex.frag.spv"; "4" ]
  in
  if code <> 0 then exit code;
  (* Sampler-parameter pair: clustered cookie +
     shadow PCF helper shapes (TEXTURE_ACCEPT/
     SHADOWMAP_ACCEPT parameters, texture2DLod/
     textureShadow), two combined samplers at bindings
     0..1. OpTypeSampledImage function parameters must
     link against the descriptor layout in the real
     executor. *)
  print_endline "sampler-parameter GLSL pair (cookie + shadow PCF, 2 sampler bindings) through SwiftShader:";
  let code =
    run [ harness; work_dir ^ "/cookie.vert.spv";
          work_dir ^ "/cookie.frag.spv"; "2" ]
  in
  if code <> 0 then exit code;
  (* Ctrl pair: user functions + control flow, no
     descriptors, plain layout. *)
  print_endline "lowered ctrl pair (user functions + control flow) through SwiftShader:";
  let code =
    run [ harness; work_dir ^ "/ctrl.vert.spv";
          work_dir ^ "/ctrl.frag.spv" ]
  in
  if code <> 0 then exit code;
  (* Math pair: GLSL.std.450 extended instructions
     (normalize/dot/pow/mix/clamp/cross/reflect/inverse/
     determinant/pack) + core Select/Fwidth, plain
     layout. A wrong ext-inst number fails here against
     the real executor. *)
  print_endline "lowered math pair (GLSL.std.450 builtins) through SwiftShader:";
  let code =
    run [ harness; work_dir ^ "/math.vert.spv";
          work_dir ^ "/math.frag.spv" ]
  in
  if code <> 0 then exit code;
  (* Struct pair: clustered-lighting shape (13-member
     ClusterLightData decode/evaluate, spot constructor
     return, out/inout VogelDiskData parameters) in the
     fragment, struct corner helper in the vertex, plain
     layout. OpTypeStruct composite locals/parameters/
     returns must link in the real executor (SwiftShader
     software Vulkan, not a real GPU). *)
  print_endline "lowered struct pair (clustered ClusterLightData + out/inout VogelDiskData) through SwiftShader:";
  let code =
    run [ harness; work_dir ^ "/struct.vert.spv";
          work_dir ^ "/struct.frag.spv" ]
  in
  if code <> 0 then exit code;
  (* Array pair: LTC ltcPS shape (vec3 coords[4] element
     writes + normalize read-back, vec3 L_[3], dynamic
     index loop, array parameter/return) in the fragment,
     dynamically indexed corner array in the vertex, plain
     layout. OpTypeArray Function variables + OpAccessChain
     element access must link in the real executor
     (SwiftShader software Vulkan, not a real GPU). *)
  print_endline "lowered array pair (LTC coords[4]/L_[3] + dynamic index) through SwiftShader:";
  let code =
    run [ harness; work_dir ^ "/array.vert.spv";
          work_dir ^ "/array.frag.spv" ]
  in
  if code <> 0 then exit code;
  print_endline
    "probe ok: hb_pc_spirv selftest + SwiftShader module/pipeline load \
     (emitter proof pair + GLSL-subset-lowered pair + lit \
     uniform-block/matrix pair + textured sampler pair \
     with descriptor layouts + sampler-parameter cookie/\
     shadow pair + ctrl function/control-flow \
     pair + math GLSL.std.450 builtin pair + struct \
     clustered pair + array LTC pair) + \
     corrupted-module rejection"
