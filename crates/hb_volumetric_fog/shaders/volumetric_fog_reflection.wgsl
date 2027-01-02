// Reflection-segment volumetric fog march, WGSL half of
// the registered dual-source pair (GLSL twin:
// volumetric_fog_reflection.frag.glsl). Formula-for-formula
// mirror of crates/hb_volumetric_fog src/reflection.rt
// (docs/FOG_CHANNEL.md section 4): the reflected ray is
// marched with the same segment integrator as the primary
// ray, so fog shows in mirrors. GPU landing
// (docs/FOG_CHANNEL.md section 14): the hand SPIR-V
// equivalent (crates/hb_gpu/src/fog_reflection_spirv.rt,
// shadow unbound residual) is pipeline-consumed by
// hb_gpu_probe --fog-reflection and readback-verified on
// SwiftShader against analytic/CPU-mirror probes. This
// WGSL source itself is still not compiled (no WGSL
// toolchain). Deterministic stepping only, no real ray
// tracing (fast path: PlayCanvas-form quality without
// path tracing). GPU/CPU reference frames never enter
// preview/ or the similarity
// ledger.
//
// Contract (identical to reflection.rt): refl_origin is
// the reflection point already offset off the reflector
// (hit + normal * 0.001, caller side); refl_dir is the
// unit reflected direction and is the HG view direction;
// segment_length is d2 in metres from refl_origin to the
// reflected hit surface, truncated to max_distance;
// hit_radiance is the fog-off reflected hit radiance.
//   L_refl_fogged = L_ins_refl(d2) + T(d2) * L_hit
// Output: vec4(L_refl_fogged, T(d2)); the caller composites
// L_pixel = L_ins(d1) + T(d1) * (surface + weight *
// L_refl_fogged) with weight in [0, 1] on its side.
//
// kind: 0 = planar, 1 = environment (segment_length must
// equal max_distance), 2 = glossy. Glossy is BLOCKED:
// bob exposes no per-bounce path length, so there is no
// true segment to march. A shader cannot fail loud, so
// glossy (and any contract violation: non-unit refl_dir,
// negative segment_length, environment d2 mismatch)
// returns the fail-close sentinel vec4(0, 0, 0, -1);
// negative transmittance is impossible from a real march
// and the caller must check for it and refuse the frame
// rather than composite a silently fogless reflection.
// The CPU contract rejects glossy with an error before
// dispatch; this sentinel is defence in depth, not the
// primary gate.
//
// Bindings: group 0 binding 0 = FogParams uniform, layout
// identical to volumetric_fog_march.wgsl (camera fields
// unused here); binding 1 = directional shadow texture,
// binding 2 = comparison sampler (WGSL splits texture and
// sampler, hence one more binding than the GLSL twin);
// binding 3 = ReflectionSegment uniform below.
// light_count.y is the jitter-enable flag (0 =
// segment-centre rule).

const MAX_LIGHTS: u32 = 8u;
const EARLY_EXIT_T: f32 = 0.01;
const INV_4PI: f32 = 0.07957747;

struct FogLight {
    pos_kind: vec4<f32>,
    dir_volumetric: vec4<f32>,
    color_cos_outer: vec4<f32>,
    misc: vec4<f32>,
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
}

struct ReflectionSegment {
    // xyz refl_origin, w unused
    refl_origin: vec4<f32>,
    // xyz unit refl_dir, w segment_length d2
    refl_dir_length: vec4<f32>,
    // rgb hit_radiance, w kind 0/1/2
    hit_radiance_kind: vec4<f32>,
}

@group(0) @binding(0) var<uniform> u: FogParams;
@group(0) @binding(1) var u_shadow: texture_depth_2d;
@group(0) @binding(2) var u_shadow_sampler: sampler_comparison;
@group(0) @binding(3) var<uniform> refl: ReflectionSegment;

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

fn shadow_factor(point: vec3<f32>) -> f32 {
    let clip = u.shadow_view_proj * vec4<f32>(point, 1.0);
    let proj = clip.xyz / clip.w;
    let uv = proj.xy * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0
        || proj.z < 0.0 || proj.z > 1.0) {
        return 1.0;
    }
    return textureSampleCompare(u_shadow, u_shadow_sampler, uv, proj.z - 0.0005);
}

fn light_source(light: FogLight, point: vec3<f32>, view_dir: vec3<f32>) -> vec3<f32> {
    if (light.dir_volumetric.w == 0.0) {
        return vec3<f32>(0.0);
    }
    let g = u.sigma_albedo_g_intensity.z;
    let kind = u32(light.pos_kind.w);
    if (kind == 0u) {
        let l = normalize(light.pos_kind.xyz);
        let phase = hg_phase(dot(view_dir, l), g);
        return light.color_cos_outer.rgb * phase * shadow_factor(point);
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
    return light.color_cos_outer.rgb * phase * cone / (d * d);
}

@fragment
fn fs_main(@builtin(position) frag_coord: vec4<f32>) -> @location(0) vec4<f32> {
    let refl_dir = refl.refl_dir_length.xyz;
    let segment_length = refl.refl_dir_length.w;
    let kind = i32(refl.hit_radiance_kind.w);
    let max_distance = u.height.z;
    // Fail-close sentinel: glossy blocked (no bob path
    // length), contract violations never march silently.
    if (kind == 2 || segment_length < 0.0
        || abs(length(refl_dir) - 1.0) > 0.001
        || (kind == 1 && abs(segment_length - max_distance) > 0.001)
        || (kind != 0 && kind != 1)) {
        return vec4<f32>(0.0, 0.0, 0.0, -1.0);
    }
    let effective_length = min(segment_length, max_distance);
    let sigma = u.sigma_albedo_g_intensity.x;
    let hit_radiance = refl.hit_radiance_kind.rgb;
    if (effective_length <= 0.0 || sigma == 0.0) {
        return vec4<f32>(hit_radiance, 1.0);
    }
    let steps = u32(u.height.w);
    let ds = effective_length / f32(steps);
    var jitter = 0.5;
    if (u.light_count.y > 0.5) {
        jitter = ign_jitter(frag_coord.xy, u.tint_frame.a);
    }
    var inscatter = vec3<f32>(0.0);
    var t_acc = 1.0;
    let light_count = u32(u.light_count.x);
    for (var i = 0u; i < steps; i++) {
        let s = (f32(i) + jitter) * ds;
        let point = refl.refl_origin.xyz + refl_dir * s;
        let sigma_i = density_at(point.z);
        var source = u.ambient.rgb * u.ambient.a;
        for (var li = 0u; li < light_count; li++) {
            source += light_source(u.lights[li], point, refl_dir);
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
    // L_refl_fogged = L_ins_refl(d2) + T(d2) * L_hit
    return vec4<f32>(inscatter + t_acc * hit_radiance, t_acc);
}
