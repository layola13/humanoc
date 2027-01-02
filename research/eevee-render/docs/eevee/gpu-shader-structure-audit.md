# GPU shader structural audit

## Final four body mappings — baseline1c679c84

120 explicit declarations accounted:100 reviewed defined/mapped+1 prior link+19
pure.0 actual unmapped/pending/source-only. Four new other-cc body maps independent
of cc89/header21/log3/GLShader71/preprocessor105. No native implementation/fullRuntime
claim; macro/transitive/configuration audit and native ABI/ownership/resource/exception
gaps remain. Historical scopes/counts below retained.

## Base parser source-location batch — baseline6f75114d

Four complete real other-cc base parser methods newly partial, no duplicate GL/log/
preprocessor owner mapping.120 now96 reviewed mapped+4 actual missing+1 prior link+
19 pure; cc89/header21 unchanged. Remaining print_log/printf begin/end/immediate
identities and exact ranges in match documents. Macro/transitive native certification
unfinished; independent partial/blockers retained. Historical counts below retained.

## Final explicit-declaration candidate pass — baseline95259ea4

Final20:12 defined/mapped after5 new helpers,8 real other-cc missing-text,0 source-only.
120 =92 reviewed mapped+8 defined missing+1 prior link+19 pure;0 pending candidates.
Exact signatures/ranges in declaration TSV. This finishes candidate adjudication for
the explicit ledger, NOT macros/transitive headers/whole Runtime. Original cc89 and
direct-header21 unaffected; eight outside bodies remain untranscribed. New helpers
are independent partial text evidence, not native implementations. Existing log3/
preprocessor105 and dependency blocker scopes unchanged. Native gaps retained.

## Declaration semantic batch4 — baseline bd10c0c9

Twenty resource/base/Compiler declarations matched existing cc and partial maps;
unrelated tests and backend short-name candidates excluded by class/type identity.
120 cumulative80 reviewed+1 prior link+20 unreviewed+19 pure. Batch missing/source-only0.
No definition or transcription added; independent log/preprocessor remain unchanged.
Exact signatures and outstanding macro/transitive/cross-cc scope in match documents.

## Declaration semantic batch3 — baseline f8b7ed1

Twenty related public matrix/array/input/specialization/cache-control declarations
matched existing definitions/maps. Batch real outside missing/source-only0.
120 cumulative60 reviewed+1 prior reference link+40 unreviewed+19 pure. No method
transcription or definition count change. Exact type/range evidence in match TSV;
macro/transitive and remaining cross-cc semantic review unfinished. Historical
counts below retained; no native implementation certification or global total.

## Declaration semantic batch2 — baseline d7a438f

Twenty related query/setter declarations linked existing cc definitions and partial
maps; no outside-inventory missing/source-declaration-only among these20. Cumulative
120 =40 reviewed matches+1 explicit prior link+60 unreviewed candidates+19 pure.
Prior default-constant reference link and full signatures retained in match docs.
No definitions added or repeated. Macro/transitive and remaining cross-cc semantic
scope unfinished. Historical sections below retain earlier scoped counts.

## Declaration semantic reconciliation batch1 — baseline8b601cf

Twenty public creation/async/compiler/binding/name declarations now semantically
matched to current cc existing definitions; see gpu-shader-declaration-match.tsv/md.
Batch defined20/pure0/undefined0/macro0; no new definitions. Whole120 declaration
ledger:20 reviewed matches+1 prior link+80 unreviewed candidates+19 pure virtual.
Unreviewed candidates are not undefined methods. Definitions/mappings unchanged.
Other namespace/overload/template, macro expansion and transitive scopes unfinished.
Historical counts below retained, native implementation not certified.

## Final direct-header definition pass — baseline1f55123

All21 definition rows individually accounted for:19 partial method text mappings,
1 partial default-constructor source evidence,1 partial actual-empty-body source
evidence;0 missing-text. Do NOT report21 executable/method implementations.
Remaining copy constructor private header45 mapped; default constructor public475
and actual empty virtual private227 preserved in gpu-shader-header-default-evidence.md,
without empty Rattle functions. Full source scopes/ranges are in header TSV.
Declarations remain120 (101 non-pure/19 pure);100 candidate links and1 current-cc
reference-return link unchanged. No declarations counted as definitions.
cc remains89 partial mappings/0 missing. Header review covers explicit named bodies,
default definition and observed empty body in ONLY the two direct headers, with
manual structural corrections recorded previously. It does not validate every
existing transcription's executable semantics. Cross-cc candidate overload/namespace
adjudication, macro expansions and transitive headers remain unfinished. No global
Runtime count. Native copy/member defaults/virtual/atomic/mutex/ownership/unwind
ABI gaps unchanged. Independent partial/dependency blocker247 retained.

## Subsequent cache lifecycle batch — baseline671516e

Current direct headers21 definitions18 partial mappings3 missing-text. Four complete
StaticShaderCache<T> bodies562–565/567–579/581–593/595–598 mapped. Destructor only
asserts null; get repeats atomic reads and locked recheck before new T(forward args),
return borrowed dereference; release early return/recheck/delete/null; returned
lock_guard keeps mutex locked for caller guard lifetime. Native templates/ref/atomic/
RAII/unwind and ownership remain partial; no member defaults or cleanup invented.
Remaining: StaticShader default constructor475; PatchedShaderCreateInfo constructor
private header45; actual empty specialize_shader private header227. cc89/89/0 and
declarations120/19 pure unchanged. Cross-cc/macros/transitive header unfinished.
Historical counts/provenance below retained; independent blockers unchanged.

## Subsequent move/construction batch — baseline8e3cffa

Current direct-header scope:21 definitions/14 partial text mappings/7 missing-text.
cc89/89/0 and declarations120 (19 pure virtual) unchanged. Four full mappings cover
StaticShader move460–470, named constructor473, move constructor476–479, assignment
480–484. Native by-value string parameter is copied into info_name_; no defaults
invented. Separate this/other locks, short-circuit assertion, names swap, nested
shader and failed exchanges, handle swap and reverse lock destruction preserved.
Assignment returns borrowed *this. Native member defaults/atomics/RAII ownership
and exception ABI remain partial. No self-move protection absent from source added.
Remaining7: default constructor475; cache destructor562–565/get567–579/release581–593/
lock_guard595–598; PatchedShaderCreateInfo constructor45; real empty specialize_shader227.
Cross-cc, macros, transitive-header certification unfinished; no fullRuntime total.
Historical sections below retain their previous scoped counts and provenance.

## Subsequent inline-state batch — baseline dbc78da

The counts below describing the initial structural pass are historical. Current
direct-header counts are 21 definitions / 10 partial text mappings / 11 missing-text;
120 declarations (101 non-pure, 19 pure virtual) unchanged. Current cc remains
89/89/0; combined narrow explicit scope110/99/11, not a fullRuntime total.
Five StaticShader methods at GPU_shader.hh:486–492,495–516,518–521,523–543,547–552
are now mapped in gpu_static_shader_state.rt. operator= identity at480–484 corrected
from parser placeholder; old runtime ledger rows and commit sources preserved.
Atomic read order, short circuits, scoped locks, handle finalization/cancellation,
failed state and free-safe macro body retained. Native implementation remains absent.
The remaining11 exact identities/statuses are in gpu-shader-header-audit.tsv.
Default constructor and real empty virtual body remain missing-text, not fabricated
empty implementations. Cross-cc overload/qualified-name adjudication, macro expansion
certification and transitive-header scope remain unfinished as documented below.

Fixed upstream: `0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a`.
Baseline provenance: `3732a29`. GPL-2.0-or-later remains applicable.

## Completed structural scope

Unpreprocessed tree-sitter C++ parsing of the complete
`source/blender/gpu/intern/gpu_shader.cc` found 89 function_definition nodes,
no ERROR/missing nodes. All 89 start/end pairs match the existing inventory.
No additional explicit named function definition was found. Nested lambdas are
not independent methods. This independently checks structure, not correctness of
the existing 89 partial transcriptions or native execution.

Direct headers scanned in full: `gpu/GPU_shader.hh` and
`gpu/intern/gpu_shader_private.hh`. Exact signatures/ranges and cross-cc candidates
are recorded in `gpu-shader-header-audit.tsv`. Structural extraction was manually
corrected for the AsyncCompilation nested struct, reference-return declarator,
and source-empty specialize_shader body. Two parser ERROR nodes occur at private
header line 286, `MEM_CXX_CLASS_ALLOC_FUNCS("GPULogParser")`; see JSON evidence.

Header definitions: 21 = 19 ordinary bodies + 1 defaulted constructor + 1 actual
empty virtual default. Five new complete partial text mappings, 16 missing-text.
Do not count the real empty default as an executable implementation. Combined
explicit cc/direct-header scope: 110 definitions / 94 partial mappings / 16
missing-text. This is not a full GPU Runtime total.

Header function declarations: 120 = 101 non-pure + 19 pure virtual. One non-pure
reference-return declaration is explicitly linked to current cc:496–499; 100 have
same-short-name definition candidates across GPU cc files. Candidates are NOT
resolved signature/namespace links or evidence of mapping. Pure virtual methods
are declarations, not definitions. Each header declaration range is retained.

## Unfinished semantic and macro scope

Cross-cc candidate matching searched GPU .cc syntax trees, but full qualified-name,
overload and type-alias equivalence adjudication is unfinished. Parser errors in
those files are recorded, so this is not whole-GPU AST certification. Transitive
headers (create-info/interface/backend/worker/builtin and utilities) are outside
this direct-header pass. Preprocessor expansions, conditional configurations,
allocator macro generated methods and implicit constructors/destructors are not
enumerated as explicit definitions; no macro-expanded total is claimed.

The five new private-header mappings cover name_get:128–131, parent_set:133–136,
parent_get:138–141, AsyncCompilation::is_specialization:187–190, and
destruct_compilation_worker:213–216. Borrowed name/parent and unique worker reset
remain native ownership/layout/synchronization/unwind gaps.

Other independent partial scopes and dependency generated-instance blocker/247
input evidence remain unchanged. No compilation/rendering/generator/merge/push.
std .rti with .rtc/.rtg/.rts and --unproved constraints unchanged.
