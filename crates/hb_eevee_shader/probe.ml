(* hb_eevee_shader probe driver (OCaml 4.14.1 glue only).

   1. Compile the crate standalone with rattle --unproved
      against the precompiled std (tools/rattle_std.ml,
      user rule 2026-12-31), with hb_pc_spirv as a real
      dependency spec -- the same wiring tools/build.ml
      gives hb_cli -- and run its selftest (variant
      selection + own GLSL emit + in-crate lowering
      strict gate).
   2. Lower the forward lit variants in-crate (3
      regression + 4 welcome-scene; welcome lit reuses
      base) and write their SPIR-V words to
      build/eevee-shader-gpu/ (gitignored; generated
      .spv never enters the tree).
   3. SwiftShader loadability: generate a minimal Vulkan
      C harness into build/eevee-shader-gpu/ (same shape
      as crates/hb_pc_spirv/probe.ml: OCaml driving the
      system toolchain, no .c in the tree, production
      Vulkan externs stay in hb_gpu per AGENTS.md),
      compile with cc against libvulkan.so.1, run with
      VK_ICD_FILENAMES pinned to the SwiftShader ICD.
      vkCreateShaderModule must accept all seven lowered
      fragment modules (plus the own vertex companion),
      vkCreateGraphicsPipelines must link each fragment
      against that vertex + a descriptor layout carrying
      the synthesized uniform block (set 0 binding 0,
      fragment stage), and a corrupted fragment must be
      REJECTED at pipeline creation (negative probe,
      forked child: module creation alone lazily accepts
      it, and SwiftShader may crash on invalid SPIR-V
      instead of returning an error). This proves
      the own lit fragment's words load in a real SPIR-V
      executor (software Vulkan, not a real GPU); it is
      not an Eevee pass running and not acceptance
      evidence (bob traced remains sole truth, GPU frames
      never enter preview/ledger/verify).

   Usage from repo root:
     ocaml -I tools crates/hb_eevee_shader/probe.ml
   Exit: 0 selftest + SwiftShader module load + negative
         rejected; 3 BLOCKED (cc/libvulkan/SwiftShader
         ICD missing, loud); 1 verdict mismatch. *)
#load "unix.cma";;
#use "rattle_std.ml";;
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let lib = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
          ^ "/library"
let work_dir = "build/eevee-shader-gpu"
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
extern VkResult vkCreateRenderPass(Handle, const void*, const void*, Handle*);
extern VkResult vkCreateGraphicsPipelines(Handle, Handle, uint32_t, const void*, const void*, Handle*);
extern void vkDestroyPipeline(Handle, Handle, const void*);
extern void vkDestroyRenderPass(Handle, Handle, const void*);
extern void vkDestroyPipelineLayout(Handle, Handle, const void*);
extern void vkDestroyDescriptorSetLayout(Handle, Handle, const void*);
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
struct VertexBinding { uint32_t binding; uint32_t stride; uint32_t rate; };
struct VertexAttr { uint32_t location; uint32_t binding;
    uint32_t format; uint32_t offset; };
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
    if (argc < 3) { fprintf(stderr, "usage: harness vert.spv frag.spv...\n"); return 2; }
    struct AppInfo app = {0, NULL, "eevee-shader-gpu", 1,
                          "hb_eevee_shader", 1, (1u << 22)};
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

    Handle* mods = malloc((argc - 1) * sizeof(Handle));
    uint32_t* first_frag = NULL;
    size_t first_frag_words = 0;
    for (int i = 1; i < argc; i++) {
        size_t nwords;
        uint32_t* words = read_spv(argv[i], &nwords);
        if (i == 2) { first_frag = words; first_frag_words = nwords; }
        VkResult mr;
        mods[i - 1] = make_module(dev, words, nwords, &mr);
        printf("vkCreateShaderModule %s (%zu words) -> %d\n",
               argv[i], nwords, mr);
        if (mr != 0) { printf("FAIL module creation\n"); return 1; }
    }

    /* Pipeline link: descriptor set 0 binding 0 uniform
       buffer (fragment stage) for the synthesized loose-
       uniform block; vertex inputs aPos/aNormal/aColor
       vec3 at locations 0/1/2 matching the own vertex
       companion (aColor feeds the welcome body vColor). */
    struct DescBinding dbinding = {0, 6, 1, 16, NULL};
    struct DescLayoutCI dslci = {32, NULL, 0, 1, &dbinding};
    Handle dsl = NULL;
    r = vkCreateDescriptorSetLayout(dev, &dslci, NULL, &dsl);
    printf("vkCreateDescriptorSetLayout -> %d\n", r);
    if (r != 0) { printf("FAIL descriptor set layout\n"); return 1; }
    struct LayoutCI lci = {30, NULL, 0, 1, &dsl, 0, NULL};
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
    struct VertexBinding vbinding = {0, 36, 0};
    struct VertexAttr vattrs[3] = {
        {0, 0, 106, 0},   /* R32G32B32_SFLOAT aPos */
        {1, 0, 106, 12},  /* R32G32B32_SFLOAT aNormal */
        {2, 0, 106, 24},  /* R32G32B32_SFLOAT aColor */
    };
    struct VertexInputCI vi = {19, NULL, 0, 1, &vbinding, 3, vattrs};
    struct InputAssemblyCI ia = {20, NULL, 0, 3, 0};
    struct Viewport vp = {0, 0, 64, 64, 0, 1};
    struct Rect2D sc = {0, 0, 64, 64};
    struct ViewportCI vpc = {22, NULL, 0, 1, &vp, 1, &sc};
    struct RasterCI raster = {23, NULL, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1.0f};
    struct MultisampleCI ms = {24, NULL, 0, 1, 0, 1.0f, NULL, 0, 0};
    struct BlendAttach ba = {0, 1, 0, 0, 1, 0, 0, 0xf};
    struct BlendCI blend = {26, NULL, 0, 0, 0, 1, &ba, {0, 0, 0, 0}};
    struct StageCI stages[2] = {
        {18, NULL, 0, 1, mods[0], "main", NULL},
        {18, NULL, 0, 16, NULL, "main", NULL},
    };
    struct GraphicsPipelineCI pci = {28, NULL, 0, 2, stages, &vi, &ia, NULL,
        &vpc, &raster, &ms, NULL, &blend, NULL, layout, rp, 0, NULL, -1};
    for (int i = 2; i < argc; i++) {
        stages[1].module = mods[i - 1];
        Handle pipeline = NULL;
        r = vkCreateGraphicsPipelines(dev, NULL, 1, &pci, NULL, &pipeline);
        printf("vkCreateGraphicsPipelines %s -> %d\n", argv[i], r);
        if (r != 0) { printf("FAIL pipeline creation\n"); return 1; }
        vkDestroyPipeline(dev, pipeline, NULL);
    }

    /* Negative: corrupted fragment (unknown opcode word)
       must not link. Module creation alone lazily accepts
       it (observed this probe, 2027-01-01), so rejection
       is checked at pipeline creation. SwiftShader may
       segfault on invalid SPIR-V instead of returning an
       error (observed 2026-12-31 in hb_pc_spirv probe), so
       the attempt runs in a forked child: error return OR
       death by signal both count as rejection, acceptance
       (child exit 0) is the failure. */
    uint32_t* bad = malloc(first_frag_words * 4);
    memcpy(bad, first_frag, first_frag_words * 4);
    bad[5] = (2u << 16) | 9999u;
    fflush(stdout);
    pid_t pid = fork();
    if (pid == 0) {
        VkResult br;
        Handle bmod = make_module(dev, bad, first_frag_words, &br);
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

    vkDestroyRenderPass(dev, rp, NULL);
    vkDestroyPipelineLayout(dev, layout, NULL);
    vkDestroyDescriptorSetLayout(dev, dsl, NULL);
    for (int i = 0; i < argc - 1; i++)
        vkDestroyShaderModule(dev, mods[i], NULL);
    vkDestroyDevice(dev, NULL);
    vkDestroyInstance(instance, NULL);
    printf("swiftshader module load + pipeline link ok (%d fragments)\n",
           argc - 2);
    return 0;
}
|}

let variants = [
  "eevee-shader-gpu-forward-mesh.vert.spv";
  "eevee-shader-gpu-forward-mesh-base.frag.spv";
  "eevee-shader-gpu-forward-mesh-emission-transparent.frag.spv";
  "eevee-shader-gpu-forward-world.frag.spv";
  "eevee-shader-gpu-welcome-unlit.frag.spv";
  "eevee-shader-gpu-welcome-body-coat-vcolor.frag.spv";
  "eevee-shader-gpu-welcome-logo-emission.frag.spv";
  "eevee-shader-gpu-welcome-world-background.frag.spv";
]

let () =
  ignore (Sys.command ("mkdir -p " ^ Filename.quote work_dir));
  let out_bin = "build/eevee-shader-gpu-probe" in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_eevee_shader_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ Rattle_std.specs ~rattle ~lib
    @ [ "hb_pc_spirv=crates/hb_pc_spirv/src/lib.rt,core,std";
        "hb_eevee_shader=crates/hb_eevee_shader/src/lib.rt,\
         core,std,hb_pc_spirv";
        "hb_eevee_shader_probe=crates/hb_eevee_shader/src/main.rt,\
         core,std,hb_eevee_shader,hb_pc_spirv" ]
  in
  let code = run args in
  if code <> 0 then exit code;
  let code = run [ out_bin ] in
  if code <> 0 then exit code;
  let code = run [ out_bin; "gpu"; work_dir ] in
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
       vk_swiftshader_icd.json; in-crate lowering selftest passed, \
       module loadability NOT verified";
    exit 3
  end;
  (* cc scratch under build/: /tmp is a small tmpfs other
     lines fill; the probe must not depend on it. *)
  Unix.putenv "TMPDIR" (Filename.concat (Sys.getcwd ()) work_dir);
  let c_path = work_dir ^ "/eevee-shader-gpu-harness.c" in
  let harness = work_dir ^ "/eevee-shader-gpu-harness" in
  write_file c_path c_harness;
  let code =
    run [ "cc"; "-O1"; "-Wall"; "-o"; harness; c_path;
          "-Wl,-rpath,/usr/lib/x86_64-linux-gnu";
          "-l:libvulkan.so.1" ]
  in
  if code <> 0 then exit code;
  Unix.putenv "VK_ICD_FILENAMES" icd;
  let code =
    run (harness :: List.map (fun v -> work_dir ^ "/" ^ v) variants)
  in
  if code <> 0 then exit code;
  print_endline
    "probe ok: hb_eevee_shader selftest (in-crate lowering strict \
     gate) + SwiftShader vkCreateShaderModule 7/7 fragments \
     (+vertex) + vkCreateGraphicsPipelines link 7/7 + \
     corrupted-module pipeline rejection"
