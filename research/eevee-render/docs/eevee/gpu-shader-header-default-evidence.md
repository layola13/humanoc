# Direct header default/empty definition evidence

Fixed upstream `0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a`; baseline `1f55123`.
GPL-2.0-or-later. These are source evidence, NOT new executable implementations.

## gpu/GPU_shader.hh:475

Qualified identity: blender::gpu::StaticShader::StaticShader(). Exact definition:

```cpp
StaticShader() = default;
```

No explicit body or branches. Native NonCopyable base/default member construction
applies. Members at452–458: std::string info_name_; atomic shader_=nullptr;
atomic failed_=false; std::mutex mutex_; compilation_handle_=0. These are observed
upstream initializers, not invented Rattle defaults. Constructor failure/implicit
destruction, atomic layout and mutex/ownership ABI remain native gaps. No empty
Rattle function is created to stand in for this defaulted constructor.

## gpu/intern/gpu_shader_private.hh:227

Qualified identity: blender::gpu::ShaderCompiler::specialize_shader(
const ShaderSpecialization &). Exact definition:

```cpp
virtual void specialize_shader(const ShaderSpecialization & /*specialization*/) {};
```

Actual upstream empty virtual default, not pure virtual and not a declaration-only
method. No branches, state mutations, lifecycle calls, locks or error returns.
No empty Rattle implementation or success return fabricated. Native virtual
dispatch/backend overrides and borrowed parameter ABI remain unimplemented.
