#version 450
// Volumetric fog fullscreen triangle, GLSL half of the
// registered pair (WGSL twin: volumetric_fog_fullscreen.wgsl).
// One oversized triangle, no vertex buffer (gl_VertexIndex
// 0,1,2). v_uv origin is top-left, matching Vulkan/WebGPU
// texture sampling: composite samples scene/depth/history
// with v_uv directly, march flips y when rebuilding ndc.
// Registered in crates/hb_gpu/src/fog_shaders.rt. Not
// compiled on this machine (no glslangValidator, see
// docs/GPU_SPIKE.md section d); compile waits for the
// SPIR-V chain, not claimed here.

layout(location = 0) out vec2 v_uv;

void main() {
    vec2 pos = vec2(
        float((gl_VertexIndex << 1) & 2),
        float(gl_VertexIndex & 2));
    v_uv = pos;
    gl_Position = vec4(pos * 2.0 - 1.0, 0.0, 1.0);
}
