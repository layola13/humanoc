#version 450
// Volumetric fog raymarch, GLSL half of the registered
// dual-source pair (WGSL twin: volumetric_fog_march.wgsl).
// Formula-for-formula mirror of crates/hb_volumetric_fog
// src/raymarch.rt; shared constants are probe-checked for
// parity by ../probe.ml. Not compiled on this machine (no
// glslangValidator / Vulkan ICD, docs/GPU_EVAL.md 1.2):
// compile verification waits for the GPU spike.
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
// the opt-out switch, misc.y/z/w shadow enable/intensity/slot allocation.

layout(location = 0) in vec2 v_uv;
layout(location = 0) out vec4 out_fog;

const int MAX_LIGHTS = 8;
const float EARLY_EXIT_T = 0.01;
const float INV_4PI = 0.07957747;
const float GOLDEN_ANGLE = 2.39996;

struct FogLight {
    // xyz: position (point/spot) or dir_to_light
    // (directional); w: kind 0=dir 1=point 2=spot
    vec4 pos_kind;
    // xyz: direction spot shines; w: volumetric flag
    vec4 dir_volumetric;
    // rgb: colour * intensity; a: cos_outer (spot)
    vec4 color_cos_outer;
    // x: cos_inner (spot), y: shadow enable, z: intensity, w: slot allocation
    vec4 misc;
};

struct FogShadowLight {
    mat4 shadow_view_proj;
    vec4 atlas_slot;   // xy uv offset, zw uv scale
};

layout(set = 0, binding = 0) uniform FogParams {
    vec4 sigma_albedo_g_intensity;   // sigma, albedo, g, intensity
    vec4 height;                     // base, falloff, max_distance, steps
    vec4 ambient;                    // rgb ambient colour, a intensity
    vec4 tint_frame;                 // rgb tint, a frame index
    vec4 camera_pos;                 // xyz, w tan(half fov)
    vec4 camera_right;               // xyz, w aspect
    vec4 camera_up;
    vec4 camera_forward;
    mat4 shadow_view_proj;
    vec4 light_count;                // x count, y jitter enable
    FogLight lights[MAX_LIGHTS];
    vec4 atlas_params;               // width, height, bias, 0
    FogShadowLight shadow_lights[MAX_LIGHTS];
} u;

layout(set = 0, binding = 1) uniform sampler2D u_depth;
layout(set = 0, binding = 2) uniform sampler2DShadow u_shadow;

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

vec2 spiral_offset(int step) {
    float a = float(step) * GOLDEN_ANGLE;
    return vec2(cos(a), sin(a));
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
float shadow_atlas_tap(int li, vec3 point, int step) {
    FogLight light = u.lights[li];
    if (light.misc.y <= 0.5) {
        return 1.0;
    }
    float code = light.misc.w;
    bool cube = code >= 16.0;
    int slot_index = int(cube ? code - 16.0 : code);
    if (cube) {
        vec3 dir = point - light.pos_kind.xyz;
        vec3 adir = abs(dir);
        int face;
        if (adir.x >= adir.y && adir.x >= adir.z) {
            face = dir.x >= 0.0 ? 0 : 1;
        } else if (adir.y >= adir.z) {
            face = dir.y >= 0.0 ? 2 : 3;
        } else {
            face = dir.z >= 0.0 ? 4 : 5;
        }
        slot_index += face;
    }
    FogShadowLight sl = u.shadow_lights[slot_index];
    vec4 clip = sl.shadow_view_proj * vec4(point, 1.0);
    if (clip.w <= 0.0) {
        return 1.0;
    }
    vec3 proj = clip.xyz / clip.w;
    vec2 uv = proj.xy * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0
        || proj.z < 0.0 || proj.z > 1.0) {
        return 1.0;
    }
    vec2 half_texel = 0.5 / u.atlas_params.xy;
    vec2 tap = sl.atlas_slot.xy + uv * sl.atlas_slot.zw
        + spiral_offset(step) / u.atlas_params.xy;
    tap = clamp(tap, sl.atlas_slot.xy + half_texel,
                sl.atlas_slot.xy + sl.atlas_slot.zw - half_texel);
    float lit = texture(u_shadow,
                        vec3(tap, proj.z - u.atlas_params.z));
    return 1.0 - light.misc.z + light.misc.z * lit;
}

vec3 light_source(int li, vec3 point, vec3 view_dir, int step) {
    FogLight light = u.lights[li];
    if (light.dir_volumetric.w == 0.0) {
        return vec3(0.0);
    }
    float g = u.sigma_albedo_g_intensity.z;
    int kind = int(light.pos_kind.w);
    if (kind == 0) {
        vec3 l = normalize(light.pos_kind.xyz);
        float phase = hg_phase(dot(view_dir, l), g);
        return light.color_cos_outer.rgb * phase
            * shadow_atlas_tap(li, point, step);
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
    return light.color_cos_outer.rgb * phase * cone / (d * d)
        * shadow_atlas_tap(li, point, step);
}

void main() {
    vec2 ndc = vec2(v_uv.x * 2.0 - 1.0, 1.0 - v_uv.y * 2.0);
    vec3 dir = normalize(
        u.camera_forward.xyz
        + u.camera_right.xyz * ndc.x * u.camera_right.w * u.camera_pos.w
        + u.camera_up.xyz * ndc.y * u.camera_pos.w);
    float forward_depth = texture(u_depth, v_uv).r;
    float scene_dist = forward_depth / max(dot(dir, u.camera_forward.xyz), 1e-4);
    float dist = min(scene_dist, u.height.z);
    float sigma = u.sigma_albedo_g_intensity.x;
    if (dist <= 0.0 || sigma == 0.0) {
        out_fog = vec4(0.0, 0.0, 0.0, 1.0);
        return;
    }
    int steps = int(u.height.w);
    float ds = dist / float(steps);
    float jitter = u.light_count.y > 0.5
        ? ign_jitter(gl_FragCoord.xy, u.tint_frame.a)
        : 0.5;
    vec3 inscatter = vec3(0.0);
    float t_acc = 1.0;
    int light_count = int(u.light_count.x);
    for (int i = 0; i < steps; i++) {
        float s = (float(i) + jitter) * ds;
        vec3 point = u.camera_pos.xyz + dir * s;
        float sigma_i = density_at(point.z);
        vec3 source = u.ambient.rgb * u.ambient.a;
        for (int li = 0; li < light_count; li++) {
            source += light_source(li, point, dir, i);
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
    out_fog = vec4(inscatter, t_acc);
}
