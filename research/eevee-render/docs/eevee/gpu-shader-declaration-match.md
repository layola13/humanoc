# GPU shader declaration semantic reconciliation — batch 1

## Final four actual-body batch — baseline1c679c84

Base Shader print_log43–274, printf_begin382–397/printf_end399–461 and immediate
immGetShader83–86 whole text mapped. Base log handles all filtering/sanitization/
context/severity/output/free branches. Printf preserves disabled/null/dependency/
empty/zero guards, buffer create-clear-push and pop-read-free, overflow/bits/format
branches. Immediate returns imm->shader borrowed, not Context shader substitution.
No existing GL log3/GLShader71/preprocessor105 owner changed or duplicate counted.
120 now100 reviewed mapped (86 current cc+14 other cc)+1 prior default-constant
reference link+19 pure virtual.0 actual unmapped/0 pending/0 source-only in explicit
ledger; prior link remains separately sourced289 to496–499. These are partial text
evidence, not native implementations. cc89/header21 unchanged. Macro expansion and
transitive-header/configuration audit unfinished; old provenance/native ABI/resource/
synchronization/ownership/exception gaps and independent blocker247 preserved.
No global Runtime total or compile/render/merge/push; std companions/--unproved unchanged.

## Base parser source-location batch — baseline6f75114d

Eight actual other-cc missing bodies listed by class/source owner before batch.
Four GPULogParser bodies327–330/332–346/348–361/364–375 wholly mapped in
gpu_log_source_locations.rt. Native number conversion/output pointer, 1-based
line search and size_t(-1), borrowed filename and nearest directive/stoll/count
branches retained. No default error recovery added. Existing GL parser log3 only
calls base helpers; Context printf callbacks are not printf body mappings.
GLShader71/preprocessor105/log3 owners and independent partial counts unchanged.

120 cumulative96 reviewed mapped (86 current+10 other),4 actual defined missing,
1 prior link,19 pure. Remaining4: Shader::print_log gpu_shader_log.cc43–274;
printf_begin382–397; printf_end399–461; immGetShader gpu_immediate.cc83–86.
No pending or source-declaration-only in explicit ledger; no native implementation
claim. cc89/header21 unchanged. Prior SELF now6f75114d; new4 SELF next batch.
Old provenance/dependency blocker247/native ABI/synchronization/ownership/exception
gaps retained; macros/transitive headers unfinished. No fullRuntime count or compile/
render/merge/push; std companions/--unproved unchanged.

## Batch5 — baseline95259ea4

Final20 candidates adjudicated:6 current-cc existing maps;1 existing preprocessor
map;5 new complete GPULogParser helper maps;8 actual other-cc definitions still
missing-text. No source-declaration-only among these20. All exact signatures/
declaration and definition ranges retained in TSV. No templates or overloads;
print_log definition top-level const bool is signature-equivalent to bool.

Remaining actual bodies: Shader::print_log gpu_shader_log.cc43–274; GPULogParser::
parse_number327–330, line_start_get332–346, filename_get348–361, source_line_get364–375;
printf_begin382–397, printf_end399–461; immGetShader gpu_immediate.cc83–86. These8 are
not undefined declarations and not mapped implementations. They are outside the
original cc89/direct-header21 inventory. No independent log scope completion claimed.

120 cumulative:92 semantically reviewed defined/partial-mapped declarations
(86 current cc+6 other cc),8 defined-other-cc missing-text,1 prior reference-return
link,19 pure virtual.0 pending short-name candidates;0 source-declaration-only in
the101 non-pure ledger. Prior public289 default-constant reference link to cc496–499
remains separately sourced, not newly counted reviewed. Pure virtual declarations
are not missing implementations. Scope is explicit declarations only; allocator
macro expansion, transitive headers and configuration-dependent semantic certification
remain unfinished. Native ABI/synchronization/ownership/exception gaps persist.
Original cc89/header21 counts unchanged; old provenance and other independent partial/
dependency blocker247 preserved. No global Runtime total, compile/render/merge/push;
std rti/rtc/rtg/rts --unproved unchanged.

## Batch4 — baseline bd10c0c9

Twenty resource/base-Shader/ShaderCompiler declarations matched current cc definitions
and existing partial mapping files. Exact namespace/type/range evidence in TSV.
Rejected tests::Shader constructor/destructor, unrelated GLCompilerWorker::compile,
and derived compile_shader overrides as matches for base methods. cc using-directive
resolves unqualified Shader to blender::gpu::Shader. Nested ParallelWork identity,
declaration constructor defaults and virtual/static specifiers checked; no templates.
Batch20 defined/mapped,0 real outside-inventory missing,0 source-declaration-only.
No duplicate transcription or independent preprocessor/log scope reclassification.
Cumulative120 =80 reviewed+1 prior link+20 unreviewed candidates+19 pure virtual.
Prior link GPU_shader.hh289 default-constant reference to cc496–499 remains separate.
Unreviewed candidates are not undefined. Definitions cc89/header21 unchanged.
Macro expansion/transitive headers and remaining cross-cc semantic scope unfinished;
old provenance/native ABI/synchronization/ownership/exception and independent blocker
247 retained. No fullRuntime count or compile/render/merge/push; std companions and
--unproved unchanged.

## Batch3 — baseline f8b7ed1

Twenty public matrix/array/input/specialization/cache-control declarations matched
current cc definitions and existing partial evidence; exact signatures/ranges in TSV.
No templates/same-name overloads; matrix decay preserves inner array extent, not
float**. Pointer-to-array declarations match exactly. Declaration default priority
High and AsyncSpecializationHandle alias/reference checked. Batch defined/mapped20,
real outside-inventory missing0, source-declaration-only0; no new transcription.
Cumulative120:60 reviewed matches+1 prior link+40 unreviewed candidates+19 pure.
Prior GPU_shader_get_default_constant_state link public289 to cc496–499 remains
separate with reference-return signature/evidence, not counted newly reviewed.
No global undefined count:40 unreviewed are not missing definitions. Existing cc89
and header21 (19 maps+2 source evidence) unchanged. Macros/transitive headers and
remaining cross-cc overload/namespace/template semantic review unfinished. Old
provenance/native ABI/synchronization/ownership/exception gaps and independent
partial/blocker247 unchanged. No fullRuntime total; no compile/render/merge/push;
std rti/rtc/rtg/rts --unproved unchanged.

## Batch2 — baseline d7a438f

Twenty query/float-int setter declarations at GPU_shader.hh:190–243 matched existing
current cc definitions and partial mapping paths, individually recorded in TSV.
Return types, namespace, parameter const/pointers/array decay checked. Parameter
location/length vs loc/len identifiers are not type differences. No templates or
same-name overloads in this group; float/int/vector setters are different names.
Batch classification: defined-and-partial-mapped20, true outside-inventory missing0,
source-declaration-only0, pure0, macro-candidate0. No duplicate transcription.

Cumulative120 explicit declarations:40 semantically matched +1 prior current-cc link
+60 unreviewed candidates +19 pure virtual. Prior link is GPU_shader.hh:289,
blender::GPU_shader_get_default_constant_state, const gpu::shader::SpecializationConstants
&(gpu::Shader *), to gpu/intern/gpu_shader.cc:496–499 and gpu_shader_constant_state.rt;
it is retained, not silently counted as a newly reviewed match. The60 unreviewed
are not undefined. Cumulative reviewed outside-inventory missing0 and source-only0
apply to these40 only, not the remaining candidates. Current cc/header definition
counts unchanged. Cross-cc namespace/overload/template candidates beyond this batch,
macro expansion and transitive headers remain unfinished. Native partial/ABI gaps,
old provenance/independent blockers retained; no fullRuntime total. No compile/render/
merge/push; std companion artifacts and --unproved unchanged.

Baseline8b601cf; fixed Blender SHA0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a.
GPL-2.0-or-later. Exact paths/signatures/ranges in gpu-shader-declaration-match.tsv.

Reviewed20 declarations from gpu/GPU_shader.hh:50–182, creation/async/compiler/
binding/name group. All20 map uniquely to existing gpu/intern/gpu_shader.cc bodies
and existing partial text evidence. No new definition or transcription added.
Classification for THIS batch: defined20; pure virtual0; no definition0; macro
candidate0. No templates or overload sets in this group. Declaration defaults
priority High and constants nullptr do not create extra overloads. Handle remains
the same int64_t alias. Array error output parameter decays identically. bind's
gpu::shader::SpecializationConstants and cc shader::SpecializationConstants resolve
to blender::gpu::shader via the source using-directive, not unrelated namespaces.
Parameter identifier differences do not affect identity; return and pointee const/
reference types checked. No method access/ownership/synchronization changes made.

Whole direct-header declaration ledger remains120:20 semantically matched this
batch;1 prior current-cc reference-return link not newly reviewed;80 unresolved
same-short-name candidate rows;19 pure virtual declarations, NOT missing methods.
The80 are unreviewed, not proven undefined. No global undefined count claimed.
Existing macro parser ERROR at private header286 and allocator expansion remains
outside semantic certification. Macro candidates are not additional members of
the120 explicit declaration ledger. Transitive header and cross-cc candidate
namespace/overload/template adjudication outside this20 remain unfinished.

Definitions unchanged: cc89 partial/0 missing; direct headers21 definitions,
19 partial mappings+2 source-only evidence/0 missing-text. Evidence clearing is
not native implementation; ABI/atomic/mutex/ownership/exception gaps retained.
Old source rows/provenance retained; previous SELF resolved8b601cf. Other independent
partial and dependency instance blocker/247 inputs unchanged. No fullRuntime total.
No compilation/render/generator/merge/push; std rti/rtc/rtg/rts --unproved unchanged.
