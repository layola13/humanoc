(* hb_eevee_shader probe: rattle --unproved + std .rti + selftest;
   SwiftShader harness, build/ only.
   Usage: ocaml -I tools crates/hb_eevee_shader/probe.ml *)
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
/* Frame draw (welcome 5-variant bands, build/ only). */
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
static Handle phys_g; static Handle dev_g;
static Handle queue_g; static Handle cpool_g;
static Handle alloc_mem(struct MemReq* req, uint32_t want);
static Handle make_buffer(uint64_t size, uint32_t usage, Handle* out_mem);
static void fill_buffer(Handle mem, const void* data, size_t n);
static unsigned char* read_file(const char* path, long* out_n);
static void submit_wait(Handle cmd) {
    struct FenceCI fci = {8, NULL, 0}; Handle fence = NULL;
    VkResult r = vkCreateFence(dev_g, &fci, NULL, &fence);
    if (r != 0) { printf("FAIL fence -> %d\n", r); exit(1); }
    struct SubmitCI sub = {4, NULL, 0, NULL, NULL, 1, &cmd, 0, NULL};
    r = vkQueueSubmit(queue_g, 1, &sub, fence);
    if (r != 0) { printf("FAIL submit -> %d\n", r); exit(1); }
    r = vkWaitForFences(dev_g, 1, &fence, 1, 10000000000ull);
    if (r != 0) { printf("FAIL fence wait -> %d\n", r); exit(1); }
}
static Handle new_cmd(void) {
    struct CmdBufAllocCI ci = {40, NULL, cpool_g, 0, 1};
    Handle cmd = NULL;
    VkResult r = vkAllocateCommandBuffers(dev_g, &ci, &cmd);
    if (r != 0) { printf("FAIL cmd alloc -> %d\n", r); exit(1); }
    struct CmdBufBeginCI bci = {42, NULL, 0, NULL};
    r = vkBeginCommandBuffer(cmd, &bci);
    if (r != 0) { printf("FAIL cmd begin -> %d\n", r); exit(1); }
    return cmd;
}
static Handle tex_image_g[8]; static int tex_image_n_g;
/* Upload texture (mips>1: halving levels; HB_ENV_MAX_LOD=0
   clamps lod for the negative probe). Image handles kept
   in tex_image_g for the shadowDepth second view. */
static void make_texture(const char* path, uint32_t w, uint32_t h,
        uint32_t format, uint32_t aspect, int compare, int mips,
        const char* lod_env,
        Handle* out_view, Handle* out_sampler) {
    long n; unsigned char* data = read_file(path, &n);
    Handle smem = NULL;
    Handle sbuf = make_buffer((uint64_t)n, 1, &smem); /* TRANSFER_SRC */
    fill_buffer(smem, data, (size_t)n);
    struct ImageCI ici = {14, NULL, 0, 1, format, w, h, 1,
        (uint32_t)mips, 1, 1, 0, 4 | 2, 0, 0, NULL, 0};
    Handle image = NULL;
    VkResult r = vkCreateImage(dev_g, &ici, NULL, &image);
    if (r != 0) { printf("FAIL tex image %s -> %d\n", path, r); exit(1); }
    struct MemReq req; vkGetImageMemoryRequirements(dev_g, image, &req);
    Handle mem = alloc_mem(&req, 1);
    r = vkBindImageMemory(dev_g, image, mem, 0);
    if (r != 0) { printf("FAIL tex bind -> %d\n", r); exit(1); }
    Handle cmd = new_cmd();
    struct ImageBarrier bar = {45, NULL, 0, 0x1000, 0, 7,
        UINT32_MAX, UINT32_MAX, image, aspect, 0,
        (uint32_t)mips, 0, 1};
    vkCmdPipelineBarrier(cmd, 1, 0x1000, 0, 0, NULL, 0, NULL, 1, &bar);
    uint64_t off = 0;
    for (int lv = 0; lv < mips; lv++) {
        uint32_t lw = w >> lv, lh = h >> lv;
        struct BufferImageCopy copy = {off, 0, 0, aspect,
            (uint32_t)lv, 0, 1, 0, 0, 0, lw, lh, 1};
        vkCmdCopyBufferToImage(cmd, sbuf, image, 7, 1, &copy);
        /* RGBA16F(97) 8B/texel else 4B; byte check loud. */
        off += (uint64_t)lw * lh * (format == 97 ? 8 : 4);
    }
    if ((long)off != n) { printf("FAIL tex bytes %s\n", path); exit(1); }
    bar.srcAccess = 0x1000; bar.dstAccess = 0x20;
    bar.oldLayout = 7; bar.newLayout = 5;
    vkCmdPipelineBarrier(cmd, 0x1000, 0x80, 0, 0, NULL, 0, NULL, 1, &bar);
    r = vkEndCommandBuffer(cmd);
    if (r != 0) { printf("FAIL tex cmd end -> %d\n", r); exit(1); }
    submit_wait(cmd);
    struct ImageViewCI ivci = {15, NULL, 0, image, 1, format,
        {0, 0, 0, 0}, aspect, 0, (uint32_t)mips, 0, 1};
    r = vkCreateImageView(dev_g, &ivci, NULL, out_view);
    if (r != 0) { printf("FAIL tex view -> %d\n", r); exit(1); }
    uint32_t filter = compare ? 0 : 1;
    const char* lod_s = lod_env ? getenv(lod_env) : NULL;
    float maxlod = lod_s ? (float)atof(lod_s) : 4.0f;
    struct SamplerCI sci = {31, NULL, 0, filter, filter,
        mips > 1 ? 1u : 0u, 2, 2, 2, 0,
        0, 1.0f, compare ? 1u : 0u, 3, 0, maxlod, 0, 0};
    r = vkCreateSampler(dev_g, &sci, NULL, out_sampler);
    if (r != 0) { printf("FAIL sampler -> %d\n", r); exit(1); }
    tex_image_g[tex_image_n_g++] = image;
    printf("texture %s %ux%u fmt %u mips %d maxlod %.1f sampled\n",
           path, w, h, format, mips, maxlod);
}
static uint32_t find_mem(uint32_t typeBits, uint32_t want) {
    unsigned char props[1024]; memset(props, 0, sizeof(props));
    vkGetPhysicalDeviceMemoryProperties(phys_g, props);
    uint32_t count; memcpy(&count, props, 4);
    for (uint32_t i = 0; i < count; i++) {
        uint32_t flags; memcpy(&flags, props + 4 + i * 8, 4);
        if ((typeBits & (1u << i)) && (flags & want) == want) return i;
    }
    fprintf(stderr, "no memory type bits=%u want=%u\n", typeBits, want); exit(1);
}
static Handle alloc_mem(struct MemReq* req, uint32_t want) {
    struct MemAlloc ai = {5, NULL, req->size, find_mem(req->typeBits, want), 0};
    Handle mem = NULL;
    VkResult r = vkAllocateMemory(dev_g, &ai, NULL, &mem);
    if (r != 0) { fprintf(stderr, "vkAllocateMemory -> %d\n", r); exit(1); }
    return mem;
}
static Handle make_buffer(uint64_t size, uint32_t usage, Handle* out_mem) {
    struct BufferCI ci = {12, NULL, 0, size, usage, 0, 0, NULL};
    Handle buf = NULL;
    VkResult r = vkCreateBuffer(dev_g, &ci, NULL, &buf);
    if (r != 0) { fprintf(stderr, "vkCreateBuffer -> %d\n", r); exit(1); }
    struct MemReq req; vkGetBufferMemoryRequirements(dev_g, buf, &req);
    *out_mem = alloc_mem(&req, 2 | 4); /* HOST_VISIBLE|HOST_COHERENT */
    r = vkBindBufferMemory(dev_g, buf, *out_mem, 0);
    if (r != 0) { fprintf(stderr, "vkBindBufferMemory -> %d\n", r); exit(1); }
    return buf;
}
static void fill_buffer(Handle mem, const void* data, size_t n) {
    void* p = NULL;
    VkResult r = vkMapMemory(dev_g, mem, 0, n, 0, &p);
    if (r != 0) { fprintf(stderr, "vkMapMemory -> %d\n", r); exit(1); }
    memcpy(p, data, n); vkUnmapMemory(dev_g, mem);
}
static unsigned char* read_file(const char* path, long* out_n) {
    FILE* f = fopen(path, "rb");
    if (!f) { fprintf(stderr, "cannot open %s\n", path); exit(2); }
    fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
    unsigned char* buf = malloc(n > 0 ? n : 1);
    if (n > 0 && fread(buf, 1, n, f) != (size_t)n) exit(2);
    fclose(f); *out_n = n; return buf;
}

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
    /* argv: 40 harness paths (frag/bin/tex/ppm). */
    if (argc != 40) { fprintf(stderr, "usage: harness ... 40 args\n"); return 2; }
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
    phys_g = phys; dev_g = dev;

    Handle* mods = malloc(14 * sizeof(Handle));
    uint32_t* first_frag = NULL;
    size_t first_frag_words = 0;
    for (int i = 1; i <= 14; i++) {
        size_t nwords;
        uint32_t* words = read_spv(argv[i], &nwords);
        if (i == 2) { first_frag = words; first_frag_words = nwords; }
        VkResult mr;
        mods[i - 1] = make_module(dev, words, nwords, &mr);
        printf("vkCreateShaderModule %s (%zu words) -> %d\n",
               argv[i], nwords, mr);
        if (mr != 0) { printf("FAIL module creation\n"); return 1; }
    }

    /* Pipeline link: set0/binding0 uniform; aPos/aNormal/
       aColor vec3 at locations 0/1/2. */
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
    for (int i = 2; i <= 8; i++) {
        stages[1].module = mods[i - 1];
        Handle pipeline = NULL;
        r = vkCreateGraphicsPipelines(dev, NULL, 1, &pci, NULL, &pipeline);
        printf("vkCreateGraphicsPipelines %s -> %d\n", argv[i], r);
        if (r != 0) { printf("FAIL pipeline creation\n"); return 1; }
        vkDestroyPipeline(dev, pipeline, NULL);
    }

    /* Negative: corrupted fragment must not link (forked). */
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

    /* Welcome frame: 854x480 5 bands, PPM build/ only;
       not Eevee pass/acceptance (bob traced). */
    {
        const uint32_t W = 854, H = 480, BAND = 96;
        Handle queue = NULL;
        vkGetDeviceQueue(dev, family, 0, &queue);
        struct ImageCI ici2 = {14, NULL, 0, 1, 37, W, H, 1, 1, 1, 1, 0,
            1 | 16, 0, 0, NULL, 0}; /* R8G8B8A8, TRANSFER_SRC|COLOR */
        Handle image = NULL;
        r = vkCreateImage(dev, &ici2, NULL, &image);
        if (r != 0) { printf("FAIL vkCreateImage -> %d\n", r); return 1; }
        struct MemReq ireq; vkGetImageMemoryRequirements(dev, image, &ireq);
        Handle imem = alloc_mem(&ireq, 1); /* DEVICE_LOCAL */
        r = vkBindImageMemory(dev, image, imem, 0);
        if (r != 0) { printf("FAIL vkBindImageMemory -> %d\n", r); return 1; }
        struct ImageViewCI ivci = {15, NULL, 0, image, 1, 37,
            {0, 0, 0, 0}, 1, 0, 1, 0, 1};
        Handle view = NULL;
        r = vkCreateImageView(dev, &ivci, NULL, &view);
        if (r != 0) { printf("FAIL vkCreateImageView -> %d\n", r); return 1; }
        struct AttachDesc attach2 = {0, 37, 1, 1, 0, 2, 1, 0, 6};
        struct RenderPassCI rpci2 = {38, NULL, 0, 1, &attach2, 1, &sub, 0, NULL};
        Handle rp2 = NULL;
        r = vkCreateRenderPass(dev, &rpci2, NULL, &rp2);
        if (r != 0) { printf("FAIL frame render pass -> %d\n", r); return 1; }
        struct FramebufferCI fbci = {37, NULL, 0, rp2, 1, &view, W, H, 1};
        Handle fb = NULL;
        r = vkCreateFramebuffer(dev, &fbci, NULL, &fb);
        if (r != 0) { printf("FAIL vkCreateFramebuffer -> %d\n", r); return 1; }
        /* Vertex buffer: fullscreen triangle, varying
           normal/colour so lit bands shade across. */
        float verts[27] = {
            -1, -1, 0,  -0.5f, -0.3f, 1,  0.6f, 0.8f, 1,
             3, -1, 0,   0.6f, -0.2f, 1,  1, 0.85f, 0.7f,
            -1,  3, 0,  -0.2f,  0.7f, 1,  0.9f, 0.9f, 0.9f };
        Handle vmem = NULL;
        Handle vbuf = make_buffer(sizeof(verts), 128, &vmem);
        fill_buffer(vmem, verts, sizeof(verts));
        /* Descriptor pool/sets + uniform buffers. */
        struct DescPoolSize psize = {6, 5};
        struct DescPoolCI dpci = {33, NULL, 0, 5, 1, &psize};
        Handle pool = NULL;
        r = vkCreateDescriptorPool(dev, &dpci, NULL, &pool);
        if (r != 0) { printf("FAIL descriptor pool -> %d\n", r); return 1; }
        Handle set_layouts[5] = {dsl, dsl, dsl, dsl, dsl};
        struct DescSetAllocCI dsaci = {34, NULL, pool, 5, set_layouts};
        Handle sets[5] = {NULL, NULL, NULL, NULL, NULL};
        r = vkAllocateDescriptorSets(dev, &dsaci, sets);
        if (r != 0) { printf("FAIL descriptor sets -> %d\n", r); return 1; }
        for (int i = 0; i < 5; i++) {
            long n; unsigned char* data = read_file(argv[15 + i], &n);
            Handle umem = NULL;
            Handle ubuf = make_buffer((uint64_t)n, 16, &umem);
            fill_buffer(umem, data, (size_t)n);
            struct DescBufferInfo dbi = {ubuf, 0, (uint64_t)n};
            struct WriteDesc wd = {35, NULL, sets[i], 0, 0, 1, 6,
                NULL, &dbi, NULL};
            vkUpdateDescriptorSets(dev, 1, &wd, 0, NULL);
            printf("frame band %d uniform %s %ldB bound set0/binding0\n",
                   i, argv[15 + i], n);
        }
        /* One pipeline per band (static viewport/scissor
           = band), frame vertex mods[8], frag mods[9..13]. */
        Handle pipes[5];
        stages[0].module = mods[8];
        pci.renderPass = rp2;
        for (int i = 0; i < 5; i++) {
            vp.x = 0; vp.y = (float)(i * BAND); vp.w = W; vp.h = BAND;
            sc.x = 0; sc.y = (int32_t)(i * BAND); sc.w = W; sc.h = BAND;
            stages[1].module = mods[9 + i];
            pipes[i] = NULL;
            r = vkCreateGraphicsPipelines(dev, NULL, 1, &pci, NULL, &pipes[i]);
            printf("vkCreateGraphicsPipelines frame band %d %s -> %d\n",
                   i, argv[10 + i], r);
            if (r != 0) { printf("FAIL frame pipeline\n"); return 1; }
        }
        Handle rmem = NULL;
        Handle rbuf = make_buffer((uint64_t)W * H * 4, 2, &rmem);
        struct CmdPoolCI cpci = {39, NULL, 0, family};
        Handle cpool = NULL;
        r = vkCreateCommandPool(dev, &cpci, NULL, &cpool);
        if (r != 0) { printf("FAIL command pool -> %d\n", r); return 1; }
        struct CmdBufAllocCI cbaci = {40, NULL, cpool, 0, 1};
        Handle cmd = NULL;
        r = vkAllocateCommandBuffers(dev, &cbaci, &cmd);
        if (r != 0) { printf("FAIL command buffer -> %d\n", r); return 1; }
        struct CmdBufBeginCI cbbci = {42, NULL, 0, NULL};
        r = vkBeginCommandBuffer(cmd, &cbbci);
        if (r != 0) { printf("FAIL begin cmd -> %d\n", r); return 1; }
        struct ClearColor clear = {0, 0, 0, 1, {0}};
        struct RenderPassBeginCI rpbi = {43, NULL, rp2, fb,
            0, 0, W, H, 1, &clear};
        vkCmdBeginRenderPass(cmd, &rpbi, 0);
        uint64_t voff = 0;
        for (int i = 0; i < 5; i++) {
            vkCmdBindPipeline(cmd, 0, pipes[i]);
            vkCmdBindDescriptorSets(cmd, 0, layout, 0, 1, &sets[i], 0, NULL);
            vkCmdBindVertexBuffers(cmd, 0, 1, &vbuf, &voff);
            vkCmdDraw(cmd, 3, 1, 0, 0);
        }
        vkCmdEndRenderPass(cmd);
        struct BufferImageCopy copy = {0, 0, 0, 1, 0, 0, 1,
            0, 0, 0, W, H, 1};
        vkCmdCopyImageToBuffer(cmd, image, 6, rbuf, 1, &copy);
        r = vkEndCommandBuffer(cmd);
        if (r != 0) { printf("FAIL end cmd -> %d\n", r); return 1; }
        struct FenceCI fci = {8, NULL, 0};
        Handle fence = NULL;
        r = vkCreateFence(dev, &fci, NULL, &fence);
        if (r != 0) { printf("FAIL fence -> %d\n", r); return 1; }
        struct SubmitCI submit = {4, NULL, 0, NULL, NULL, 1, &cmd, 0, NULL};
        r = vkQueueSubmit(queue, 1, &submit, fence);
        if (r != 0) { printf("FAIL vkQueueSubmit -> %d\n", r); return 1; }
        r = vkWaitForFences(dev, 1, &fence, 1, 10000000000ull);
        if (r != 0) { printf("FAIL vkWaitForFences -> %d\n", r); return 1; }
        printf("frame draw submitted+waited ok (5 draws, %ux%u)\n", W, H);
        unsigned char* px = NULL;
        r = vkMapMemory(dev, rmem, 0, (uint64_t)W * H * 4, 0, (void**)&px);
        if (r != 0) { printf("FAIL map readback -> %d\n", r); return 1; }
        const char* names[5] = {"lit/floor", "unlit/glow_l",
            "body-coat-vcolor/body", "logo-emission/logo",
            "world-background/world"};
        double mean[5][3];
        for (int i = 0; i < 5; i++) {
            double sum[3] = {0, 0, 0}; int lo = 255, hi = 0;
            for (uint32_t y = i * BAND; y < (i + 1) * BAND; y++)
                for (uint32_t x = 0; x < W; x++) {
                    unsigned char* p = px + ((size_t)y * W + x) * 4;
                    sum[0] += p[0]; sum[1] += p[1]; sum[2] += p[2];
                    int lum = (p[0] + p[1] + p[2]) / 3;
                    if (lum < lo) lo = lum;
                    if (lum > hi) hi = lum;
                }
            double npix = (double)W * BAND;
            mean[i][0] = sum[0] / npix; mean[i][1] = sum[1] / npix;
            mean[i][2] = sum[2] / npix;
            printf("frame band %d %s mean rgb %.1f %.1f %.1f lum %d..%d\n",
                   i, names[i], mean[i][0], mean[i][1], mean[i][2], lo, hi);
            if (hi == 0) { printf("FAIL frame band %d black\n", i); return 1; }
        }
        /* Pixel verdicts: world = background, lit bands shade. */
        if (mean[4][0] < 35 || mean[4][0] > 41 || mean[4][1] < 45 ||
            mean[4][1] > 51 || mean[4][2] < 49 || mean[4][2] > 55) {
            printf("FAIL world band != background\n"); return 1;
        }
        if (mean[1][0] < 200 || mean[3][0] < 200) {
            printf("FAIL emission band not saturated\n"); return 1;
        }
        /* +15 recount 2027-01-02: direct stack
           coupling (crate::stackdirect) attenuates
           the body base under its 0.6 coat, body
           mean R 30.6 -> 23.3 vs floor 4.6. */
        if (mean[2][0] <= mean[0][0] + 15) {
            printf("FAIL body band not brighter than floor band\n");
            return 1;
        }
        FILE* out = fopen(argv[20], "wb");
        if (!out) { printf("FAIL open %s\n", argv[20]); return 1; }
        fprintf(out, "P6\n%u %u\n255\n", W, H);
        for (uint32_t i = 0; i < W * H; i++)
            fwrite(px + (size_t)i * 4, 1, 3, out);
        fclose(out);
        vkUnmapMemory(dev, rmem);
        printf("frame ppm -> %s (build/ only, not preview/ledger)\n",
               argv[20]);
        /* Channel frame: floor 5 bands; envAtlas b1,
           planar b2, shadow compare b3 + plain-depth
           second view b6 (PCSS blocker), LUTs b4/b5. */
        queue_g = queue; cpool_g = cpool;
        Handle tex_view[5], tex_sampler[5];
        make_texture(argv[31], 128, 128, 97, 1, 0, 5, "HB_ENV_MAX_LOD", &tex_view[0], &tex_sampler[0]);
        make_texture(argv[32], 256, 256, 97, 1, 0, 5, "HB_PLANAR_MAX_LOD", &tex_view[1], &tex_sampler[1]);
        make_texture(argv[33], 256, 256, 126, 2, 1, 1, NULL, &tex_view[2], &tex_sampler[2]);
        make_texture(argv[34], 64, 64, 97, 1, 0, 1, NULL, &tex_view[3], &tex_sampler[3]);
        make_texture(argv[39], 17, 18, 97, 1, 0, 1, NULL, &tex_view[4], &tex_sampler[4]);
        Handle shadow_depth_view = NULL, shadow_depth_sampler = NULL;
        { struct ImageViewCI ivci = {15, NULL, 0, tex_image_g[2], 1, 126, {0,0,0,0}, 2, 0, 1, 0, 1};
          r = vkCreateImageView(dev, &ivci, NULL, &shadow_depth_view);
          if (r != 0) { printf("FAIL shadowDepth view -> %d\n", r); return 1; }
          struct SamplerCI sci = {31, NULL, 0, 0, 0, 0, 2, 2, 2, 0, 0, 1.0f, 0, 3, 0, 0.0f, 0, 0};
          r = vkCreateSampler(dev, &sci, NULL, &shadow_depth_sampler);
          if (r != 0) { printf("FAIL shadowDepth sampler -> %d\n", r); return 1; }
          printf("texture shadowDepth second view binding 6 sampled\n"); }
        struct DescBinding cbind[7] = {
            {0, 6, 1, 16, NULL}, {1, 1, 1, 16, NULL},
            {2, 1, 1, 16, NULL}, {3, 1, 1, 16, NULL},
            {4, 1, 1, 16, NULL}, {5, 1, 1, 16, NULL},
            {6, 1, 1, 16, NULL}};
        struct DescLayoutCI cdslci = {32, NULL, 0, 7, cbind};
        Handle cdsl = NULL;
        r = vkCreateDescriptorSetLayout(dev, &cdslci, NULL, &cdsl);
        if (r != 0) { printf("FAIL channel dsl -> %d\n", r); return 1; }
        struct LayoutCI clci = {30, NULL, 0, 1, &cdsl, 0, NULL};
        Handle clayout = NULL;
        r = vkCreatePipelineLayout(dev, &clci, NULL, &clayout);
        if (r != 0) { printf("FAIL channel layout -> %d\n", r); return 1; }
        struct DescPoolSize cpsizes[2] = {{6, 6}, {1, 42}};
        struct DescPoolCI cdpci = {33, NULL, 0, 6, 2, cpsizes};
        Handle cpool2 = NULL;
        r = vkCreateDescriptorPool(dev, &cdpci, NULL, &cpool2);
        if (r != 0) { printf("FAIL channel pool -> %d\n", r); return 1; }
        Handle clayouts[6] = {cdsl, cdsl, cdsl, cdsl, cdsl, cdsl};
        struct DescSetAllocCI cdsaci = {34, NULL, cpool2, 6, clayouts};
        Handle csets[6];
        r = vkAllocateDescriptorSets(dev, &cdsaci, csets);
        if (r != 0) { printf("FAIL channel sets -> %d\n", r); return 1; }
        for (int i = 0; i < 5; i++) {
            long n; unsigned char* data = read_file(argv[26 + i], &n);
            Handle umem = NULL;
            Handle ubuf = make_buffer((uint64_t)n, 16, &umem);
            fill_buffer(umem, data, (size_t)n);
            struct DescBufferInfo dbi = {ubuf, 0, (uint64_t)n};
            struct WriteDesc wd = {35, NULL, csets[i], 0, 0, 1, 6,
                NULL, &dbi, NULL};
            vkUpdateDescriptorSets(dev, 1, &wd, 0, NULL);
            for (int t = 0; t < 5; t++) {
                struct DescImageInfo dii = {tex_sampler[t],
                    tex_view[t], 5};
                struct WriteDesc tw = {35, NULL, csets[i],
                    (uint32_t)(t + 1), 0, 1, 1, &dii, NULL, NULL};
                vkUpdateDescriptorSets(dev, 1, &tw, 0, NULL);
            }
            { struct DescImageInfo dii = {shadow_depth_sampler, shadow_depth_view, 5};
              struct WriteDesc tw = {35, NULL, csets[i], 6, 0, 1, 1, &dii, NULL, NULL};
              vkUpdateDescriptorSets(dev, 1, &tw, 0, NULL); }
        }
        Handle cpipes[5];
        pci.layout = clayout;
        for (int i = 0; i < 5; i++) {
            size_t nw; uint32_t* words = read_spv(argv[21 + i], &nw);
            VkResult mr; Handle cmod = make_module(dev, words, nw, &mr);
            printf("vkCreateShaderModule %s (%zu words) -> %d\n",
                   argv[21 + i], nw, mr);
            if (mr != 0) { printf("FAIL channel module\n"); return 1; }
            vp.x = 0; vp.y = (float)(i * BAND); vp.w = W; vp.h = BAND;
            sc.x = 0; sc.y = (int32_t)(i * BAND); sc.w = W; sc.h = BAND;
            stages[0].module = mods[8]; stages[1].module = cmod;
            cpipes[i] = NULL;
            r = vkCreateGraphicsPipelines(dev, NULL, 1, &pci, NULL,
                                          &cpipes[i]);
            printf("vkCreateGraphicsPipelines channel band %d %s -> %d\n",
                   i, argv[21 + i], r);
            if (r != 0) { printf("FAIL channel pipeline\n"); return 1; }
        }
        Handle cmd2 = new_cmd();
        struct RenderPassBeginCI rpbi2 = {43, NULL, rp2, fb,
            0, 0, W, H, 1, &clear};
        vkCmdBeginRenderPass(cmd2, &rpbi2, 0);
        for (int i = 0; i < 5; i++) {
            vkCmdBindPipeline(cmd2, 0, cpipes[i]);
            vkCmdBindDescriptorSets(cmd2, 0, clayout, 0, 1,
                                    &csets[i], 0, NULL);
            vkCmdBindVertexBuffers(cmd2, 0, 1, &vbuf, &voff);
            vkCmdDraw(cmd2, 3, 1, 0, 0);
        }
        vkCmdEndRenderPass(cmd2);
        vkCmdCopyImageToBuffer(cmd2, image, 6, rbuf, 1, &copy);
        r = vkEndCommandBuffer(cmd2);
        if (r != 0) { printf("FAIL channel cmd end -> %d\n", r); return 1; }
        submit_wait(cmd2);
        printf("channel draw submitted+waited ok (5 draws, %ux%u)\n", W, H);
        r = vkMapMemory(dev, rmem, 0, (uint64_t)W * H * 4, 0,
                        (void**)&px);
        if (r != 0) { printf("FAIL channel map -> %d\n", r); return 1; }
        const char* cnames[5] = {"none", "env", "planar",
            "shadow", "all"};
        double cmean[5][3]; double clum[5];
        for (int i = 0; i < 5; i++) {
            double sum[3] = {0, 0, 0};
            for (uint32_t y = i * BAND; y < (i + 1) * BAND; y++)
                for (uint32_t x = 0; x < W; x++) {
                    unsigned char* p = px + ((size_t)y * W + x) * 4;
                    sum[0] += p[0]; sum[1] += p[1]; sum[2] += p[2];
                }
            double npix = (double)W * BAND;
            cmean[i][0] = sum[0] / npix; cmean[i][1] = sum[1] / npix;
            cmean[i][2] = sum[2] / npix;
            clum[i] = (cmean[i][0] + cmean[i][1] + cmean[i][2]) / 3;
            printf("channel band %d %s mean rgb %.1f %.1f %.1f lum %.1f\n",
                   i, cnames[i], cmean[i][0], cmean[i][1],
                   cmean[i][2], clum[i]);
        }
        /* Shadow centre vs edge (band 3, middle rows),
           plus the same centre window in the none band
           (band 0): identical view/ambient, so the
           centre difference isolates the shadow. */
        double centre = 0, edge = 0, none_centre = 0;
        int cn = 0, en = 0;
        for (uint32_t y = 3 * BAND + 32; y < 3 * BAND + 64; y++) {
            for (uint32_t x = 342; x < 512; x++) {
                unsigned char* p = px + ((size_t)y * W + x) * 4;
                centre += (p[0] + p[1] + p[2]) / 3.0; cn++;
                unsigned char* q =
                    px + ((size_t)(y - 3 * BAND) * W + x) * 4;
                none_centre += (q[0] + q[1] + q[2]) / 3.0;
            }
            for (uint32_t x = 0; x < 128; x++) {
                unsigned char* p = px + ((size_t)y * W + x) * 4;
                edge += (p[0] + p[1] + p[2]) / 3.0; en++;
            }
        }
        centre /= cn; edge /= en; none_centre /= cn;
        printf("channel shadow centre lum %.1f edge lum %.1f "
               "none centre lum %.1f\n",
               centre, edge, none_centre);
        printf("channel deltas vs none: env %+.1f planar %+.1f "
               "shadow %+.1f all %+.1f\n", clum[1] - clum[0],
               clum[2] - clum[0], clum[3] - clum[0],
               clum[4] - clum[0]);
        if (!(clum[1] > clum[0] + 1.0)) {
            printf("FAIL env band not brighter\n"); return 1; }
        if (!(clum[2] > clum[0] + 1.0)) {
            printf("FAIL planar band not brighter\n"); return 1; }
        /* Shadow gate recalibrated 2027-01-02: direct
           then ambient diffuse coupling attenuate the
           grazing edge more than the centre (centre/
           edge 4.3/18.5 -> 3.3/3.7 -> 2.5/1.7), so
           centre-vs-edge no longer isolates shadow;
           gate centre vs none band (same view/ambient,
           shadow delta unchanged -0.6 band mean). */
        if (!(clum[3] < clum[0] - 0.3
              && centre < none_centre - 0.2)) {
            printf("FAIL shadow band not darker centre\n"); return 1; }
        /* Overshoot gates (pre deltas +7.2/+19.0/+25.0):
           planar <2x env, all partitions not sums. */
        double d_env = clum[1] - clum[0];
        double d_planar = clum[2] - clum[0];
        double d_shadow = clum[3] - clum[0];
        double d_all = clum[4] - clum[0];
        if (!(d_planar < 2.0 * d_env && d_all < 18.0
              && d_all < d_env + d_planar + d_shadow - 1.0
              && clum[4] > clum[2] + 0.5)) {
            printf("FAIL channel overshoot convergence\n");
            return 1; }
        /* HDR+BRDF-LUT gate: env delta > RGBA8-era +7.7
           with split-sum LUT factor (zeroed LUT gives
           delta 0.0 and trips env-brighter above). */
        if (!getenv("HB_ENV_MAX_LOD") && !(d_env > 8.0)) {
            printf("FAIL env HDR delta (RGBA8 clamp?)\n");
            return 1; }
        FILE* cout = fopen(argv[35], "wb");
        if (!cout) { printf("FAIL open %s\n", argv[35]); return 1; }
        fprintf(cout, "P6\n%u %u\n255\n", W, H);
        for (uint32_t i = 0; i < W * H; i++)
            fwrite(px + (size_t)i * 4, 1, 3, cout);
        fclose(cout);
        vkUnmapMemory(dev, rmem);
        printf("channel ppm -> %s (build/ only)\n", argv[35]);
        /* Bloom extract over generated bright-blob
           texture (synthetic, not a scene bloom pass). */
        {
            long n; unsigned char* data = read_file(argv[37], &n);
            Handle umem = NULL;
            Handle ubuf = make_buffer((uint64_t)n, 16, &umem);
            fill_buffer(umem, data, (size_t)n);
            struct DescBufferInfo dbi = {ubuf, 0, (uint64_t)n};
            struct WriteDesc wd = {35, NULL, csets[5], 0, 0, 1, 6,
                NULL, &dbi, NULL};
            vkUpdateDescriptorSets(dev, 1, &wd, 0, NULL);
            struct DescImageInfo dii = {tex_sampler[1], tex_view[1], 5};
            struct WriteDesc tw = {35, NULL, csets[5], 1, 0, 1, 1,
                &dii, NULL, NULL};
            vkUpdateDescriptorSets(dev, 1, &tw, 0, NULL);
            for (int t = 1; t < 4; t++) {
                struct DescImageInfo di2 = {tex_sampler[t],
                    tex_view[t], 5};
                struct WriteDesc tw2 = {35, NULL, csets[5],
                    (uint32_t)(t + 1), 0, 1, 1, &di2, NULL, NULL};
                vkUpdateDescriptorSets(dev, 1, &tw2, 0, NULL);
            }
            size_t nw; uint32_t* words = read_spv(argv[36], &nw);
            VkResult mr; Handle bmod = make_module(dev, words, nw, &mr);
            printf("vkCreateShaderModule %s (%zu words) -> %d\n",
                   argv[36], nw, mr);
            if (mr != 0) { printf("FAIL bloom module\n"); return 1; }
            vp.x = 0; vp.y = 0; vp.w = W; vp.h = H;
            sc.x = 0; sc.y = 0; sc.w = W; sc.h = H;
            stages[1].module = bmod;
            Handle bpipe = NULL;
            r = vkCreateGraphicsPipelines(dev, NULL, 1, &pci, NULL,
                                          &bpipe);
            printf("vkCreateGraphicsPipelines bloom-extract -> %d\n", r);
            if (r != 0) { printf("FAIL bloom pipeline\n"); return 1; }
            Handle cmd3 = new_cmd();
            vkCmdBeginRenderPass(cmd3, &rpbi2, 0);
            vkCmdBindPipeline(cmd3, 0, bpipe);
            vkCmdBindDescriptorSets(cmd3, 0, clayout, 0, 1,
                                    &csets[5], 0, NULL);
            vkCmdBindVertexBuffers(cmd3, 0, 1, &vbuf, &voff);
            vkCmdDraw(cmd3, 3, 1, 0, 0);
            vkCmdEndRenderPass(cmd3);
            vkCmdCopyImageToBuffer(cmd3, image, 6, rbuf, 1, &copy);
            r = vkEndCommandBuffer(cmd3);
            if (r != 0) { printf("FAIL bloom cmd end\n"); return 1; }
            submit_wait(cmd3);
            r = vkMapMemory(dev, rmem, 0, (uint64_t)W * H * 4, 0,
                            (void**)&px);
            if (r != 0) { printf("FAIL bloom map\n"); return 1; }
            double sum = 0; int hi = 0, dark = 0;
            for (uint32_t i = 0; i < W * H; i++) {
                unsigned char* p = px + (size_t)i * 4;
                int lum = (p[0] + p[1] + p[2]) / 3;
                sum += lum; if (lum > hi) hi = lum;
                if (lum < 5) dark++;
            }
            double bmean = sum / (W * H);
            printf("bloom-extract mean lum %.1f max %d dark %.1f%%\n",
                   bmean, hi, 100.0 * dark / (W * H));
            if (!(hi > 60 && bmean > 1.0 && bmean < 80.0
                  && dark > (int)(W * H / 4))) {
                printf("FAIL bloom extract shape\n"); return 1; }
            FILE* bout = fopen(argv[38], "wb");
            if (!bout) { printf("FAIL open %s\n", argv[38]); return 1; }
            fprintf(bout, "P6\n%u %u\n255\n", W, H);
            for (uint32_t i = 0; i < W * H; i++)
                fwrite(px + (size_t)i * 4, 1, 3, bout);
            fclose(bout);
            vkUnmapMemory(dev, rmem);
            printf("bloom ppm -> %s (build/ only)\n", argv[38]);
        }
    }

    vkDestroyRenderPass(dev, rp, NULL);
    vkDestroyPipelineLayout(dev, layout, NULL);
    vkDestroyDescriptorSetLayout(dev, dsl, NULL);
    for (int i = 0; i < 14; i++)
        vkDestroyShaderModule(dev, mods[i], NULL);
    vkDestroyDevice(dev, NULL);
    vkDestroyInstance(instance, NULL);
    printf("swiftshader module load + pipeline link ok (7 fragments) "
           "+ welcome frame 5 bands + channel frame 5 bands "
           "(env/planar/shadow sampled) + bloom-extract ok\n");
    return 0;
}
|}

let variants = [
  "eevee-shader-gpu-forward-mesh.vert.spv"; "eevee-shader-gpu-forward-mesh-base.frag.spv";
  "eevee-shader-gpu-forward-mesh-emission-transparent.frag.spv"; "eevee-shader-gpu-forward-world.frag.spv";
  "eevee-shader-gpu-welcome-unlit.frag.spv"; "eevee-shader-gpu-welcome-body-coat-vcolor.frag.spv";
  "eevee-shader-gpu-welcome-logo-emission.frag.spv"; "eevee-shader-gpu-welcome-world-background.frag.spv";
  (* Welcome frame segment: frame vertex + 5 variant
     fragments (representative rows), then their packed
     uniform payloads, then the frame PPM (build/ only). *)
  "eevee-shader-gpu-frame.vert.spv"; "eevee-shader-gpu-frame-lit.frag.spv";
  "eevee-shader-gpu-frame-unlit.frag.spv"; "eevee-shader-gpu-frame-body-coat-vcolor.frag.spv";
  "eevee-shader-gpu-frame-logo-emission.frag.spv"; "eevee-shader-gpu-frame-world-background.frag.spv";
  "eevee-shader-gpu-frame-lit.uniform.bin"; "eevee-shader-gpu-frame-unlit.uniform.bin";
  "eevee-shader-gpu-frame-body-coat-vcolor.uniform.bin"; "eevee-shader-gpu-frame-logo-emission.uniform.bin";
  "eevee-shader-gpu-frame-world-background.uniform.bin"; "eevee-shader-gpu-frame.ppm";
  (* Channel bands + baked/generated textures + bloom. *)
  "eevee-shader-gpu-channel-none.frag.spv"; "eevee-shader-gpu-channel-env.frag.spv";
  "eevee-shader-gpu-channel-planar.frag.spv"; "eevee-shader-gpu-channel-shadow.frag.spv";
  "eevee-shader-gpu-channel-all.frag.spv"; "eevee-shader-gpu-channel-none.uniform.bin";
  "eevee-shader-gpu-channel-env.uniform.bin"; "eevee-shader-gpu-channel-planar.uniform.bin";
  "eevee-shader-gpu-channel-shadow.uniform.bin"; "eevee-shader-gpu-channel-all.uniform.bin";
  "eevee-shader-gpu-env-atlas.rgba16f.bin"; "eevee-shader-gpu-planar.rgba16f.bin";
  "eevee-shader-gpu-shadow-depth.f32.bin"; "eevee-shader-gpu-brdf-lut.rgba16f.bin";
  "eevee-shader-gpu-channel.ppm"; "eevee-shader-gpu-bloom-extract.frag.spv";
  "eevee-shader-gpu-bloom-extract.uniform.bin"; "eevee-shader-gpu-bloom.ppm";
  "eevee-shader-gpu-lobe-lut.rgba16f.bin" ]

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
  (* cc scratch under build/, not /tmp. *)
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
    "probe ok: selftest + SwiftShader module/link 7/7 + \
     corrupted rejection + welcome frame 854x480 5 bands + \
     channel frame 5 bands (envAtlas/planar/shadow truly \
     sampled, build/eevee-shader-gpu/eevee-shader-gpu-\
     channel.ppm) + bloom-extract frame (build/ only)"
