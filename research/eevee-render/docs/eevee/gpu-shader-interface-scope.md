# ShaderInterface header scope — baselineacfc03c6

## Final four body batch — baselinee5150b13

Four whole builtin name switches278–322/324–345 and input_lookup overloads378–404/
406–417 mapped. Uniform switch17 cases/block switch7 cases plus nullptr defaults.
Name lookup preserves reverse unsigned-count-to-int start, hash comparison, adjacent
collision group name comparisons and immediate nullptr on group failure; isolated
hash match asserts name then returns (release risk unchanged). Binding overload
reverse scans and returns borrowed pointer or nullptr. No inferred enum ordinals.

Full source reparsed without syntax errors:29 function definitions exactly match
all29 TSV signatures/ranges,29 unique entries and29 existing mapping paths. Prior25
body mappings retained, final4 added. Current independent header29 definitions29
partial-text-evidence0 missing-text. This is explicit source-text reconciliation,
NOT native completeness; forward declarations/constructor/destructor declarations
are not implementations and are not added to29. Prior historical counts below remain.

cc89/header21/120 declarations/profile5/GLShader71/preprocessor105/log3 owners and
counts unchanged. Recursive headers/macro expansion/generated-data certification
remain unreviewed; dependency blocker247 and old provenance retained. Prior SELF
nowe5150b13; new4 SELF next batch. GPL fixed SHA unchanged; native enum/hash/StringRef/
pointer/conversion ABI/synchronization/ownership/exception gaps remain. No fullRuntime
count or compile/render/merge/push; std .rti/.rtc/.rtg/.rts --unproved unchanged.

Fixed SHA0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a; GPL-2.0-or-later.
Include edge gpu_shader_private.hh18 -> gpu_shader_interface.hh. Complete text
tree-sitter C++ parse has no ERROR/missing nodes,29 inline function definitions.
Exact qualified signatures/overloads/ranges in gpu-shader-interface-audit.tsv.
Five mapped complete136–157;24 missing-text. Constructor/destructor/debug_print/
sort_inputs/set_image_formats declarations and inline forward declarations are
not additional method bodies. No function-generating macro in this header; tracking
constexpr values48/53/58/63 are data, not method definitions. pragma once14 is guard.

Direct includes: cstring16, BLI_hash_c18/BLI_sys_types19, GPU_format21/GPU_shader22/
GPU_vertex_format23, gpu_shader_create_info24/gpu_texture_private25. These recursive
targets are not semantically reviewed by this pass. GPU_VERT_ATTR_MAX_LEN117,
GPU_NUM_UNIFORMS109/GPU_NUM_UNIFORM_BLOCKS110/GPU_IMAGE_SLOT_MAX120 layout constants
depend on other headers; no generated/preprocessed representation assumed.

Owner blender::gpu::ShaderInterface. cc89 public API methods call this interface;
they are distinct wrappers, not duplicate inline bodies. No existing runtime method
mapping found for selected five; GLShader71/log3/preprocessor105/profile5 scopes
unchanged. Entire header structure accounted, executable/native semantic certification
not claimed. Remaining24 include point query/resources/builtins/counts/names/lookup
and valid-bindings bodies. Native pointer partition/layout/count/name/ownership and
exception ABI partial. No null recovery/initialization/locks invented.

Prior cc89/header21/120 declaration scopes remain independent. Previously selected
profile header5 remains independent. Recursive include/macros/generated-data
certification unfinished; dependency concrete generated-instance blocker247 inputs
unchanged, no repeated blocker-only instance audit. Old source ledger retained;
prior SELF resolvesacfc03c6. No global Runtime count/compile/render/merge/push;
std .rti/.rtc/.rtg/.rts --unproved unchanged.

## Resource lookup batch — baseline0104d96d

Five complete methods159–162/164–167/168–171/173–177/178–182 mapped.
Current29 definitions10 partial19 missing-text. Texture uniform partition, then
SSBO/TLAS sequential offsets and name/int overloads retained. Underlying lookup
not implementation-certified. Independent scopes unchanged; remaining exact entries:
- blender::gpu::ShaderInterface::is_point_shader bool is_point_shader() const:129–132
- blender::gpu::ShaderInterface::buffer_binding_array_get const ShaderInput *buffer_binding_array_get(const StringRefNull name) const:184–189
- blender::gpu::ShaderInterface::buffer_binding_array_get const ShaderInput *buffer_binding_array_get(const int binding) const:190–195
- blender::gpu::ShaderInterface::constant_get const ShaderInput *constant_get(const StringRefNull name) const:197–203
- blender::gpu::ShaderInterface::input_name_get const char *input_name_get(const ShaderInput *input) const:205–208
- blender::gpu::ShaderInterface::uniform_builtin int32_t uniform_builtin(const GPUUniformBuiltin builtin) const:211–215
- blender::gpu::ShaderInterface::ubo_builtin int32_t ubo_builtin(const GPUUniformBlockBuiltin builtin) const:218–222
- blender::gpu::ShaderInterface::attr_len_get bool attr_len_get() const:226–229
- blender::gpu::ShaderInterface::ubo_len_get bool ubo_len_get() const:231–234
- blender::gpu::ShaderInterface::uniform_len_get bool uniform_len_get() const:236–239
- blender::gpu::ShaderInterface::ssbo_len_get bool ssbo_len_get() const:241–244
- blender::gpu::ShaderInterface::constant_len_get bool constant_len_get() const:246–249
- blender::gpu::ShaderInterface::builtin_uniform_name inline const char *ShaderInterface::builtin_uniform_name(GPUUniformBuiltin u):278–322
- blender::gpu::ShaderInterface::builtin_uniform_block_name inline const char *ShaderInterface::builtin_uniform_block_name(GPUUniformBlockBuiltin u):324–345
- blender::gpu::ShaderInterface::set_input_name inline uint32_t ShaderInterface::set_input_name(ShaderInput *input, char *name, uint32_t name_len) const:348–365
- blender::gpu::ShaderInterface::copy_input_name inline void ShaderInterface::copy_input_name(ShaderInput *input, const StringRefNull &name, char *name_buffer, uint32_t &name_buffer_offset) const:367–376
- blender::gpu::ShaderInterface::input_lookup inline const ShaderInput *ShaderInterface::input_lookup(const ShaderInput *const inputs, const uint inputs_len, const StringRefNull name) const:378–404
- blender::gpu::ShaderInterface::input_lookup inline const ShaderInput *ShaderInterface::input_lookup(const ShaderInput *const inputs, const uint inputs_len, const int binding) const:406–417
- blender::gpu::ShaderInterface::valid_bindings_get inline uint ShaderInterface::valid_bindings_get(const ShaderInput *const inputs, const uint inputs_len) const:419–430

Prior SELF now0104d96d; new5 SELF next batch. Recursive/macro/generated certification
unreviewed, native ABI/synchronization/ownership/exception gaps and blocker247 retained.
No fullRuntime total or compile/render/merge/push; std companions/--unproved unchanged.

## Array/constant/name/builtin batch — baseline21f52cc3

Five complete184–189/190–195/197–203/205–208/211–215 mapped.29 definitions15
partial14 missing. Sequential partitions and overloads, name buffer offset, builtin
assertion then index preserved; no recovery. Remaining exact signatures:
- blender::gpu::ShaderInterface::is_point_shader bool is_point_shader() const:129–132
- blender::gpu::ShaderInterface::ubo_builtin int32_t ubo_builtin(const GPUUniformBlockBuiltin builtin) const:218–222
- blender::gpu::ShaderInterface::attr_len_get bool attr_len_get() const:226–229
- blender::gpu::ShaderInterface::ubo_len_get bool ubo_len_get() const:231–234
- blender::gpu::ShaderInterface::uniform_len_get bool uniform_len_get() const:236–239
- blender::gpu::ShaderInterface::ssbo_len_get bool ssbo_len_get() const:241–244
- blender::gpu::ShaderInterface::constant_len_get bool constant_len_get() const:246–249
- blender::gpu::ShaderInterface::builtin_uniform_name inline const char *ShaderInterface::builtin_uniform_name(GPUUniformBuiltin u):278–322
- blender::gpu::ShaderInterface::builtin_uniform_block_name inline const char *ShaderInterface::builtin_uniform_block_name(GPUUniformBlockBuiltin u):324–345
- blender::gpu::ShaderInterface::set_input_name inline uint32_t ShaderInterface::set_input_name(ShaderInput *input, char *name, uint32_t name_len) const:348–365
- blender::gpu::ShaderInterface::copy_input_name inline void ShaderInterface::copy_input_name(ShaderInput *input, const StringRefNull &name, char *name_buffer, uint32_t &name_buffer_offset) const:367–376
- blender::gpu::ShaderInterface::input_lookup inline const ShaderInput *ShaderInterface::input_lookup(const ShaderInput *const inputs, const uint inputs_len, const StringRefNull name) const:378–404
- blender::gpu::ShaderInterface::input_lookup inline const ShaderInput *ShaderInterface::input_lookup(const ShaderInput *const inputs, const uint inputs_len, const int binding) const:406–417
- blender::gpu::ShaderInterface::valid_bindings_get inline uint ShaderInterface::valid_bindings_get(const ShaderInput *const inputs, const uint inputs_len) const:419–430

Prior SELF now21f52cc3; new5 SELF next batch. Independent scopes, recursive/macro/
generated unreviewed ranges/native ABI/ownership/exception and blocker247 retained.
No fullRuntime total or compile/render/merge/push; std companions/--unproved unchanged.

## Boolean-length batch — baseline2888b2e8

Five whole226–229/231–234/236–239/241–244/246–249 mapped, exact member uint
to bool conversion (not count API).29 definitions20 partial9 missing-text. No
initialization/state/locks added. Remaining exact identities:
- blender::gpu::ShaderInterface::is_point_shader bool is_point_shader() const:129–132
- blender::gpu::ShaderInterface::ubo_builtin int32_t ubo_builtin(const GPUUniformBlockBuiltin builtin) const:218–222
- blender::gpu::ShaderInterface::builtin_uniform_name inline const char *ShaderInterface::builtin_uniform_name(GPUUniformBuiltin u):278–322
- blender::gpu::ShaderInterface::builtin_uniform_block_name inline const char *ShaderInterface::builtin_uniform_block_name(GPUUniformBlockBuiltin u):324–345
- blender::gpu::ShaderInterface::set_input_name inline uint32_t ShaderInterface::set_input_name(ShaderInput *input, char *name, uint32_t name_len) const:348–365
- blender::gpu::ShaderInterface::copy_input_name inline void ShaderInterface::copy_input_name(ShaderInput *input, const StringRefNull &name, char *name_buffer, uint32_t &name_buffer_offset) const:367–376
- blender::gpu::ShaderInterface::input_lookup inline const ShaderInput *ShaderInterface::input_lookup(const ShaderInput *const inputs, const uint inputs_len, const StringRefNull name) const:378–404
- blender::gpu::ShaderInterface::input_lookup inline const ShaderInput *ShaderInterface::input_lookup(const ShaderInput *const inputs, const uint inputs_len, const int binding) const:406–417
- blender::gpu::ShaderInterface::valid_bindings_get inline uint ShaderInterface::valid_bindings_get(const ShaderInput *const inputs, const uint inputs_len) const:419–430

Prior SELF now2888b2e8; new5 SELF next batch. Independent cc89/header21/120/profile5,
recursive/macro/generated unreviewed scopes/native ABI gaps and blocker247 retained.
No fullRuntime total or compile/render/merge/push; std companions/--unproved unchanged.

## Names/state/binding-count batch — baseline41374a23

Five complete129–132/218–222/348–365/367–376/419–430 mapped.29 definitions25
partial4 missing-text. POINT_SIZE bit equality, assertion then block index, exact
name len-1 test and scan from len, NUL memcpy before offset update, reverse binding
count preserved. Native narrowing/unsigned-to-int and signed-overflow gaps retained.
Remaining exact source identities:
- blender::gpu::ShaderInterface::builtin_uniform_name inline const char *ShaderInterface::builtin_uniform_name(GPUUniformBuiltin u):278–322
- blender::gpu::ShaderInterface::builtin_uniform_block_name inline const char *ShaderInterface::builtin_uniform_block_name(GPUUniformBlockBuiltin u):324–345
- blender::gpu::ShaderInterface::input_lookup inline const ShaderInput *ShaderInterface::input_lookup(const ShaderInput *const inputs, const uint inputs_len, const StringRefNull name) const:378–404
- blender::gpu::ShaderInterface::input_lookup inline const ShaderInput *ShaderInterface::input_lookup(const ShaderInput *const inputs, const uint inputs_len, const int binding) const:406–417

Prior SELF now41374a23; new5 SELF next batch. No repeat of previous20 or independent
cc89/header21/120/profile5 owners. Recursive/macro/generated certification unreviewed,
old provenance/dependency blocker247/native ABI synchronization ownership exception
gaps retained. No fullRuntime total or compile/render/merge/push; std companions/--unproved unchanged.
