(* hb_eevee_shader bloom pyramid probe (OCaml 4.14.1
   glue only). Compiles the crate (rattle --unproved,
   precompiled std .rti), runs selftest + gpu payload
   generation, then a SwiftShader (software Vulkan)
   C harness in build/ executes the full bloom
   pyramid as 10 true draws: extract 427x240 ->
   down-blur 213x120/106x60/53x30/26x15 ->
   upsample-add 53x30/106x60/213x120/427x240 ->
   composite 854x480; pyramid/accum targets are
   RGBA16F HDR (format 97), scene/final RGBA8.
   Each pass an own-GLSL fragment
   lowered in-crate (strict gate) with packed
   uniforms and render-target textures bound at
   set 0 bindings 1/2. Readback is diffed against
   the CPU pyramid mirror and glow locality is
   measured against the generated scene. Synthetic
   scene input, NOT an Eevee scene pass; frames in
   build/ only, never preview/ledger; bob traced
   sole acceptance truth.
   Usage: ocaml -I tools crates/hb_eevee_shader/bloom_probe.ml
   Exit 0 ok; 3 BLOCKED (cc/libvulkan/ICD missing);
   1 mismatch. *)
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
#include <math.h>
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
extern void vkGetDeviceQueue(Handle, uint32_t, uint32_t, Handle*);
extern void vkGetPhysicalDeviceMemoryProperties(Handle, void*);
extern VkResult vkCreateImage(Handle, const void*, const void*, Handle*);
extern void vkGetImageMemoryRequirements(Handle, Handle, void*);
extern VkResult vkAllocateMemory(Handle, const void*, const void*, Handle*);
extern VkResult vkBindImageMemory(Handle, Handle, Handle, uint64_t);
extern VkResult vkCreateImageView(Handle, const void*, const void*, Handle*);
extern VkResult vkCreateFramebuffer(Handle, const void*, const void*, Handle*);
extern VkResult vkCreateBuffer(Handle, const void*, const void*, Handle*);
extern void vkGetBufferMemoryRequirements(Handle, Handle, void*);
extern VkResult vkBindBufferMemory(Handle, Handle, Handle, uint64_t);
extern VkResult vkMapMemory(Handle, Handle, uint64_t, uint64_t, uint32_t, void**);
extern void vkUnmapMemory(Handle, Handle);
extern VkResult vkCreateDescriptorPool(Handle, const void*, const void*, Handle*);
extern VkResult vkAllocateDescriptorSets(Handle, const void*, Handle*);
extern void vkUpdateDescriptorSets(Handle, uint32_t, const void*, uint32_t, const void*);
extern VkResult vkCreateCommandPool(Handle, const void*, const void*, Handle*);
extern VkResult vkAllocateCommandBuffers(Handle, const void*, Handle*);
extern VkResult vkBeginCommandBuffer(Handle, const void*);
extern void vkCmdBeginRenderPass(Handle, const void*, uint32_t);
extern void vkCmdBindPipeline(Handle, uint32_t, Handle);
extern void vkCmdBindDescriptorSets(Handle, uint32_t, Handle, uint32_t, uint32_t, const Handle*, uint32_t, const uint32_t*);
extern void vkCmdBindVertexBuffers(Handle, uint32_t, uint32_t, const Handle*, const uint64_t*);
extern void vkCmdDraw(Handle, uint32_t, uint32_t, uint32_t, uint32_t);
extern void vkCmdEndRenderPass(Handle);
extern void vkCmdCopyImageToBuffer(Handle, Handle, uint32_t, Handle, uint32_t, const void*);
extern VkResult vkEndCommandBuffer(Handle);
extern VkResult vkCreateFence(Handle, const void*, const void*, Handle*);
extern VkResult vkCreateSampler(Handle, const void*, const void*, Handle*);
extern void vkCmdPipelineBarrier(Handle, uint32_t, uint32_t, uint32_t,
    uint32_t, const void*, uint32_t, const void*, uint32_t, const void*);
extern void vkCmdCopyBufferToImage(Handle, Handle, Handle, uint32_t,
    uint32_t, const void*);
extern VkResult vkQueueSubmit(Handle, uint32_t, const void*, Handle);
extern VkResult vkWaitForFences(Handle, uint32_t, const Handle*, uint32_t, uint64_t);
struct MemReq { uint64_t size; uint64_t align; uint32_t typeBits; uint32_t pad; };
struct MemAlloc { uint32_t sType; const void* pNext; uint64_t size; uint32_t typeIndex; uint32_t pad; };
struct ImageCI { uint32_t sType; const void* pNext; uint32_t flags; uint32_t imageType;
    uint32_t format; uint32_t ew, eh, ed; uint32_t mipLevels; uint32_t arrayLayers;
    uint32_t samples; uint32_t tiling; uint32_t usage; uint32_t sharing;
    uint32_t qfCount; const uint32_t* pQf; uint32_t initialLayout; };
struct ImageViewCI { uint32_t sType; const void* pNext; uint32_t flags; Handle image;
    uint32_t viewType; uint32_t format; uint32_t comp[4];
    uint32_t aspect; uint32_t baseMip; uint32_t levelCount;
    uint32_t baseLayer; uint32_t layerCount; };
struct FramebufferCI { uint32_t sType; const void* pNext; uint32_t flags;
    Handle renderPass; uint32_t attachCount; const Handle* pAttach;
    uint32_t w, h, layers; };
struct BufferCI { uint32_t sType; const void* pNext; uint32_t flags; uint64_t size;
    uint32_t usage; uint32_t sharing; uint32_t qfCount; const uint32_t* pQf; };
struct DescPoolSize { uint32_t type; uint32_t count; };
struct DescPoolCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t maxSets; uint32_t poolSizeCount; const void* pPoolSizes; };
struct DescSetAllocCI { uint32_t sType; const void* pNext; Handle pool;
    uint32_t setCount; const Handle* pSetLayouts; };
struct DescBufferInfo { Handle buffer; uint64_t offset; uint64_t range; };
struct WriteDesc { uint32_t sType; const void* pNext; Handle dstSet;
    uint32_t dstBinding; uint32_t dstArray; uint32_t count; uint32_t type;
    const void* pImageInfo; const void* pBufferInfo; const void* pTexel; };
struct CmdPoolCI { uint32_t sType; const void* pNext; uint32_t flags; uint32_t family; };
struct CmdBufAllocCI { uint32_t sType; const void* pNext; Handle pool;
    uint32_t level; uint32_t count; };
struct CmdBufBeginCI { uint32_t sType; const void* pNext; uint32_t flags;
    const void* pInheritance; };
struct ClearColor { float r, g, b, a; uint32_t pad[12]; };
struct RenderPassBeginCI { uint32_t sType; const void* pNext; Handle renderPass;
    Handle framebuffer; int32_t rx, ry; uint32_t rw, rh;
    uint32_t clearCount; const void* pClear; };
struct BufferImageCopy { uint64_t bufferOffset; uint32_t rowLength; uint32_t imageHeight;
    uint32_t aspect; uint32_t mip; uint32_t baseLayer; uint32_t layerCount;
    int32_t ox, oy, oz; uint32_t ew, eh, ed; };
struct FenceCI { uint32_t sType; const void* pNext; uint32_t flags; };
struct SubmitCI { uint32_t sType; const void* pNext; uint32_t waitCount;
    const Handle* pWait; const uint32_t* pStages; uint32_t cmdCount;
    const Handle* pCmds; uint32_t signalCount; const Handle* pSignal; };
struct SamplerCI { uint32_t sType; const void* pNext; uint32_t flags;
    uint32_t mag, min, mip; uint32_t addrU, addrV, addrW; float bias;
    uint32_t aniso; float maxAniso; uint32_t compare; uint32_t compareOp;
    float minLod, maxLod; uint32_t border, unnorm; };
struct DescImageInfo { Handle sampler; Handle view; uint32_t layout; };
struct ImageBarrier { uint32_t sType; const void* pNext;
    uint32_t srcAccess, dstAccess, oldLayout, newLayout;
    uint32_t srcQF, dstQF; Handle image; uint32_t aspect;
    uint32_t baseMip, levelCount, baseLayer, layerCount; };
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
static Handle phys_g, dev_g, queue_g, cpool_g;
static void die(const char* what, VkResult r) {
    printf("FAIL %s -> %d\n", what, r); exit(1);
}
static unsigned char* read_file(const char* path, long* out_n) {
    FILE* f = fopen(path, "rb");
    if (!f) { fprintf(stderr, "cannot open %s\n", path); exit(2); }
    fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
    unsigned char* buf = malloc(n > 0 ? n : 1);
    if (n > 0 && fread(buf, 1, n, f) != (size_t)n) exit(2);
    fclose(f); *out_n = n; return buf;
}
static uint32_t find_mem(uint32_t typeBits, uint32_t want) {
    unsigned char props[1024]; memset(props, 0, sizeof(props));
    vkGetPhysicalDeviceMemoryProperties(phys_g, props);
    uint32_t count; memcpy(&count, props, 4);
    for (uint32_t i = 0; i < count; i++) {
        uint32_t flags; memcpy(&flags, props + 4 + i * 8, 4);
        if ((typeBits & (1u << i)) && (flags & want) == want) return i;
    }
    fprintf(stderr, "no memory type\n"); exit(1);
}
static Handle alloc_mem(struct MemReq* req, uint32_t want) {
    struct MemAlloc ai = {5, NULL, req->size, find_mem(req->typeBits, want), 0};
    Handle mem = NULL;
    VkResult r = vkAllocateMemory(dev_g, &ai, NULL, &mem);
    if (r != 0) die("vkAllocateMemory", r);
    return mem;
}
static Handle make_buffer(uint64_t size, uint32_t usage, Handle* out_mem) {
    struct BufferCI ci = {12, NULL, 0, size, usage, 0, 0, NULL};
    Handle buf = NULL;
    VkResult r = vkCreateBuffer(dev_g, &ci, NULL, &buf);
    if (r != 0) die("vkCreateBuffer", r);
    struct MemReq req; vkGetBufferMemoryRequirements(dev_g, buf, &req);
    *out_mem = alloc_mem(&req, 2 | 4);
    r = vkBindBufferMemory(dev_g, buf, *out_mem, 0);
    if (r != 0) die("vkBindBufferMemory", r);
    return buf;
}
static void fill_buffer(Handle mem, const void* data, size_t n) {
    void* p = NULL;
    VkResult r = vkMapMemory(dev_g, mem, 0, n, 0, &p);
    if (r != 0) die("vkMapMemory", r);
    memcpy(p, data, n); vkUnmapMemory(dev_g, mem);
}
static void submit_wait(Handle cmd) {
    struct FenceCI fci = {8, NULL, 0}; Handle fence = NULL;
    VkResult r = vkCreateFence(dev_g, &fci, NULL, &fence);
    if (r != 0) die("fence", r);
    struct SubmitCI sub = {4, NULL, 0, NULL, NULL, 1, &cmd, 0, NULL};
    r = vkQueueSubmit(queue_g, 1, &sub, fence);
    if (r != 0) die("submit", r);
    r = vkWaitForFences(dev_g, 1, &fence, 1, 10000000000ull);
    if (r != 0) die("fence wait", r);
}
static Handle new_cmd(void) {
    struct CmdBufAllocCI ci = {40, NULL, cpool_g, 0, 1};
    Handle cmd = NULL;
    VkResult r = vkAllocateCommandBuffers(dev_g, &ci, &cmd);
    if (r != 0) die("cmd alloc", r);
    struct CmdBufBeginCI bci = {42, NULL, 0, NULL};
    r = vkBeginCommandBuffer(cmd, &bci);
    if (r != 0) die("cmd begin", r);
    return cmd;
}
static Handle make_module(const char* path, uint32_t** keep, size_t* keep_n) {
    long n; unsigned char* data = read_file(path, &n);
    if (n <= 0 || n % 4 != 0) { printf("FAIL bad spv %s\n", path); exit(1); }
    struct ShaderModuleCI ci = {16, NULL, 0, (size_t)n, (uint32_t*)data};
    Handle m = NULL;
    VkResult r = vkCreateShaderModule(dev_g, &ci, NULL, &m);
    printf("vkCreateShaderModule %s (%ld words) -> %d\n", path, n / 4, r);
    if (r != 0) die("module", r);
    if (keep) { *keep = (uint32_t*)data; *keep_n = n / 4; }
    return m;
}
/* Image usable as sampled texture and/or colour target. */
static void make_image(uint32_t w, uint32_t h, uint32_t usage,
        uint32_t format, Handle* out_image, Handle* out_view) {
    struct ImageCI ici = {14, NULL, 0, 1, format, w, h, 1, 1, 1, 1, 0,
        usage, 0, 0, NULL, 0};
    VkResult r = vkCreateImage(dev_g, &ici, NULL, out_image);
    if (r != 0) die("vkCreateImage", r);
    struct MemReq req; vkGetImageMemoryRequirements(dev_g, *out_image, &req);
    Handle mem = alloc_mem(&req, 1);
    r = vkBindImageMemory(dev_g, *out_image, mem, 0);
    if (r != 0) die("vkBindImageMemory", r);
    struct ImageViewCI ivci = {15, NULL, 0, *out_image, 1, format,
        {0, 0, 0, 0}, 1, 0, 1, 0, 1};
    r = vkCreateImageView(dev_g, &ivci, NULL, out_view);
    if (r != 0) die("vkCreateImageView", r);
}
int main(int argc, char** argv) {
    setvbuf(stdout, NULL, _IONBF, 0);
    /* argv: 1 vert, 2 scene rgba, 3 cpu final rgba,
       4/5 extract frag/uni, 6..13 down1..4 frag/uni,
       14..21 up3..up0 frag/uni, 22/23 composite
       frag/uni, 24 final ppm, 25 glow ppm. */
    if (argc != 26) { fprintf(stderr, "usage: harness 25 args\n"); return 2; }
    struct AppInfo app = {0, NULL, "eevee-bloom-pyramid", 1,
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
    printf("physical devices: %u (SwiftShader software Vulkan)\n", ndev);
    Handle phys = devs[0];
    uint32_t nq = 0;
    vkGetPhysicalDeviceQueueFamilyProperties(phys, &nq, NULL);
    struct QueueFamilyProps* qprops = malloc(nq * sizeof(*qprops));
    vkGetPhysicalDeviceQueueFamilyProperties(phys, &nq, qprops);
    uint32_t family = UINT32_MAX;
    for (uint32_t i = 0; i < nq; i++)
        if (qprops[i].flags & 1) { family = i; break; }
    if (family == UINT32_MAX) { printf("BLOCKED no graphics queue\n"); return 3; }
    float prio = 1.0f;
    struct DeviceQueueCI qci = {2, NULL, 0, family, 1, &prio};
    struct DeviceCI dci = {3, NULL, 0, 1, &qci, 0, NULL, 0, NULL, NULL};
    Handle dev = NULL;
    r = vkCreateDevice(phys, &dci, NULL, &dev);
    if (r != 0) { printf("BLOCKED vkCreateDevice -> %d\n", r); return 3; }
    phys_g = phys; dev_g = dev;
    vkGetDeviceQueue(dev, family, 0, &queue_g);
    struct CmdPoolCI cpci = {39, NULL, 0, family};
    r = vkCreateCommandPool(dev, &cpci, NULL, &cpool_g);
    if (r != 0) die("command pool", r);

    const uint32_t W = 854, H = 480;
    /* Views: 0 scene, 1..5 levels L0..L4, 6..9 accum
       A3..A0, 10 final. */
    static const uint32_t vw[11] = {854,427,213,106,53,26,53,106,213,427,854};
    static const uint32_t vh[11] = {480,240,120,60,30,15,30,60,120,240,480};
    Handle images[11], views[11], fbs[11];
    /* Render passes: HDR intermediate (format 97 =
       R16G16B16A16_SFLOAT, final layout
       SHADER_READ_ONLY 5), final RGBA8 (37,
       TRANSFER_SRC 6). Scene input stays RGBA8. */
    struct AttachRef ref = {0, 2};
    struct SubpassDesc sub = {0, 0, 0, NULL, 1, &ref, NULL, NULL, 0, NULL};
    Handle rps[2];
    for (int i = 0; i < 2; i++) {
        struct AttachDesc attach = {0, i == 0 ? 97u : 37u, 1, 1, 0, 2, 1, 0,
            i == 0 ? 5u : 6u};
        struct RenderPassCI rpci = {38, NULL, 0, 1, &attach, 1, &sub, 0, NULL};
        r = vkCreateRenderPass(dev, &rpci, NULL, &rps[i]);
        if (r != 0) die("render pass", r);
    }
    for (int i = 0; i < 11; i++) {
        uint32_t usage = (i == 0) ? (4 | 2) : (4 | 16 | 1);
        uint32_t format = (i == 0 || i == 10) ? 37u : 97u;
        make_image(vw[i], vh[i], usage, format, &images[i], &views[i]);
        printf("bloom image %d %ux%u format %u\n", i, vw[i], vh[i], format);
        if (i > 0) {
            struct FramebufferCI fbci = {37, NULL, 0,
                rps[i == 10 ? 1 : 0], 1, &views[i], vw[i], vh[i], 1};
            r = vkCreateFramebuffer(dev, &fbci, NULL, &fbs[i]);
            if (r != 0) die("framebuffer", r);
        }
    }
    /* Upload scene texture. */
    {
        long n; unsigned char* data = read_file(argv[2], &n);
        if (n != (long)W * H * 4) { printf("FAIL scene size %ld\n", n); return 1; }
        Handle smem = NULL;
        Handle sbuf = make_buffer((uint64_t)n, 1, &smem);
        fill_buffer(smem, data, (size_t)n);
        Handle cmd = new_cmd();
        struct ImageBarrier bar = {45, NULL, 0, 0x1000, 0, 7,
            UINT32_MAX, UINT32_MAX, images[0], 1, 0, 1, 0, 1};
        vkCmdPipelineBarrier(cmd, 1, 0x1000, 0, 0, NULL, 0, NULL, 1, &bar);
        struct BufferImageCopy copy = {0, 0, 0, 1, 0, 0, 1, 0, 0, 0, W, H, 1};
        vkCmdCopyBufferToImage(cmd, sbuf, images[0], 7, 1, &copy);
        bar.srcAccess = 0x1000; bar.dstAccess = 0x20;
        bar.oldLayout = 7; bar.newLayout = 5;
        vkCmdPipelineBarrier(cmd, 0x1000, 0x80, 0, 0, NULL, 0, NULL, 1, &bar);
        r = vkEndCommandBuffer(cmd);
        if (r != 0) die("upload cmd end", r);
        submit_wait(cmd);
        printf("scene texture %ux%u uploaded\n", W, H);
    }
    struct SamplerCI sci = {31, NULL, 0, 1, 1, 0, 2, 2, 2,
        0, 0, 1.0f, 0, 3, 0, 4.0f, 0, 0};
    Handle sampler = NULL;
    r = vkCreateSampler(dev, &sci, NULL, &sampler);
    if (r != 0) die("sampler", r);
    /* Descriptor layout: 0 uniform, 1/2 samplers. */
    struct DescBinding dbind[3] = {{0, 6, 1, 16, NULL},
        {1, 1, 1, 16, NULL}, {2, 1, 1, 16, NULL}};
    struct DescLayoutCI dslci = {32, NULL, 0, 3, dbind};
    Handle dsl = NULL;
    r = vkCreateDescriptorSetLayout(dev, &dslci, NULL, &dsl);
    if (r != 0) die("descriptor set layout", r);
    struct LayoutCI lci = {30, NULL, 0, 1, &dsl, 0, NULL};
    Handle layout = NULL;
    r = vkCreatePipelineLayout(dev, &lci, NULL, &layout);
    if (r != 0) die("pipeline layout", r);
    struct DescPoolSize psizes[2] = {{6, 10}, {1, 20}};
    struct DescPoolCI dpci = {33, NULL, 0, 10, 2, psizes};
    Handle pool = NULL;
    r = vkCreateDescriptorPool(dev, &dpci, NULL, &pool);
    if (r != 0) die("descriptor pool", r);
    Handle set_layouts[10];
    for (int i = 0; i < 10; i++) set_layouts[i] = dsl;
    struct DescSetAllocCI dsaci = {34, NULL, pool, 10, set_layouts};
    Handle sets[10];
    r = vkAllocateDescriptorSets(dev, &dsaci, sets);
    if (r != 0) die("descriptor sets", r);
    /* Vertex buffer: fullscreen triangle (frame vertex
       reconstructs vWorldPos, uv from it in fragment). */
    float verts[27] = {
        -1, -1, 0,  -0.5f, -0.3f, 1,  0.6f, 0.8f, 1,
         3, -1, 0,   0.6f, -0.2f, 1,  1, 0.85f, 0.7f,
        -1,  3, 0,  -0.2f,  0.7f, 1,  0.9f, 0.9f, 0.9f };
    Handle vmem = NULL;
    Handle vbuf = make_buffer(sizeof(verts), 128, &vmem);
    fill_buffer(vmem, verts, sizeof(verts));
    Handle vert_mod = make_module(argv[1], NULL, NULL);
    /* Pass table: frag/uni argv, src views, dst view. */
    struct Pass { const char* name; int frag, uni, src1, src2, dst; };
    struct Pass passes[10] = {
        {"extract",   4, 5,   0, 0, 1},
        {"down1",     6, 7,   1, 1, 2},
        {"down2",     8, 9,   2, 2, 3},
        {"down3",    10, 11,  3, 3, 4},
        {"down4",    12, 13,  4, 4, 5},
        {"up3",      14, 15,  5, 4, 6},
        {"up2",      16, 17,  6, 3, 7},
        {"up1",      18, 19,  7, 2, 8},
        {"up0",      20, 21,  8, 1, 9},
        {"composite",22, 23,  0, 9, 10},
    };
    struct VertexBinding vbinding = {0, 36, 0};
    struct VertexAttr vattrs[3] = {{0, 0, 106, 0}, {1, 0, 106, 12},
        {2, 0, 106, 24}};
    struct VertexInputCI vi = {19, NULL, 0, 1, &vbinding, 3, vattrs};
    struct InputAssemblyCI ia = {20, NULL, 0, 3, 0};
    struct Viewport vp = {0, 0, 64, 64, 0, 1};
    struct Rect2D sc = {0, 0, 64, 64};
    struct ViewportCI vpc = {22, NULL, 0, 1, &vp, 1, &sc};
    struct RasterCI raster = {23, NULL, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1.0f};
    struct MultisampleCI ms = {24, NULL, 0, 1, 0, 1.0f, NULL, 0, 0};
    struct BlendAttach ba = {0, 1, 0, 0, 1, 0, 0, 0xf};
    struct BlendCI blend = {26, NULL, 0, 0, 0, 1, &ba, {0, 0, 0, 0}};
    struct StageCI stages[2] = {{18, NULL, 0, 1, vert_mod, "main", NULL},
        {18, NULL, 0, 16, NULL, "main", NULL}};
    struct GraphicsPipelineCI pci = {28, NULL, 0, 2, stages, &vi, &ia, NULL,
        &vpc, &raster, &ms, NULL, &blend, NULL, layout, NULL, 0, NULL, -1};
    uint32_t* comp_words = NULL; size_t comp_nwords = 0;
    Handle pipes[10];
    for (int i = 0; i < 10; i++) {
        struct Pass* p = &passes[i];
        long n; unsigned char* data = read_file(argv[p->uni], &n);
        Handle umem = NULL;
        Handle ubuf = make_buffer((uint64_t)n, 16, &umem);
        fill_buffer(umem, data, (size_t)n);
        struct DescBufferInfo dbi = {ubuf, 0, (uint64_t)n};
        struct WriteDesc wd = {35, NULL, sets[i], 0, 0, 1, 6,
            NULL, &dbi, NULL};
        vkUpdateDescriptorSets(dev, 1, &wd, 0, NULL);
        int srcs[2] = {p->src1, p->src2};
        for (int t = 0; t < 2; t++) {
            struct DescImageInfo dii = {sampler, views[srcs[t]], 5};
            struct WriteDesc tw = {35, NULL, sets[i],
                (uint32_t)(t + 1), 0, 1, 1, &dii, NULL, NULL};
            vkUpdateDescriptorSets(dev, 1, &tw, 0, NULL);
        }
        stages[1].module = make_module(argv[p->frag],
            i == 9 ? &comp_words : NULL,
            i == 9 ? &comp_nwords : NULL);
        vp.w = (float)vw[p->dst]; vp.h = (float)vh[p->dst];
        sc.w = vw[p->dst]; sc.h = vh[p->dst];
        pci.renderPass = rps[p->dst == 10 ? 1 : 0];
        pipes[i] = NULL;
        r = vkCreateGraphicsPipelines(dev, NULL, 1, &pci, NULL, &pipes[i]);
        printf("vkCreateGraphicsPipelines bloom %s %ux%u -> %d\n",
               p->name, vw[p->dst], vh[p->dst], r);
        if (r != 0) die("pipeline", r);
    }
    /* Negative: corrupted composite must not link
       (forked: SwiftShader may crash on bad SPIR-V). */
    {
        uint32_t* bad = malloc(comp_nwords * 4);
        memcpy(bad, comp_words, comp_nwords * 4);
        bad[5] = (2u << 16) | 9999u;
        fflush(stdout);
        pid_t pid = fork();
        if (pid == 0) {
            struct ShaderModuleCI ci = {16, NULL, 0,
                comp_nwords * 4, bad};
            Handle bmod = NULL;
            VkResult br = vkCreateShaderModule(dev, &ci, NULL, &bmod);
            if (br != 0) _exit(10);
            stages[1].module = bmod;
            Handle bpipe = NULL;
            VkResult pr = vkCreateGraphicsPipelines(dev, NULL, 1,
                &pci, NULL, &bpipe);
            _exit(pr != 0 ? 10 : 0);
        }
        int status = 0; waitpid(pid, &status, 0);
        int rejected = (WIFEXITED(status) && WEXITSTATUS(status) == 10)
            || WIFSIGNALED(status);
        printf("corrupted composite rejected: %s\n",
               rejected ? "yes" : "NO");
        if (!rejected) { printf("FAIL corrupted accepted\n"); return 1; }
    }
    /* Execute the 10 draws, barrier between passes. */
    Handle rmem = NULL;
    Handle rbuf = make_buffer((uint64_t)W * H * 4, 2, &rmem);
    for (int i = 0; i < 10; i++) {
        struct Pass* p = &passes[i];
        Handle cmd = new_cmd();
        struct ClearColor clear = {0, 0, 0, 1, {0}};
        struct RenderPassBeginCI rpbi = {43, NULL,
            rps[p->dst == 10 ? 1 : 0], fbs[p->dst],
            0, 0, vw[p->dst], vh[p->dst], 1, &clear};
        vkCmdBeginRenderPass(cmd, &rpbi, 0);
        uint64_t voff = 0;
        vkCmdBindPipeline(cmd, 0, pipes[i]);
        vkCmdBindDescriptorSets(cmd, 0, layout, 0, 1, &sets[i], 0, NULL);
        vkCmdBindVertexBuffers(cmd, 0, 1, &vbuf, &voff);
        vkCmdDraw(cmd, 3, 1, 0, 0);
        vkCmdEndRenderPass(cmd);
        if (p->dst == 10) {
            struct BufferImageCopy copy = {0, 0, 0, 1, 0, 0, 1,
                0, 0, 0, W, H, 1};
            vkCmdCopyImageToBuffer(cmd, images[10], 6, rbuf, 1, &copy);
        } else {
            struct ImageBarrier bar = {45, NULL, 0x100, 0x20, 5, 5,
                UINT32_MAX, UINT32_MAX, images[p->dst], 1, 0, 1, 0, 1};
            vkCmdPipelineBarrier(cmd, 0x400, 0x80, 0, 0, NULL, 0, NULL,
                                 1, &bar);
        }
        r = vkEndCommandBuffer(cmd);
        if (r != 0) die("pass cmd end", r);
        submit_wait(cmd);
        printf("bloom draw %d/10 %s -> %ux%u ok\n", i + 1, p->name,
               vw[p->dst], vh[p->dst]);
    }
    unsigned char* px = NULL;
    r = vkMapMemory(dev, rmem, 0, (uint64_t)W * H * 4, 0, (void**)&px);
    if (r != 0) die("map readback", r);
    long sn, cn;
    unsigned char* scene = read_file(argv[2], &sn);
    unsigned char* cpu = read_file(argv[3], &cn);
    double mae = 0, halo = 0, corner = 0, fmean = 0, smean = 0;
    double core = 0, cpu_core = 0;
    int maxd = 0, within2 = 0, glow_px = 0, halo_n = 0, corner_n = 0;
    int core_n = 0, core_px = 0, cpu_core_px = 0;
    double max_gain = 0;
    static const double discs[2][2] = {{273, 298}, {581, 278}};
    for (uint32_t y = 0; y < H; y++)
        for (uint32_t x = 0; x < W; x++) {
            size_t at = ((size_t)y * W + x) * 4;
            double fl = 0, sl = 0;
            for (int c = 0; c < 3; c++) {
                int d = abs((int)px[at + c] - (int)cpu[at + c]);
                mae += d; if (d > maxd) maxd = d;
                if (d <= 2) within2++;
                fl += px[at + c]; sl += scene[at + c];
            }
            fl /= 3; sl /= 3;
            fmean += fl; smean += sl;
            double gain = fl - sl;
            if (gain > 10) glow_px++;
            if (gain > max_gain) max_gain = gain;
            double nearest = 1e9;
            for (int k = 0; k < 2; k++) {
                double dx = x - discs[k][0], dy = y - discs[k][1];
                double d = sqrt(dx * dx + dy * dy);
                if (d < nearest) nearest = d;
            }
            if (nearest < 24) {
                core += gain; core_n++;
                double cl = 0;
                for (int c = 0; c < 3; c++) cl += cpu[at + c];
                cpu_core += cl / 3 - sl;
            }
            if (px[at] >= 250 || px[at + 1] >= 250
                || px[at + 2] >= 250) core_px++;
            if (cpu[at] >= 250 || cpu[at + 1] >= 250
                || cpu[at + 2] >= 250) cpu_core_px++;
            if (nearest >= 60 && nearest < 120) { halo += gain; halo_n++; }
            if ((x < 60 || x >= W - 60) && (y < 60 || y >= H - 60)) {
                corner += gain; corner_n++;
            }
        }
    double npix = (double)W * H;
    mae /= npix * 3; halo /= halo_n; corner /= corner_n;
    core /= core_n; cpu_core /= core_n;
    fmean /= npix; smean /= npix;
    printf("bloom final mean lum %.2f scene %.2f gain %+.2f\n",
           fmean, smean, fmean - smean);
    printf("bloom halo_gain %.2f/255 corner_gain %.2f/255 "
           "glow_px %d max_gain %.1f/255\n",
           halo, corner, glow_px, max_gain);
    printf("bloom bright core core_gain %.2f/255 cpu %.2f/255 "
           "core_px %d cpu %d\n", core, cpu_core, core_px,
           cpu_core_px);
    printf("bloom gpu-vs-cpu mae %.3fB max %dB within2 %.2f%%\n",
           mae, maxd, 100.0 * within2 / (npix * 3));
    /* Bright-core pins: pre-calibration baseline was
       halo 3.94/255, glow_px 31694, core_px ~9742;
       calibrated halo/core must clear it, corner
       must stay a small fraction (no global wash),
       GPU core must match the CPU mirror. */
    if (!(halo > 4.5 && corner < halo / 3 && glow_px > 35000
          && core_px > 10500
          && fabs(core - cpu_core) < 1.0
          && abs(core_px - cpu_core_px) < 500
          && fmean > smean + 2.0)) {
        printf("FAIL bloom glow locality\n"); return 1;
    }
    if (!(mae < 2.0 && maxd <= 12)) {
        printf("FAIL bloom gpu-vs-cpu diff\n"); return 1;
    }
    FILE* out = fopen(argv[24], "wb");
    if (!out) { printf("FAIL open %s\n", argv[24]); return 1; }
    fprintf(out, "P6\n%u %u\n255\n", W, H);
    for (uint32_t i = 0; i < W * H; i++)
        fwrite(px + (size_t)i * 4, 1, 3, out);
    fclose(out);
    printf("bloom final ppm -> %s (build/ only)\n", argv[24]);
    out = fopen(argv[25], "wb");
    if (!out) { printf("FAIL open %s\n", argv[25]); return 1; }
    fprintf(out, "P6\n%u %u\n255\n", W, H);
    for (uint32_t i = 0; i < W * H; i++) {
        unsigned char g[3];
        for (int c = 0; c < 3; c++) {
            int d = ((int)px[(size_t)i * 4 + c]
                     - (int)scene[(size_t)i * 4 + c]) * 4;
            g[c] = (unsigned char)(d < 0 ? 0 : d > 255 ? 255 : d);
        }
        fwrite(g, 1, 3, out);
    }
    fclose(out);
    printf("bloom glow x4 ppm -> %s (build/ only)\n", argv[25]);
    vkUnmapMemory(dev, rmem);
    printf("swiftshader bloom pyramid ok: 10 draws, "
           "extract+4 down+4 up+composite, %ux%u\n", W, H);
    return 0;
}
|}

let payloads = [
  "eevee-shader-gpu-frame.vert.spv";
  "eevee-shader-gpu-bloom-scene.rgba.bin";
  "eevee-shader-gpu-bloom-cpu-final.rgba.bin";
  "eevee-shader-gpu-bloom-pyramid-extract.frag.spv";
  "eevee-shader-gpu-bloom-pyramid-extract.uniform.bin";
  "eevee-shader-gpu-bloom-down1.frag.spv";
  "eevee-shader-gpu-bloom-down1.uniform.bin";
  "eevee-shader-gpu-bloom-down2.frag.spv";
  "eevee-shader-gpu-bloom-down2.uniform.bin";
  "eevee-shader-gpu-bloom-down3.frag.spv";
  "eevee-shader-gpu-bloom-down3.uniform.bin";
  "eevee-shader-gpu-bloom-down4.frag.spv";
  "eevee-shader-gpu-bloom-down4.uniform.bin";
  "eevee-shader-gpu-bloom-up3.frag.spv";
  "eevee-shader-gpu-bloom-up3.uniform.bin";
  "eevee-shader-gpu-bloom-up2.frag.spv";
  "eevee-shader-gpu-bloom-up2.uniform.bin";
  "eevee-shader-gpu-bloom-up1.frag.spv";
  "eevee-shader-gpu-bloom-up1.uniform.bin";
  "eevee-shader-gpu-bloom-up0.frag.spv";
  "eevee-shader-gpu-bloom-up0.uniform.bin";
  "eevee-shader-gpu-bloom-composite.frag.spv";
  "eevee-shader-gpu-bloom-composite.uniform.bin";
  "eevee-shader-gpu-bloom-pyramid-final.ppm";
  "eevee-shader-gpu-bloom-pyramid-glow.ppm";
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
  let cc_ok = Sys.command "command -v cc >/dev/null 2>&1" = 0 in
  Printf.printf "census cc %s\n%!" (if cc_ok then "present" else "ABSENT");
  Printf.printf "census libvulkan %s\n%!"
    (if file_exists libvulkan then libvulkan else "ABSENT");
  Printf.printf "census swiftshader icd %s\n%!"
    (if file_exists icd then icd else "ABSENT");
  if not (cc_ok && file_exists libvulkan && file_exists icd) then begin
    prerr_endline
      "BLOCKED: SwiftShader bloom probe needs cc + libvulkan.so.1 + \
       vk_swiftshader_icd.json; in-crate lowering selftest passed, \
       pyramid draw NOT verified";
    exit 3
  end;
  Unix.putenv "TMPDIR" (Filename.concat (Sys.getcwd ()) work_dir);
  let c_path = work_dir ^ "/eevee-bloom-pyramid-harness.c" in
  let harness = work_dir ^ "/eevee-bloom-pyramid-harness" in
  write_file c_path c_harness;
  let code =
    run [ "cc"; "-O1"; "-Wall"; "-o"; harness; c_path;
          "-Wl,-rpath,/usr/lib/x86_64-linux-gnu";
          "-l:libvulkan.so.1"; "-lm" ]
  in
  if code <> 0 then exit code;
  Unix.putenv "VK_ICD_FILENAMES" icd;
  let code =
    run (harness :: List.map (fun v -> work_dir ^ "/" ^ v) payloads)
  in
  if code <> 0 then exit code;
  print_endline
    "bloom probe ok: selftest + SwiftShader pyramid 10 draws \
     (build/ only, bob traced sole acceptance)"
