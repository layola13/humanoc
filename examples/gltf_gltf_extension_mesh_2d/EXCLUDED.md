# gltf_extension_mesh_2d — 2D 排除登记（不抄、不渲染）

上游：Bevy `examples/gltf/gltf_extension_mesh_2d.rs`（MIT/Apache）。

语义：用 `GltfExtensionHandler` 把 glTF 3D 网格在加载时转换成
Mesh2d + 自定义 Material2d（`__BARYCENTRIC` 自定义顶点属性、
`shaders/custom_gltf_2d.wesl` 白色三角形边框着色），场景
`models/barycentric/barycentric.gltf` 缩放 150 倍，Camera2d 渲染；
与 `custom_gltf_vertex_attribute` 同一视觉效果、不同实现路径
（extension handler 的 `on_spawn_mesh_and_material` 钩子替换
Mesh3d/StandardMaterial 为 Mesh2d/CustomMaterial）。

排除理由：AGENTS.md 铁律「UI/2D 排除登记」——Mesh2d /
Material2d / Camera2d 属 2D 渲染面（sprite/sprite_render），
不抄、不做 bob 视频。本目录仅作登记，无 gen.ml / .humanoc /
视频；协调者汇总时按「2D 排除」计数，勿计入完成数。

注：同为 2D 的 `custom_gltf_vertex_attribute` 按本线任务要求
已做 bob 3D 等价渲染并在该例头注释登记此差异。
