#version 450
// Volumetric fog composite, GLSL half of the registered
// dual-source pair (WGSL twin:
// volumetric_fog_composite.wgsl). Mirror of
// src/upsample.rt + raymarch.rt composite(): depth-aware
// bilateral upsample of the half-res fog buffer, temporal
// accumulation against last frame's full-res fog, then
// out = scene * T + inscatter. Second output is the fog
// history for next frame (MRT); alpha = 1 disables history
// exactly. Not compiled on this machine (see march shader).
// Registered in crates/hb_gpu/src/fog_shaders.rt; v_uv
// origin top-left, textures sampled with v_uv directly.
// Samplers must be linear + clamp-to-edge (contract).

layout(location = 0) in vec2 v_uv;
layout(location = 0) out vec4 out_color;
layout(location = 1) out vec4 out_fog_history;

layout(set = 0, binding = 0) uniform CompositeParams {
    // x: temporal alpha (current weight), y: depth sigma,
    // zw: fog buffer size in texels
    vec4 alpha_sigma_fogsize;
} u;

layout(set = 0, binding = 1) uniform sampler2D u_scene;
layout(set = 0, binding = 2) uniform sampler2D u_fog_half;
layout(set = 0, binding = 3) uniform sampler2D u_depth_full;
layout(set = 0, binding = 4) uniform sampler2D u_depth_half;
layout(set = 0, binding = 5) uniform sampler2D u_fog_history;

void main() {
    vec2 fog_size = u.alpha_sigma_fogsize.zw;
    float depth_full = texture(u_depth_full, v_uv).r;
    // Full pixel centre in fog-buffer texel space.
    vec2 h = v_uv * fog_size - 0.5;
    vec2 base = floor(h);
    vec2 frac_part = h - base;
    vec4 acc = vec4(0.0);
    float acc_w = 0.0;
    for (int dy = 0; dy < 2; dy++) {
        for (int dx = 0; dx < 2; dx++) {
            vec2 texel = clamp(base + vec2(float(dx), float(dy)),
                               vec2(0.0), fog_size - 1.0);
            vec2 tap_uv = (texel + 0.5) / fog_size;
            float wx = dx == 0 ? 1.0 - frac_part.x : frac_part.x;
            float wy = dy == 0 ? 1.0 - frac_part.y : frac_part.y;
            float w = wx * wy;
            float depth_tap = texture(u_depth_half, tap_uv).r;
            w *= exp(-abs(depth_tap - depth_full)
                     / u.alpha_sigma_fogsize.y);
            acc += w * texture(u_fog_half, tap_uv);
            acc_w += w;
        }
    }
    vec4 fog;
    if (acc_w <= 0.0) {
        // All taps depth-rejected: nearest texel, no hole.
        vec2 texel = clamp(round(h), vec2(0.0), fog_size - 1.0);
        fog = texture(u_fog_half, (texel + 0.5) / fog_size);
    } else {
        fog = acc / acc_w;
    }
    float alpha = u.alpha_sigma_fogsize.x;
    vec4 history = texture(u_fog_history, v_uv);
    fog = history * (1.0 - alpha) + fog * alpha;
    out_fog_history = fog;
    vec3 scene = texture(u_scene, v_uv).rgb;
    out_color = vec4(scene * fog.a + fog.rgb, 1.0);
}
