// Volumetric fog raymarch, WGSL half of the registered
// dual-source pair (GLSL twin: volumetric_fog_march.frag.glsl).
// Formula-for-formula mirror of crates/hb_volumetric_fog
// src/raymarch.rt; shared constants are probe-checked for
// parity by ../probe.ml. Not compiled on this machine (no
// WGSL toolchain / GPU, docs/GPU_EVAL.md 1.2): compile
// verification waits for the GPU spike.
//
// Registered in crates/hb_gpu/src/fog_shaders.rt (entry,
// bindings, parity tokens validated there; uniform bytes
// packed by fog_pass.rt). v_uv origin is top-left
// (Vulkan/WebGPU texture convention, fullscreen vertex
// shader); ndc y is flipped back below. light_count.y is
// the jitter-enable flag (0 = segment-centre rule, the CPU
// reference's jitter01 = 0.5).
//
// Runs at fog-buffer resolution (params.scale, 0.5 = half).
// Output: vec4(premultiplied inscatter, transmittance).
// Depth texture convention: R32F linear forward distance
// (dot(surface - camera, forward)), not NDC depth.
// Per-light shadow atlas: exactly one comparison tap per
// light per step, offset on the radius-1-texel golden-angle
// spiral and clamped inside the light's atlas slot (the
// shadow_atlas contract; CPU reference shadows all kinds).
// Uniform is the 720B prefix plus the shadow appendix
// (atlas_params + shadow_lights). Default: every light
// scatters (bob alignment), per-light volumetric flag is
// the opt-out, misc.y/z/w shadow enable/intensity/slot allocation.

const MAX_LIGHTS: u32 = 8u;
const EARLY_EXIT_T: f32 = 0.01;
const INV_4PI: f32 = 0.07957747;
const GOLDEN_ANGLE: f32 = 2.39996;

struct FogLight {
    // xyz: position (point/spot) or dir_to_light
    // (directional); w: kind 0=dir 1=point 2=spot
    pos_kind: vec4<f32>,
    // xyz: direction spot shines; w: volumetric flag
    dir_volumetric: vec4<f32>,
    // rgb: colour * intensity; a: cos_outer (spot)
    color_cos_outer: vec4<f32>,
    // x: cos_inner (spot), y: shadow enable, z: intensity, w: slot allocation
    misc: vec4<f32>,
}

struct FogShadowLight {
    shadow_view_proj: mat4x4<f32>,
    // xy uv offset, zw uv scale
    atlas_slot: vec4<f32>,
}

struct FogParams {
    sigma_albedo_g_intensity: vec4<f32>,
    height: vec4<f32>,
    ambient: vec4<f32>,
    tint_frame: vec4<f32>,
    camera_pos: vec4<f32>,
    camera_right: vec4<f32>,
    camera_up: vec4<f32>,
    camera_forward: vec4<f32>,
    shadow_view_proj: mat4x4<f32>,
    light_count: vec4<f32>,
    lights: array<FogLight, 8>,
    // width, height, bias, 0
    atlas_params: vec4<f32>,
    shadow_lights: array<FogShadowLight, 8>,
}

@group(0) @binding(0) var<uniform> u: FogParams;
@group(0) @binding(1) var u_depth: texture_2d<f32>;
@group(0) @binding(2) var u_shadow: texture_depth_2d;
@group(0) @binding(3) var u_shadow_sampler: sampler_comparison;
@group(0) @binding(4) var u_linear_sampler: sampler;

fn hg_phase(cos_theta: f32, g: f32) -> f32 {
    let c = clamp(cos_theta, -1.0, 1.0);
    let denom = 1.0 + g * g - 2.0 * g * c;
    return INV_4PI * (1.0 - g * g) / (denom * sqrt(denom));
}

fn density_at(z: f32) -> f32 {
    let sigma = u.sigma_albedo_g_intensity.x;
    let base = u.height.x;
    let falloff = u.height.y;
    if (falloff == 0.0) {
        return sigma;
    }
    var above = z;
    if (base > 0.0) {
        above = max(z - base, 0.0);
    }
    return sigma * exp(-falloff * above);
}

// Interleaved gradient noise, identical to raymarch.rt.
fn ign_jitter(pixel: vec2<f32>, frame: f32) -> f32 {
    let n = 52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y);
    return fract(fract(n) + frame * 0.61803399);
}

fn spiral_offset(step: u32) -> vec2<f32> {
    let a = f32(step) * GOLDEN_ANGLE;
    return vec2<f32>(cos(a), sin(a));
}

// One shadow atlas tap for light li at this march step:
// slot transform, spiral offset in texels, clamped inside
// the slot inset half a texel, bias + intensity folding.
// Disabled light / outside frustum = exactly lit.
// misc.w encodes the appendix allocation: slot_base, plus
// 16 for a cube (omni) light owning six consecutive face
// slots (+X,-X,+Y,-Y,+Z,-Z march Z-up, major-axis select
// on point - light_pos, ties x then y then z; fog_pass
// cube_face is the CPU form of this selection).
fn shadow_atlas_tap(li: u32, point: vec3<f32>, step: u32) -> f32 {
    let light = u.lights[li];
    if (light.misc.y <= 0.5) {
        return 1.0;
    }
    let code = light.misc.w;
    let cube = code >= 16.0;
    var slot_index = u32(select(code, code - 16.0, cube));
    if (cube) {
        let dir = point - light.pos_kind.xyz;
        let adir = abs(dir);
        var face = 5u;
        if (adir.x >= adir.y && adir.x >= adir.z) {
            face = select(1u, 0u, dir.x >= 0.0);
        } else if (adir.y >= adir.z) {
            face = select(3u, 2u, dir.y >= 0.0);
        } else {
            face = select(5u, 4u, dir.z >= 0.0);
        }
        slot_index += face;
    }
    let sl = u.shadow_lights[slot_index];
    let clip = sl.shadow_view_proj * vec4<f32>(point, 1.0);
    if (clip.w <= 0.0) {
        return 1.0;
    }
    let proj = clip.xyz / clip.w;
    let uv = proj.xy * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0
        || proj.z < 0.0 || proj.z > 1.0) {
        return 1.0;
    }
    let half_texel = vec2<f32>(0.5) / u.atlas_params.xy;
    var tap = sl.atlas_slot.xy + uv * sl.atlas_slot.zw
        + spiral_offset(step) / u.atlas_params.xy;
    tap = clamp(tap, sl.atlas_slot.xy + half_texel,
                sl.atlas_slot.xy + sl.atlas_slot.zw - half_texel);
    let lit = textureSampleCompare(
        u_shadow, u_shadow_sampler, tap, proj.z - u.atlas_params.z);
    return 1.0 - light.misc.z + light.misc.z * lit;
}

fn light_source(li: u32, point: vec3<f32>, view_dir: vec3<f32>, step: u32) -> vec3<f32> {
    let light = u.lights[li];
    if (light.dir_volumetric.w == 0.0) {
        return vec3<f32>(0.0);
    }
    let g = u.sigma_albedo_g_intensity.z;
    let kind = u32(light.pos_kind.w);
    if (kind == 0u) {
        let l = normalize(light.pos_kind.xyz);
        let phase = hg_phase(dot(view_dir, l), g);
        return light.color_cos_outer.rgb * phase
            * shadow_atlas_tap(li, point, step);
    }
    let to_light = light.pos_kind.xyz - point;
    let d = length(to_light);
    if (d <= 0.0) {
        return vec3<f32>(0.0);
    }
    let l = to_light / d;
    var cone = 1.0;
    if (kind == 2u) {
        let cos_cone = dot(normalize(light.dir_volumetric.xyz), -l);
        if (cos_cone <= light.color_cos_outer.a) {
            return vec3<f32>(0.0);
        }
        cone = smoothstep(light.color_cos_outer.a, light.misc.x, cos_cone);
    }
    let phase = hg_phase(dot(view_dir, l), g);
    return light.color_cos_outer.rgb * phase * cone / (d * d)
        * shadow_atlas_tap(li, point, step);
}

@fragment
fn fs_main(@location(0) v_uv: vec2<f32>,
           @builtin(position) frag_coord: vec4<f32>) -> @location(0) vec4<f32> {
    let ndc = vec2<f32>(v_uv.x * 2.0 - 1.0, 1.0 - v_uv.y * 2.0);
    let dir = normalize(
        u.camera_forward.xyz
        + u.camera_right.xyz * ndc.x * u.camera_right.w * u.camera_pos.w
        + u.camera_up.xyz * ndc.y * u.camera_pos.w);
    let forward_depth = textureSample(u_depth, u_linear_sampler, v_uv).r;
    let scene_dist = forward_depth / max(dot(dir, u.camera_forward.xyz), 1e-4);
    let dist = min(scene_dist, u.height.z);
    let sigma = u.sigma_albedo_g_intensity.x;
    if (dist <= 0.0 || sigma == 0.0) {
        return vec4<f32>(0.0, 0.0, 0.0, 1.0);
    }
    let steps = u32(u.height.w);
    let ds = dist / f32(steps);
    var jitter = 0.5;
    if (u.light_count.y > 0.5) {
        jitter = ign_jitter(frag_coord.xy, u.tint_frame.a);
    }
    var inscatter = vec3<f32>(0.0);
    var t_acc = 1.0;
    let light_count = u32(u.light_count.x);
    for (var i = 0u; i < steps; i++) {
        let s = (f32(i) + jitter) * ds;
        let point = u.camera_pos.xyz + dir * s;
        let sigma_i = density_at(point.z);
        var source = u.ambient.rgb * u.ambient.a;
        for (var li = 0u; li < light_count; li++) {
            source += light_source(li, point, dir, i);
        }
        let d_t = exp(-sigma_i * ds);
        let k = t_acc * u.sigma_albedo_g_intensity.y
            * u.sigma_albedo_g_intensity.w * (1.0 - d_t);
        inscatter += k * u.tint_frame.rgb * source;
        t_acc *= d_t;
        if (t_acc < EARLY_EXIT_T) {
            break;
        }
    }
    return vec4<f32>(inscatter, t_acc);
}
