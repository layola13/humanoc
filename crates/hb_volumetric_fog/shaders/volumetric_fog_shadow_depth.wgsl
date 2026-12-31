// Volumetric fog shadow atlas producer, WGSL half of the
// registered pair (GLSL twin:
// volumetric_fog_shadow_depth.vert.glsl). Depth-only
// pass: scene casters drawn from the light view-proj
// into the light's atlas slot viewport (viewport/scissor
// set by the host, fog_shadow_producer.rt), depth LESS
// test+write, clear 1.0. The march then taps the atlas
// once per light per step (volumetric_fog_march.wgsl).
// Registered in crates/hb_gpu/src/fog_shaders.rt. Not
// compiled on this machine (no WGSL toolchain); the
// running form is the hand SPIR-V depth vertex + empty
// fragment in fog_spirv.rt / fog_shadow_producer.rt.

struct ShadowProducerParams {
    light_view_proj: mat4x4<f32>,
    cam_pos: vec4<f32>,
    cam_forward: vec4<f32>,
}

@group(0) @binding(0) var<uniform> u: ShadowProducerParams;

@vertex
fn vs_main(@location(0) in_pos: vec3<f32>,
           @location(1) in_colour: vec3<f32>)
    -> @builtin(position) vec4<f32> {
    return u.light_view_proj * vec4<f32>(in_pos, 1.0);
}

@fragment
fn fs_main() {
}
