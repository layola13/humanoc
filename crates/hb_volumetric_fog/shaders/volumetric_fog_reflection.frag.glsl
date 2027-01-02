#version 450
// Reflection-segment volumetric fog march, GLSL half of
// the registered dual-source pair (WGSL twin:
// volumetric_fog_reflection.wgsl). Formula-for-formula
// mirror of crates/hb_volumetric_fog src/reflection.rt
// (docs/FOG_CHANNEL.md section 4): the reflected ray is
// marched with the same segment integrator as the primary
// ray, so fog shows in mirrors. GPU landing
// (docs/FOG_CHANNEL.md section 14): the hand SPIR-V
// equivalent (crates/hb_gpu/src/fog_reflection_spirv.rt,
// binding1 shadow unbound residual) is pipeline-consumed
// by hb_gpu_probe --fog-reflection and readback-verified
// on SwiftShader against analytic/CPU-mirror probes.
// This GLSL source itself is still not compiled (no
// glslangValidator). Deterministic stepping only, no real
// ray tracing (fast path: PlayCanvas-form quality without
// path tracing). GPU/CPU reference frames never enter preview/
// or the similarity ledger.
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
// Bindings: set 0 binding 0 = FogParams uniform, byte
// layout identical to volumetric_fog_march.frag.glsl
// (camera fields unused here); binding 1 = directional
// shadow map (same single-tap PCF form as the primary
// march; point/spot unshadowed, registered difference
// from the CPU analytic occluders); binding 2 =
// ReflectionSegment uniform below. light_count.y is the
// jitter-enable flag (0 = segment-centre rule).

layout(location = 0) out vec4 out_reflection;

const int MAX_LIGHTS = 8;
const float EARLY_EXIT_T = 0.01;
const float INV_4PI = 0.07957747;

struct FogLight {
    vec4 pos_kind;
    vec4 dir_volumetric;
    vec4 color_cos_outer;
    vec4 misc;
};

layout(set = 0, binding = 0) uniform FogParams {
    vec4 sigma_albedo_g_intensity;
    vec4 height;
    vec4 ambient;
    vec4 tint_frame;
    vec4 camera_pos;
    vec4 camera_right;
    vec4 camera_up;
    vec4 camera_forward;
    mat4 shadow_view_proj;
    vec4 light_count;
    FogLight lights[MAX_LIGHTS];
} u;

layout(set = 0, binding = 1) uniform sampler2DShadow u_shadow;

layout(set = 0, binding = 2) uniform ReflectionSegment {
    vec4 refl_origin;    // xyz origin, w unused
    vec4 refl_dir_length; // xyz unit refl_dir, w segment_length d2
    vec4 hit_radiance_kind; // rgb L_hit, w kind 0/1/2
} refl;

float hg_phase(float cos_theta, float g) {
    float c = clamp(cos_theta, -1.0, 1.0);
    float denom = 1.0 + g * g - 2.0 * g * c;
    return INV_4PI * (1.0 - g * g) / (denom * sqrt(denom));
}

float density_at(float z) {
    float sigma = u.sigma_albedo_g_intensity.x;
    float base = u.height.x;
    float falloff = u.height.y;
    if (falloff == 0.0) {
        return sigma;
    }
    float above = base > 0.0 ? max(z - base, 0.0) : z;
    return sigma * exp(-falloff * above);
}

// Interleaved gradient noise, identical to raymarch.rt.
float ign_jitter(vec2 pixel, float frame) {
    float n = 52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y);
    return fract(fract(n) + frame * 0.61803399);
}

float shadow_factor(vec3 point) {
    vec4 clip = u.shadow_view_proj * vec4(point, 1.0);
    vec3 proj = clip.xyz / clip.w;
    vec2 uv = proj.xy * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0
        || proj.z < 0.0 || proj.z > 1.0) {
        return 1.0;
    }
    return texture(u_shadow, vec3(uv, proj.z - 0.0005));
}

vec3 light_source(FogLight light, vec3 point, vec3 view_dir) {
    if (light.dir_volumetric.w == 0.0) {
        return vec3(0.0);
    }
    float g = u.sigma_albedo_g_intensity.z;
    int kind = int(light.pos_kind.w);
    if (kind == 0) {
        vec3 l = normalize(light.pos_kind.xyz);
        float phase = hg_phase(dot(view_dir, l), g);
        return light.color_cos_outer.rgb * phase * shadow_factor(point);
    }
    vec3 to_light = light.pos_kind.xyz - point;
    float d = length(to_light);
    if (d <= 0.0) {
        return vec3(0.0);
    }
    vec3 l = to_light / d;
    float cone = 1.0;
    if (kind == 2) {
        float cos_cone = dot(normalize(light.dir_volumetric.xyz), -l);
        if (cos_cone <= light.color_cos_outer.a) {
            return vec3(0.0);
        }
        cone = smoothstep(light.color_cos_outer.a, light.misc.x, cos_cone);
    }
    float phase = hg_phase(dot(view_dir, l), g);
    return light.color_cos_outer.rgb * phase * cone / (d * d);
}

void main() {
    vec3 refl_dir = refl.refl_dir_length.xyz;
    float segment_length = refl.refl_dir_length.w;
    int kind = int(refl.hit_radiance_kind.w);
    float max_distance = u.height.z;
    // Fail-close sentinel: glossy blocked (no bob path
    // length), contract violations never march silently.
    if (kind == 2 || segment_length < 0.0
        || abs(length(refl_dir) - 1.0) > 0.001
        || (kind == 1 && abs(segment_length - max_distance) > 0.001)
        || (kind != 0 && kind != 1)) {
        out_reflection = vec4(0.0, 0.0, 0.0, -1.0);
        return;
    }
    float effective_length = min(segment_length, max_distance);
    float sigma = u.sigma_albedo_g_intensity.x;
    vec3 hit_radiance = refl.hit_radiance_kind.rgb;
    if (effective_length <= 0.0 || sigma == 0.0) {
        out_reflection = vec4(hit_radiance, 1.0);
        return;
    }
    int steps = int(u.height.w);
    float ds = effective_length / float(steps);
    float jitter = u.light_count.y > 0.5
        ? ign_jitter(gl_FragCoord.xy, u.tint_frame.a)
        : 0.5;
    vec3 inscatter = vec3(0.0);
    float t_acc = 1.0;
    int light_count = int(u.light_count.x);
    for (int i = 0; i < steps; i++) {
        float s = (float(i) + jitter) * ds;
        vec3 point = refl.refl_origin.xyz + refl_dir * s;
        float sigma_i = density_at(point.z);
        vec3 source = u.ambient.rgb * u.ambient.a;
        for (int li = 0; li < light_count; li++) {
            source += light_source(u.lights[li], point, refl_dir);
        }
        float d_t = exp(-sigma_i * ds);
        float k = t_acc * u.sigma_albedo_g_intensity.y
            * u.sigma_albedo_g_intensity.w * (1.0 - d_t);
        inscatter += k * u.tint_frame.rgb * source;
        t_acc *= d_t;
        if (t_acc < EARLY_EXIT_T) {
            break;
        }
    }
    // L_refl_fogged = L_ins_refl(d2) + T(d2) * L_hit
    out_reflection = vec4(inscatter + t_acc * hit_radiance, t_acc);
}
