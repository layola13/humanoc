// humanoc WebGPU fog raymarch + composite pass (registered asset,
// docs/WEBGPU.md). Fullscreen triangle after pbr_lite.wgsl.
//
// Mapping is the GPU_EVAL.md section 3 anchor, not a new look:
// sigma = bob fog amount (extinction /m, T = exp(-sigma*d)),
// height = density scale height rho(z) = sigma*exp(-z/height)
// (0 = uniform; z is world Y here, the glTF Y-up frame), inscatter
// colour = background/world colour, Henyey-Greenstein phase with
// g from the scene (default 0.5, Bevy volumetric default; bob's
// measured phase is side~=back, registered difference, preview
// never scores). All lights scatter (bob behaviour), unlike Bevy's
// per-light opt-in. Single scattering only; ambient inscatter term
// compensates the missing multiple scattering at one point.
//
// Speed/clean: host may render this pass at half resolution and
// upsample (depth-aware); step count is a uniform (default 48),
// jitter is a fixed blue-noise-free hash of the pixel (no temporal
// accumulation, so no ghosting; banding is the registered cost).
// sigma = 0 still runs the pass as the tonemap/composite step.
//
// Bindings (registry: hb_cli webgpu-export writes shaders.json):
//   group 0 binding 0: FogUniforms
//   group 0 binding 1: array<Light,16> (same layout as pbr_lite)
//   group 0 binding 2: HDR colour texture (rgba16float)
//   group 0 binding 3: depth texture (depth32float, sampled)
//   group 0 binding 4: directional shadow map (depth, sampled;
//                      1x1 white = no shadow when host has none)
//   group 0 binding 5: sampler (linear, clamp)
//   group 0 binding 6: shadow sampler (comparison)

struct FogUniforms {
    inv_view_proj: mat4x4<f32>,
    shadow_view_proj: mat4x4<f32>,
    camera_pos: vec4<f32>,   // xyz world, w exposure
    fog: vec4<f32>,          // x sigma, y height (0 = uniform),
                             // z scattering albedo, w phase g
    fog_color: vec4<f32>,    // rgb inscatter colour, w bloom strength
    params: vec4<f32>,       // x steps, y max distance,
                             // z ambient inscatter, w shadow strength
    light_count: vec4<u32>,  // x count (<= 16)
};

struct Light {
    position_kind: vec4<f32>,   // kind 0 sun dir-to, 1 point,
                                // 2 spot, 3 area-as-omni
    color_power: vec4<f32>,
    direction_cos: vec4<f32>,
    radius_blend: vec4<f32>,
};

@group(0) @binding(0) var<uniform> fog_u: FogUniforms;
@group(0) @binding(1) var<uniform> lights: array<Light, 16>;
@group(0) @binding(2) var hdr_texture: texture_2d<f32>;
@group(0) @binding(3) var depth_texture: texture_2d<f32>;
@group(0) @binding(4) var shadow_texture: texture_depth_2d;
@group(0) @binding(5) var linear_sampler: sampler;
@group(0) @binding(6) var shadow_sampler: sampler_comparison;

struct VertexOut {
    @builtin(position) clip: vec4<f32>,
    @location(0) uv: vec2<f32>,
};

@vertex
fn vs_main(@builtin(vertex_index) index: u32) -> VertexOut {
    var out: VertexOut;
    let x = f32(i32(index & 1u) * 4 - 1);
    let y = f32(i32(index >> 1u) * 4 - 1);
    out.clip = vec4<f32>(x, y, 0.0, 1.0);
    out.uv = vec2<f32>((x + 1.0) * 0.5, (1.0 - y) * 0.5);
    return out;
}

fn phase_hg(cos_theta: f32, g: f32) -> f32 {
    let g2 = g * g;
    let d = 1.0 + g2 - 2.0 * g * cos_theta;
    return (1.0 - g2) / max(12.5663706 * pow(max(d, 1.0e-6), 1.5), 1.0e-6);
}

fn density_at(world_y: f32) -> f32 {
    let sigma = fog_u.fog.x;
    let height = fog_u.fog.y;
    if (height > 0.0) {
        return sigma * exp(-max(world_y, 0.0) / height);
    }
    return sigma;
}

// Directional shadow visibility for the sun (kind 0); 1.0 when the
// host bound the 1x1 no-shadow texture or shadow strength is 0.
fn sun_visibility(world_pos: vec3<f32>) -> f32 {
    if (fog_u.params.w <= 0.0) {
        return 1.0;
    }
    let clip = fog_u.shadow_view_proj * vec4<f32>(world_pos, 1.0);
    if (clip.w <= 0.0) {
        return 1.0;
    }
    let ndc = clip.xyz / clip.w;
    let uv = vec2<f32>(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5);
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0
        || ndc.z < 0.0 || ndc.z > 1.0) {
        return 1.0;
    }
    let lit = textureSampleCompare(shadow_texture, shadow_sampler,
        uv, ndc.z - 0.0005);
    return mix(1.0, lit, clamp(fog_u.params.w, 0.0, 1.0));
}

// Inscattered radiance at one march point from every light.
fn inscatter_at(pos: vec3<f32>, view_dir: vec3<f32>) -> vec3<f32> {
    var sum = fog_u.fog_color.rgb * fog_u.params.z;
    let count = min(fog_u.light_count.x, 16u);
    for (var i = 0u; i < count; i = i + 1u) {
        let light = lights[i];
        let kind = u32(light.position_kind.w + 0.5);
        var l: vec3<f32>;
        var radiance = light.color_power.rgb * light.color_power.w;
        if (kind == 0u) {
            l = normalize(light.position_kind.xyz);
            radiance = radiance * sun_visibility(pos);
        } else {
            let to_light = light.position_kind.xyz - pos;
            let dist = length(to_light);
            l = to_light / max(dist, 1.0e-6);
            let floor_d = max(light.radius_blend.x, 0.05);
            radiance = radiance / max(dist * dist, floor_d * floor_d);
            if (kind == 2u) {
                let cos_angle = dot(-l, normalize(light.direction_cos.xyz));
                let outer = light.direction_cos.w;
                let inner = mix(outer, 1.0,
                    clamp(light.radius_blend.y, 0.0, 1.0));
                radiance = radiance * smoothstep(outer,
                    max(inner, outer + 1.0e-4), cos_angle);
            }
        }
        // cos between view ray and direction to the light: forward
        // scattering peaks looking toward the light (light shafts).
        let cos_theta = dot(view_dir, l);
        sum = sum + radiance * phase_hg(cos_theta, fog_u.fog.w)
            * 12.5663706;
    }
    return sum;
}

// Khronos neutral tonemap approximation (PlayCanvas neutral shape).
fn tonemap_neutral(color: vec3<f32>) -> vec3<f32> {
    let x = max(color, vec3<f32>(0.0));
    return clamp(x * (x + 0.0245786) - 0.000090537,
        vec3<f32>(0.0), vec3<f32>(1.0))
        / (x * (0.983729 * x + 0.4329510) + 0.238081);
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
    let hdr = textureSample(hdr_texture, linear_sampler, in.uv);
    var color = hdr.rgb;
    let sigma = fog_u.fog.x;
    if (sigma > 0.0) {
        let depth = textureSample(depth_texture, linear_sampler, in.uv).x;
        let ndc = vec4<f32>(in.uv.x * 2.0 - 1.0, 1.0 - in.uv.y * 2.0,
            depth, 1.0);
        let world_h = fog_u.inv_view_proj * ndc;
        let far_point = world_h.xyz / max(world_h.w, 1.0e-6);
        let origin = fog_u.camera_pos.xyz;
        let ray = far_point - origin;
        let scene_dist = min(length(ray), fog_u.params.y);
        let dir = ray / max(length(ray), 1.0e-6);
        let steps = u32(clamp(fog_u.params.x, 1.0, 128.0));
        let step_len = scene_dist / f32(steps);
        // Fixed per-pixel jitter breaks banding without temporal
        // accumulation (clean stills, no ghosting on scrub).
        let jitter = fract(sin(dot(in.uv, vec2<f32>(127.1, 311.7)))
            * 43758.5453);
        var transmittance = 1.0;
        var scattered = vec3<f32>(0.0);
        for (var s = 0u; s < steps; s = s + 1u) {
            let t = (f32(s) + jitter) * step_len;
            let pos = origin + dir * t;
            let density = density_at(pos.y);
            let step_t = exp(-density * step_len);
            let sigma_scat = density * clamp(fog_u.fog.z, 0.0, 1.0);
            scattered = scattered + transmittance
                * inscatter_at(pos, dir) * sigma_scat * step_len;
            transmittance = transmittance * step_t;
            if (transmittance < 0.003) {
                break;
            }
        }
        color = color * transmittance + scattered;
    }
    color = color * fog_u.camera_pos.w;
    // Bloom is registered, not faked: strength rides the uniform for
    // a future host blur pass; this pass adds no glow of its own.
    return vec4<f32>(tonemap_neutral(color), hdr.a);
}
