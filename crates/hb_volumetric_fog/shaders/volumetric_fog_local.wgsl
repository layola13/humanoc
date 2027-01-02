// Per-light bounding-quad volumetric fog, WGSL half of
// the registered dual-source pair (GLSL twin:
// volumetric_fog_local.frag.glsl). Formula-for-formula
// mirror of crates/hb_volumetric_fog src/local_light.rt +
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

const INV_4PI: f32 = 0.07957747;
const GOLDEN_ANGLE: f32 = 2.39996;

struct LocalFogParams {
    sigma_albedo_g_local_intensity: vec4<f32>,
    height: vec4<f32>,
    tint_frame: vec4<f32>,
    camera_pos: vec4<f32>,
    camera_right: vec4<f32>,
    camera_up: vec4<f32>,
    camera_forward: vec4<f32>,
    light_pos_range: vec4<f32>,
    light_dir_cos_outer: vec4<f32>,
    // rgb colour*intensity, a volumetric_scattering
    light_color_scattering: vec4<f32>,
    light_misc: vec4<f32>,
    shadow_view_proj: mat4x4<f32>,
    atlas_slot: vec4<f32>,
    atlas_params: vec4<f32>,
}

@group(0) @binding(0) var<uniform> u: LocalFogParams;
@group(0) @binding(1) var u_depth: texture_2d<f32>;
@group(0) @binding(2) var u_shadow_atlas: texture_depth_2d;
@group(0) @binding(3) var u_shadow_sampler: sampler_comparison;
@group(0) @binding(4) var u_linear_sampler: sampler;

fn hg_phase(cos_theta: f32, g: f32) -> f32 {
    let c = clamp(cos_theta, -1.0, 1.0);
    let denom = 1.0 + g * g - 2.0 * g * c;
    return INV_4PI * (1.0 - g * g) / (denom * sqrt(denom));
}

fn density_at(z: f32) -> f32 {
    let sigma = u.sigma_albedo_g_local_intensity.x;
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

fn ign_jitter(pixel: vec2<f32>, frame: f32) -> f32 {
    let n = 52.9829189 * fract(0.06711056 * pixel.x + 0.00583715 * pixel.y);
    return fract(fract(n) + frame * 0.61803399);
}

// Radius-1-texel spiral tap offset, golden angle per step.
fn spiral_offset(step: i32) -> vec2<f32> {
    let a = f32(step) * GOLDEN_ANGLE;
    return vec2<f32>(cos(a), sin(a));
}

// Closed-form optical depth integral of density_at along
// the ray (local_light::analytic_optical_depth): local
// samples are discontinuous, so camera attenuation is
// analytic, never recursive.
fn tau_above(z0: f32, dz: f32, dist: f32, base: f32) -> f32 {
    let sigma = u.sigma_albedo_g_local_intensity.x;
    let falloff = u.height.y;
    let head = sigma * exp(-falloff * (z0 - base));
    let x = falloff * dz * dist;
    if (abs(x) < 0.0001) {
        return head * dist * (1.0 - x * 0.5 + x * x / 6.0);
    }
    return head * (1.0 - exp(-x)) / (falloff * dz);
}

fn analytic_optical_depth(origin: vec3<f32>, dir: vec3<f32>,
                          dist: f32) -> f32 {
    let sigma = u.sigma_albedo_g_local_intensity.x;
    let base = u.height.x;
    let falloff = u.height.y;
    if (dist <= 0.0 || sigma == 0.0) {
        return 0.0;
    }
    if (falloff == 0.0) {
        return sigma * dist;
    }
    if (base <= 0.0) {
        return tau_above(origin.z, dir.z, dist, 0.0);
    }
    let z0 = origin.z;
    let dz = dir.z;
    if (dz == 0.0) {
        if (z0 <= base) {
            return sigma * dist;
        }
        return tau_above(z0, 0.0, dist, base);
    }
    let s_cross = (base - z0) / dz;
    if (s_cross <= 0.0 || s_cross >= dist) {
        if (z0 <= base && z0 + dz * dist <= base) {
            return sigma * dist;
        }
        return tau_above(z0, dz, dist, base);
    }
    let z_cross = z0 + dz * s_cross;
    if (dz > 0.0) {
        return sigma * s_cross
            + tau_above(z_cross, dz, dist - s_cross, base);
    }
    return tau_above(z0, dz, s_cross, base)
        + sigma * (dist - s_cross);
}

fn analytic_transmittance(origin: vec3<f32>, dir: vec3<f32>,
                          dist: f32) -> f32 {
    return exp(-analytic_optical_depth(origin, dir, dist));
}

// Ray interval inside the light volume: bounding sphere,
// then spot axial slab + cone quadratic. hi <= lo = miss.
fn ray_light_interval(origin: vec3<f32>, dir: vec3<f32>,
                      far_dist: f32) -> vec2<f32> {
    let oc = origin - u.light_pos_range.xyz;
    let range = u.light_pos_range.w;
    let b = dot(oc, dir);
    let c = dot(oc, oc) - range * range;
    let disc = b * b - c;
    if (disc < 0.0 || far_dist <= 0.0) {
        return vec2<f32>(0.0, 0.0);
    }
    let root = sqrt(disc);
    var lo = max(-b - root, 0.0);
    var hi = min(-b + root, far_dist);
    if (hi <= lo) {
        return vec2<f32>(0.0, 0.0);
    }
    if (i32(u.light_misc.y) == 2) {
        let axis = normalize(u.light_dir_cos_outer.xyz);
        let w_axis = dot(oc, axis);
        let d_axis = dot(dir, axis);
        if (d_axis == 0.0) {
            if (w_axis < 0.0 || w_axis > range) {
                return vec2<f32>(0.0, 0.0);
            }
        } else {
            let s0 = (0.0 - w_axis) / d_axis;
            let s1 = (range - w_axis) / d_axis;
            lo = max(lo, min(s0, s1));
            hi = min(hi, max(s0, s1));
            if (hi <= lo) {
                return vec2<f32>(0.0, 0.0);
            }
        }
        let cos_outer = u.light_dir_cos_outer.w;
        let cos2 = cos_outer * cos_outer;
        let qa = d_axis * d_axis - cos2;
        let qb = 2.0 * (w_axis * d_axis - cos2 * b);
        let qc = w_axis * w_axis - cos2 * dot(oc, oc);
        if (abs(qa) < 1e-12) {
            if (abs(qb) < 1e-12) {
                if (qc < 0.0) {
                    return vec2<f32>(0.0, 0.0);
                }
            } else {
                let s = -qc / qb;
                if (qb > 0.0) {
                    lo = max(lo, s);
                } else {
                    hi = min(hi, s);
                }
            }
        } else {
            let qdisc = qb * qb - 4.0 * qa * qc;
            if (qdisc < 0.0) {
                if (qa < 0.0) {
                    return vec2<f32>(0.0, 0.0);
                }
            } else {
                let qroot = sqrt(qdisc);
                let r0 = (-qb - qroot) / (2.0 * qa);
                let r1 = (-qb + qroot) / (2.0 * qa);
                let r_lo = min(r0, r1);
                let r_hi = max(r0, r1);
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
    return vec2<f32>(lo, hi);
}

// One shadow atlas tap: slot transform, spiral offset in
// texels, clamped inside the slot rect, bias + intensity.
fn shadow_atlas_tap(point: vec3<f32>, step: i32) -> f32 {
    let clip = u.shadow_view_proj * vec4<f32>(point, 1.0);
    if (clip.w <= 0.0) {
        return 1.0;
    }
    let proj = clip.xyz / clip.w;
    let uv = proj.xy * 0.5 + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0
        || proj.z < 0.0 || proj.z > 1.0) {
        return 1.0;
    }
    var atlas_uv = u.atlas_slot.xy + uv * u.atlas_slot.zw;
    atlas_uv += spiral_offset(step) / u.atlas_params.xy;
    let slot_min = u.atlas_slot.xy;
    let slot_max = u.atlas_slot.xy + u.atlas_slot.zw;
    atlas_uv = clamp(atlas_uv, slot_min, slot_max);
    let lit = textureSampleCompare(u_shadow_atlas,
        u_shadow_sampler, atlas_uv, proj.z - u.atlas_params.z);
    return 1.0 - u.atlas_params.w + u.atlas_params.w * lit;
}

@fragment
fn fs_main(@location(0) v_uv: vec2<f32>,
           @builtin(position) frag_coord: vec4<f32>) -> @location(0) vec4<f32> {
    if (u.light_misc.w == 0.0) {
        return vec4<f32>(0.0);
    }
    let ndc = vec2<f32>(v_uv.x * 2.0 - 1.0, 1.0 - v_uv.y * 2.0);
    let dir = normalize(
        u.camera_forward.xyz
        + u.camera_right.xyz * ndc.x * u.camera_right.w * u.camera_pos.w
        + u.camera_up.xyz * ndc.y * u.camera_pos.w);
    let forward_depth = textureSample(u_depth, u_linear_sampler, v_uv).r;
    let scene_dist = forward_depth / max(dot(dir, u.camera_forward.xyz), 1e-4);
    let far_dist = min(scene_dist, u.height.z);
    let interval = ray_light_interval(u.camera_pos.xyz, dir, far_dist);
    let sigma = u.sigma_albedo_g_local_intensity.x;
    if (interval.y <= interval.x || sigma == 0.0) {
        return vec4<f32>(0.0);
    }
    let steps = i32(u.height.w);
    let ds = (interval.y - interval.x) / f32(steps);
    var jitter = 0.5;
    if (u.camera_up.w > 0.5) {
        jitter = ign_jitter(frag_coord.xy, u.tint_frame.a);
    }
    let g = u.sigma_albedo_g_local_intensity.z;
    var inscatter = vec3<f32>(0.0);
    for (var i = 0; i < steps; i++) {
        let s_start = interval.x + f32(i) * ds;
        let s = s_start + jitter * ds;
        let point = u.camera_pos.xyz + dir * s;
        let to_light = u.light_pos_range.xyz - point;
        let d = length(to_light);
        if (d <= 0.0 || d > u.light_pos_range.w) {
            continue;
        }
        let l = to_light / d;
        var cone = 1.0;
        if (i32(u.light_misc.y) == 2) {
            let cos_cone = dot(normalize(u.light_dir_cos_outer.xyz), -l);
            if (cos_cone <= u.light_dir_cos_outer.w) {
                continue;
            }
            cone = smoothstep(u.light_dir_cos_outer.w,
                              u.light_misc.x, cos_cone);
        }
        var atten = 1.0 / (d * d);
        if (i32(u.light_misc.z) == 1) {
            atten = 1.0 - d / u.light_pos_range.w;
        }
        let phase = hg_phase(dot(dir, l), g);
        let vis = shadow_atlas_tap(point, i);
        let sigma_i = density_at(point.z);
        let t_cam = analytic_transmittance(u.camera_pos.xyz, dir, s_start);
        let k = t_cam
            * u.sigma_albedo_g_local_intensity.y
            * u.sigma_albedo_g_local_intensity.w
            * u.light_color_scattering.a
            * (1.0 - exp(-sigma_i * ds))
            * phase * atten * cone * vis;
        inscatter += k * u.tint_frame.rgb
            * u.light_color_scattering.rgb;
    }
    // Additive only: alpha 0 leaves transmittance intact.
    return vec4<f32>(inscatter, 0.0);
}
