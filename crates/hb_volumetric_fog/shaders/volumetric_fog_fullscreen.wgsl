// Volumetric fog fullscreen triangle, WGSL half of the
// registered pair (GLSL twin:
// volumetric_fog_fullscreen.vert.glsl). One oversized
// triangle, no vertex buffer (vertex_index 0,1,2). v_uv
// origin is top-left, matching Vulkan/WebGPU texture
// sampling: composite samples scene/depth/history with
// v_uv directly, march flips y when rebuilding ndc.
// Registered in crates/hb_gpu/src/fog_shaders.rt. Not
// compiled on this machine (no WGSL toolchain); compile
// waits for the shader chain, not claimed here.

struct FullscreenOut {
    @builtin(position) position: vec4<f32>,
    @location(0) v_uv: vec2<f32>,
}

@vertex
fn vs_main(@builtin(vertex_index) index: u32) -> FullscreenOut {
    let pos = vec2<f32>(
        f32((index << 1u) & 2u),
        f32(index & 2u));
    var out: FullscreenOut;
    out.v_uv = pos;
    out.position = vec4<f32>(pos * 2.0 - 1.0, 0.0, 1.0);
    return out;
}
