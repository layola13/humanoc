#version 450
// Volumetric fog shadow atlas producer, GLSL half of the
// registered pair (WGSL twin:
// volumetric_fog_shadow_depth.wgsl). Depth-only pass:
// scene casters drawn from the light view-proj into the
// light's atlas slot viewport (viewport/scissor set by
// the host, fog_shadow_producer.rt), D32 LESS test+write,
// clear 1.0. The march then taps the atlas once per
// light per step (volumetric_fog_march.frag.glsl).
// Registered in crates/hb_gpu/src/fog_shaders.rt. Not
// compiled on this machine (no glslangValidator, see
// docs/GPU_SPIKE.md section d); the running form is the
// hand SPIR-V depth vertex + empty fragment in
// fog_spirv.rt / fog_shadow_producer.rt.

layout(set = 0, binding = 0) uniform ShadowProducerParams {
    mat4 light_view_proj;
    vec4 cam_pos;
    vec4 cam_forward;
} u;

layout(location = 0) in vec3 in_pos;
layout(location = 1) in vec3 in_colour;

void main() {
    gl_Position = u.light_view_proj * vec4(in_pos, 1.0);
}
