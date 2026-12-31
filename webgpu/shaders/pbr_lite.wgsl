// humanoc WebGPU PBR-lite forward pass (registered asset, docs/WEBGPU.md).
//
// PlayCanvas-close shape: one forward pass, StandardMaterial-like
// channels (base colour / metalness / gloss-as-roughness / clearcoat /
// emissive / opacity), directional + omni + spot + area-as-omni
// lights, HDR linear output. Speed/clean choices: no noise, no TAA
// dependency, host renders MSAA x4 into rgba16float; tonemap and fog
// live in fog_raymarch.wgsl (always run, sigma=0 = tonemap only), so
// this pass never double-fogs. bob remains the acceptance truth; this
// is a realtime preview surface only (docs/GPU_EVAL.md section 2).
//
// Bindings (registry: hb_cli webgpu-export writes shaders.json):
//   group 0 binding 0: FrameUniforms   (per frame)
//   group 0 binding 1: array<Light,16> (per frame, count in frame)
//   group 1 binding 0: DrawUniforms    (per part: model + material)
//   group 1 binding 1: base colour texture (1x1 white when untextured)
//   group 1 binding 2: sampler
// Vertex attributes (host fills from the part GLB, Y-up glTF frame):
//   location 0 position vec3, 1 normal vec3, 2 uv vec2, 3 colour vec4.

struct FrameUniforms {
    view_proj: mat4x4<f32>,
    camera_pos: vec4<f32>,   // xyz world, w exposure
    ambient: vec4<f32>,      // rgb world colour * strength, w unused
    fog: vec4<f32>,          // x sigma (/m), y height (0 = uniform),
                             // z scattering albedo, w phase g
    fog_color: vec4<f32>,    // rgb inscatter/background colour, w bloom
    light_count: vec4<u32>,  // x count (<= 16)
};

struct Light {
    // kind: 0 sun (position = direction TO the sun), 1 point,
    // 2 spot, 3 area (approximated as omni at centre, registered).
    position_kind: vec4<f32>,
    color_power: vec4<f32>,     // rgb colour, w power (scene.json raw)
    direction_cos: vec4<f32>,   // xyz spot/area facing, w cos(outer)
    radius_blend: vec4<f32>,    // x radius, y spot blend, zw unused
};

struct DrawUniforms {
    model: mat4x4<f32>,
    base_color: vec4<f32>,      // rgb, w alpha
    material: vec4<f32>,        // x metallic, y roughness,
                                // z clearcoat, w clearcoat roughness
    emissive: vec4<f32>,        // rgb emissive, w emission strength
};

@group(0) @binding(0) var<uniform> frame: FrameUniforms;
@group(0) @binding(1) var<uniform> lights: array<Light, 16>;
@group(1) @binding(0) var<uniform> draw: DrawUniforms;
@group(1) @binding(1) var base_texture: texture_2d<f32>;
@group(1) @binding(2) var base_sampler: sampler;

struct VertexIn {
    @location(0) position: vec3<f32>,
    @location(1) normal: vec3<f32>,
    @location(2) uv: vec2<f32>,
    @location(3) color: vec4<f32>,
};

struct VertexOut {
    @builtin(position) clip: vec4<f32>,
    @location(0) world_pos: vec3<f32>,
    @location(1) world_normal: vec3<f32>,
    @location(2) uv: vec2<f32>,
    @location(3) color: vec4<f32>,
};

@vertex
fn vs_main(in: VertexIn) -> VertexOut {
    var out: VertexOut;
    let world = draw.model * vec4<f32>(in.position, 1.0);
    out.world_pos = world.xyz;
    // Non-uniform scale makes this approximate; host may pass a
    // normal matrix in a later registry version (registered).
    out.world_normal = normalize((draw.model * vec4<f32>(in.normal, 0.0)).xyz);
    out.uv = in.uv;
    out.color = in.color;
    out.clip = frame.view_proj * world;
    return out;
}

fn distribution_ggx(n_dot_h: f32, roughness: f32) -> f32 {
    let a = roughness * roughness;
    let a2 = a * a;
    let d = n_dot_h * n_dot_h * (a2 - 1.0) + 1.0;
    return a2 / max(3.14159265 * d * d, 1.0e-6);
}

fn geometry_smith(n_dot_v: f32, n_dot_l: f32, roughness: f32) -> f32 {
    let k = (roughness + 1.0) * (roughness + 1.0) / 8.0;
    let gv = n_dot_v / max(n_dot_v * (1.0 - k) + k, 1.0e-6);
    let gl = n_dot_l / max(n_dot_l * (1.0 - k) + k, 1.0e-6);
    return gv * gl;
}

fn fresnel_schlick(cos_theta: f32, f0: vec3<f32>) -> vec3<f32> {
    return f0 + (vec3<f32>(1.0) - f0) * pow(1.0 - cos_theta, 5.0);
}

// One light's HDR radiance contribution. Point/spot/area fall off
// 1/d^2 with the declared radius as a soft floor so a light inside
// geometry cannot blow out to Inf (clean image over fake sparkle).
fn shade_light(light: Light, n: vec3<f32>, v: vec3<f32>,
               world_pos: vec3<f32>, albedo: vec3<f32>,
               metallic: f32, roughness: f32, clearcoat: f32,
               cc_roughness: f32) -> vec3<f32> {
    let kind = u32(light.position_kind.w + 0.5);
    var l: vec3<f32>;
    var radiance = light.color_power.rgb * light.color_power.w;
    if (kind == 0u) {
        l = normalize(light.position_kind.xyz);
    } else {
        let to_light = light.position_kind.xyz - world_pos;
        let dist = length(to_light);
        l = to_light / max(dist, 1.0e-6);
        let floor_d = max(light.radius_blend.x, 0.05);
        radiance = radiance / max(dist * dist, floor_d * floor_d);
        if (kind == 2u) {
            let cos_angle = dot(-l, normalize(light.direction_cos.xyz));
            let outer = light.direction_cos.w;
            let inner = mix(outer, 1.0, clamp(light.radius_blend.y, 0.0, 1.0));
            radiance = radiance * smoothstep(outer, max(inner, outer + 1.0e-4), cos_angle);
        }
    }
    let n_dot_l = max(dot(n, l), 0.0);
    if (n_dot_l <= 0.0) {
        return vec3<f32>(0.0);
    }
    let h = normalize(v + l);
    let n_dot_v = max(dot(n, v), 1.0e-4);
    let n_dot_h = max(dot(n, h), 0.0);
    let v_dot_h = max(dot(v, h), 0.0);
    let f0 = mix(vec3<f32>(0.04), albedo, metallic);
    let f = fresnel_schlick(v_dot_h, f0);
    let spec = distribution_ggx(n_dot_h, roughness)
        * geometry_smith(n_dot_v, n_dot_l, roughness) * f
        / max(4.0 * n_dot_v * n_dot_l, 1.0e-6);
    let kd = (vec3<f32>(1.0) - f) * (1.0 - metallic);
    var color = (kd * albedo / 3.14159265 + spec) * radiance * n_dot_l;
    if (clearcoat > 0.0) {
        let cc_f = fresnel_schlick(v_dot_h, vec3<f32>(0.04)).x;
        let cc = distribution_ggx(n_dot_h, max(cc_roughness, 0.03))
            * geometry_smith(n_dot_v, n_dot_l, max(cc_roughness, 0.03))
            * cc_f / max(4.0 * n_dot_v * n_dot_l, 1.0e-6);
        color = color + vec3<f32>(cc * clearcoat) * radiance * n_dot_l;
    }
    return color;
}

@fragment
fn fs_main(in: VertexOut) -> @location(0) vec4<f32> {
    let tex = textureSample(base_texture, base_sampler, in.uv);
    let albedo = draw.base_color.rgb * tex.rgb * in.color.rgb;
    let alpha = draw.base_color.w * tex.a * in.color.a;
    let metallic = clamp(draw.material.x, 0.0, 1.0);
    let roughness = clamp(draw.material.y, 0.03, 1.0);
    let n = normalize(in.world_normal);
    let v = normalize(frame.camera_pos.xyz - in.world_pos);
    // Ambient = world colour (PlayCanvas scene.ambientLight shape).
    var color = albedo * frame.ambient.rgb * (1.0 - metallic * 0.5);
    let count = min(frame.light_count.x, 16u);
    for (var i = 0u; i < count; i = i + 1u) {
        color = color + shade_light(lights[i], n, v, in.world_pos,
            albedo, metallic, roughness, draw.material.z, draw.material.w);
    }
    color = color + draw.emissive.rgb * draw.emissive.w;
    // HDR linear out; fog_raymarch.wgsl composites + tonemaps.
    return vec4<f32>(color, alpha);
}
