// Volumetric fog composite, WGSL half of the registered
// dual-source pair (GLSL twin:
// volumetric_fog_composite.frag.glsl). Mirror of
// src/upsample.rt + raymarch.rt composite(): depth-aware
// bilateral upsample of the half-res fog buffer, temporal
// accumulation against last frame's full-res fog, then
// out = scene * T + inscatter. Second output is the fog
// history for next frame; alpha = 1 disables history
// exactly. Not compiled on this machine (see march shader).
// Registered in crates/hb_gpu/src/fog_shaders.rt; v_uv
// origin top-left, textures sampled with v_uv directly.
// Samplers must be linear + clamp-to-edge (contract).

struct CompositeParams {
    // x: temporal alpha (current weight), y: depth sigma,
    // zw: fog buffer size in texels
    alpha_sigma_fogsize: vec4<f32>,
}

struct CompositeOut {
    @location(0) color: vec4<f32>,
    @location(1) fog_history: vec4<f32>,
}

@group(0) @binding(0) var<uniform> u: CompositeParams;
@group(0) @binding(1) var u_scene: texture_2d<f32>;
@group(0) @binding(2) var u_fog_half: texture_2d<f32>;
@group(0) @binding(3) var u_depth_full: texture_2d<f32>;
@group(0) @binding(4) var u_depth_half: texture_2d<f32>;
@group(0) @binding(5) var u_fog_history: texture_2d<f32>;
@group(0) @binding(6) var u_linear_sampler: sampler;

@fragment
fn fs_main(@location(0) v_uv: vec2<f32>) -> CompositeOut {
    let fog_size = u.alpha_sigma_fogsize.zw;
    let depth_full = textureSample(u_depth_full, u_linear_sampler, v_uv).r;
    let h = v_uv * fog_size - 0.5;
    let base = floor(h);
    let frac_part = h - base;
    var acc = vec4<f32>(0.0);
    var acc_w = 0.0;
    for (var dy = 0; dy < 2; dy++) {
        for (var dx = 0; dx < 2; dx++) {
            let texel = clamp(base + vec2<f32>(f32(dx), f32(dy)),
                              vec2<f32>(0.0), fog_size - 1.0);
            let tap_uv = (texel + 0.5) / fog_size;
            var wx = frac_part.x;
            if (dx == 0) { wx = 1.0 - frac_part.x; }
            var wy = frac_part.y;
            if (dy == 0) { wy = 1.0 - frac_part.y; }
            var w = wx * wy;
            let depth_tap = textureSample(u_depth_half, u_linear_sampler, tap_uv).r;
            w *= exp(-abs(depth_tap - depth_full) / u.alpha_sigma_fogsize.y);
            acc += w * textureSample(u_fog_half, u_linear_sampler, tap_uv);
            acc_w += w;
        }
    }
    var fog: vec4<f32>;
    if (acc_w <= 0.0) {
        let texel = clamp(round(h), vec2<f32>(0.0), fog_size - 1.0);
        fog = textureSample(u_fog_half, u_linear_sampler,
                            (texel + 0.5) / fog_size);
    } else {
        fog = acc / acc_w;
    }
    let alpha = u.alpha_sigma_fogsize.x;
    let history = textureSample(u_fog_history, u_linear_sampler, v_uv);
    fog = history * (1.0 - alpha) + fog * alpha;
    let scene = textureSample(u_scene, u_linear_sampler, v_uv).rgb;
    var out: CompositeOut;
    out.color = vec4<f32>(scene * fog.a + fog.rgb, 1.0);
    out.fog_history = fog;
    return out;
}
