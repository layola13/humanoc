#version 450
// Per-light bounding-quad volumetric fog, GLSL half of
// the registered dual-source pair (WGSL twin:
// volumetric_fog_local.wgsl). Formula-for-formula mirror
// of crates/hb_volumetric_fog src/local_light.rt +
// shadow_atlas.rt; shared constants are registry-checked
// (crates/hb_gpu/src/fog_shaders.rt). Method after
// PlayCanvas volumetric fog (docs/PLAYCANVAS_FOG_ANALYSIS
// sections 3.4/3.5), no upstream code copied. Design:
// docs/FOG_CHANNEL.md section 5.
//
// Draw contract: one bounding quad per omni/spot light
// (screen rect from local_light::bounding_quad), NOT a
// fullscreen pass; v_uv is still screen uv with top-left
// origin, ndc y flipped below as in the march shader.
// Blend contract: additive ONE, ONE into the fog buffer;
// this shader writes alpha 0 so transmittance (owned by
// the main march) is untouched. Runs at fog-buffer
// resolution (half res default).
//
// Shadow: exactly one atlas tap per step, offset on the
// radius-1-texel golden-angle spiral (2.39996 rad/step),
// clamped inside the light's atlas slot, no normal offset
// (fog samples have no normal). Spot/cascade projection
// form here; omni cube-face slots are CPU-contract only
// until the atlas producer lands (registered residual).
// Depth texture: R32F linear forward distance, as march.

layout(location = 0) in vec2 v_uv;
layout(location = 0) out vec4 out_fog;

const float INV_4PI = 0.07957747;
const float GOLDEN_ANGLE = 2.39996;

layout(set = 0, binding = 0) uniform LocalFogParams {
    vec4 sigma_albedo_g_local_intensity;
    vec4 height;              // base, falloff, max_distance, local_steps
    vec4 tint_frame;          // rgb tint, a frame index
    vec4 camera_pos;          // xyz, w tan(half fov)
    vec4 camera_right;        // xyz, w aspect
    vec4 camera_up;           // xyz, w jitter enable
    vec4 camera_forward;
    vec4 light_pos_range;     // xyz position, w range
    vec4 light_dir_cos_outer; // xyz spot direction, w cos_outer
    vec4 light_color_scattering; // rgb colour*intensity, a volumetric_scattering
    vec4 light_misc;          // cos_inner, kind, falloff, volumetric
    mat4 shadow_view_proj;
    vec4 atlas_slot;          // xy uv offset, zw uv scale
    vec4 atlas_params;        // width, height, bias, shadow_intensity
} u;

layout(set = 0, binding = 1) uniform sampler2D u_depth;
layout(set = 0, binding = 2) uniform sampler2DShadow u_shadow_atlas;

float hg_phase(float cos_theta, float g) {
    float c = clamp(cos_theta, -1.0, 1.0);
    float denom = 1.0 + g * g - 2.0 * g * c;
    return INV_4PI * (1.0 - g * g) / (denom * sqrt(denom));
}

float density_at(float z) {
    float sigma = u.sigma_albedo_g_local_intensity.x;
    float base = u.height.x;
    float falloff = u.height.y;
    if (falloff == 0.0) {
        return sigma;
    }
    float above = base > 0.0 ? max(z - base, 0.0) : z;
    return sigma * exp(-falloff * above);
}

float ign_jitter(vec2 pixel, float frame) {
    float n = 52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y);
    return fract(fract(n) + frame * 0.61803399);
}

// Radius-1-texel spiral tap offset, golden angle per step.
vec2 spiral_offset(int step) {
    float a = float(step) * GOLDEN_ANGLE;
    return vec2(cos(a), sin(a));
}

// Closed-form optical depth integral of density_at along
// the ray (local_light::analytic_optical_depth): local
// samples are discontinuous, so camera attenuation is
// analytic, never recursive.
float tau_above(float z0, float dz, float dist, float base) {
    float sigma = u.sigma_albedo_g_local_intensity.x;
    float falloff = u.height.y;
    float head = sigma * exp(-falloff * (z0 - base));
    float x = falloff * dz * dist;
    if (abs(x) < 0.0001) {
        return head * dist * (1.0 - x * 0.5 + x * x / 6.0);
    }
    return head * (1.0 - exp(-x)) / (falloff * dz);
}

float analytic_optical_depth(vec3 origin, vec3 dir, float dist) {
    float sigma = u.sigma_albedo_g_local_intensity.x;
    float base = u.height.x;
    float falloff = u.height.y;
    if (dist <= 0.0 || sigma == 0.0) {
        return 0.0;
    }
    if (falloff == 0.0) {
        return sigma * dist;
    }
    if (base <= 0.0) {
        return tau_above(origin.z, dir.z, dist, 0.0);
    }
    float z0 = origin.z;
    float dz = dir.z;
    if (dz == 0.0) {
        return z0 <= base ? sigma * dist
                          : tau_above(z0, 0.0, dist, base);
    }
    float s_cross = (base - z0) / dz;
    if (s_cross <= 0.0 || s_cross >= dist) {
        bool below = z0 <= base && z0 + dz * dist <= base;
        return below ? sigma * dist
                     : tau_above(z0, dz, dist, base);
    }
    float z_cross = z0 + dz * s_cross;
    if (dz > 0.0) {
        return sigma * s_cross
            + tau_above(z_cross, dz, dist - s_cross, base);
    }
    return tau_above(z0, dz, s_cross, base)
        + sigma * (dist - s_cross);
}

float analytic_transmittance(vec3 origin, vec3 dir, float dist) {
    return exp(-analytic_optical_depth(origin, dir, dist));
}

// Ray interval inside the light volume: bounding sphere,
// then spot axial slab + cone quadratic. hi <= lo = miss.
vec2 ray_light_interval(vec3 origin, vec3 dir, float far_dist) {
    vec3 oc = origin - u.light_pos_range.xyz;
    float range = u.light_pos_range.w;
    float b = dot(oc, dir);
    float c = dot(oc, oc) - range * range;
    float disc = b * b - c;
    if (disc < 0.0 || far_dist <= 0.0) {
        return vec2(0.0, 0.0);
    }
    float root = sqrt(disc);
    float lo = max(-b - root, 0.0);
    float hi = min(-b + root, far_dist);
    if (hi <= lo) {
        return vec2(0.0, 0.0);
    }
    if (int(u.light_misc.y) == 2) {
        vec3 axis = normalize(u.light_dir_cos_outer.xyz);
        float w_axis = dot(oc, axis);
        float d_axis = dot(dir, axis);
        // Axial slab 0 <= w_axis + s d_axis <= range.
        if (d_axis == 0.0) {
            if (w_axis < 0.0 || w_axis > range) {
                return vec2(0.0, 0.0);
            }
        } else {
            float s0 = (0.0 - w_axis) / d_axis;
            float s1 = (range - w_axis) / d_axis;
            lo = max(lo, min(s0, s1));
            hi = min(hi, max(s0, s1));
            if (hi <= lo) {
                return vec2(0.0, 0.0);
            }
        }
        // Cone quadratic f(s) >= 0 (opposite nappe removed
        // by the axial slab; per-sample cone factor keeps
        // any hull over-inclusion dark).
        float cos_outer = u.light_dir_cos_outer.w;
        float cos2 = cos_outer * cos_outer;
        float qa = d_axis * d_axis - cos2;
        float qb = 2.0 * (w_axis * d_axis - cos2 * b);
        float qc = w_axis * w_axis - cos2 * dot(oc, oc);
        if (abs(qa) < 1e-12) {
            if (abs(qb) < 1e-12) {
                if (qc < 0.0) {
                    return vec2(0.0, 0.0);
                }
            } else {
                float s = -qc / qb;
                if (qb > 0.0) {
                    lo = max(lo, s);
                } else {
                    hi = min(hi, s);
                }
            }
        } else {
            float qdisc = qb * qb - 4.0 * qa * qc;
            if (qdisc < 0.0) {
                if (qa < 0.0) {
                    return vec2(0.0, 0.0);
                }
            } else {
                float qroot = sqrt(qdisc);
                float r0 = (-qb - qroot) / (2.0 * qa);
                float r1 = (-qb + qroot) / (2.0 * qa);
                float r_lo = min(r0, r1);
                float r_hi = max(r0, r1);
                if (qa < 0.0) {
                    lo = max(lo, r_lo);
                    hi = min(hi, r_hi);
                } else if (hi <= r_lo || lo >= r_hi) {
                    // Whole interval in one outside piece.
                } else if (lo < r_lo && hi > r_hi) {
                    // Hull of both pieces (see CPU note).
                } else if (lo < r_lo) {
                    hi = min(hi, r_lo);
                } else {
                    lo = max(lo, r_hi);
                }
            }
        }
    }
    return vec2(lo, hi);
}

// One shadow atlas tap: slot transform, spiral offset in
// texels, clamped inside the slot rect, bias + intensity.
float shadow_atlas_tap(vec3 point, int step) {
    vec4 clip = u.shadow_view_proj * vec4(point, 1.0);
    if (clip.w <= 0.0) {
        return 1.0;
    }
    vec3 proj = clip.xyz / clip.w;
    vec2 uv = proj.xy * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0
        || proj.z < 0.0 || proj.z > 1.0) {
        return 1.0;
    }
    vec2 atlas_uv = u.atlas_slot.xy + uv * u.atlas_slot.zw;
    atlas_uv += spiral_offset(step) / u.atlas_params.xy;
    vec2 slot_min = u.atlas_slot.xy;
    vec2 slot_max = u.atlas_slot.xy + u.atlas_slot.zw;
    atlas_uv = clamp(atlas_uv, slot_min, slot_max);
    float lit = texture(u_shadow_atlas,
                        vec3(atlas_uv, proj.z - u.atlas_params.z));
    return 1.0 - u.atlas_params.w + u.atlas_params.w * lit;
}

void main() {
    if (u.light_misc.w == 0.0) {
        out_fog = vec4(0.0);
        return;
    }
    vec2 ndc = vec2(v_uv.x * 2.0 - 1.0, 1.0 - v_uv.y * 2.0);
    vec3 dir = normalize(
        u.camera_forward.xyz
        + u.camera_right.xyz * ndc.x * u.camera_right.w * u.camera_pos.w
        + u.camera_up.xyz * ndc.y * u.camera_pos.w);
    float forward_depth = texture(u_depth, v_uv).r;
    float scene_dist = forward_depth / max(dot(dir, u.camera_forward.xyz), 1e-4);
    float far_dist = min(scene_dist, u.height.z);
    vec2 interval = ray_light_interval(u.camera_pos.xyz, dir, far_dist);
    float sigma = u.sigma_albedo_g_local_intensity.x;
    if (interval.y <= interval.x || sigma == 0.0) {
        out_fog = vec4(0.0);
        return;
    }
    int steps = int(u.height.w);
    float ds = (interval.y - interval.x) / float(steps);
    float jitter = u.camera_up.w > 0.5
        ? ign_jitter(gl_FragCoord.xy, u.tint_frame.a)
        : 0.5;
    float g = u.sigma_albedo_g_local_intensity.z;
    vec3 inscatter = vec3(0.0);
    for (int i = 0; i < steps; i++) {
        float s_start = interval.x + float(i) * ds;
        float s = s_start + jitter * ds;
        vec3 point = u.camera_pos.xyz + dir * s;
        vec3 to_light = u.light_pos_range.xyz - point;
        float d = length(to_light);
        if (d <= 0.0 || d > u.light_pos_range.w) {
            continue;
        }
        vec3 l = to_light / d;
        float cone = 1.0;
        if (int(u.light_misc.y) == 2) {
            float cos_cone = dot(normalize(u.light_dir_cos_outer.xyz), -l);
            if (cos_cone <= u.light_dir_cos_outer.w) {
                continue;
            }
            cone = smoothstep(u.light_dir_cos_outer.w,
                              u.light_misc.x, cos_cone);
        }
        float atten = int(u.light_misc.z) == 1
            ? 1.0 - d / u.light_pos_range.w
            : 1.0 / (d * d);
        float phase = hg_phase(dot(dir, l), g);
        float vis = shadow_atlas_tap(point, i);
        float sigma_i = density_at(point.z);
        float t_cam = analytic_transmittance(u.camera_pos.xyz, dir, s_start);
        float k = t_cam
            * u.sigma_albedo_g_local_intensity.y
            * u.sigma_albedo_g_local_intensity.w
            * u.light_color_scattering.a
            * (1.0 - exp(-sigma_i * ds))
            * phase * atten * cone * vis;
        inscatter += k * u.tint_frame.rgb
            * u.light_color_scattering.rgb;
    }
    // Additive only: alpha 0 leaves transmittance intact.
    out_fog = vec4(inscatter, 0.0);
}
