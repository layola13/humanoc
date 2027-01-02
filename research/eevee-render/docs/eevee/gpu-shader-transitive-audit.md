# GPU shader include/macro subsection — baseline41c72a7d

Fixed SHA0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a; GPL-2.0-or-later.
Exact direct include/conditional/macro lines are in gpu-shader-include-macro-audit.tsv.

Current cc direct includes at9–32: BLI_colorspace/math_matrix_c/math_matrix_types/
string; BKE_global; CLG_log; GPU_capabilities/debug/matrix/platform; shader_tool/
processor; gpu_backend/context_private/profile_report/create_info/create_info_private/
dependency_private/metadata_private/shader_private. Standard filesystem/string34–35.
Public GPU_shader.hh includes atomic/mutex/optional13–15, BLI_span/string_ref/
utility_mixins/vector17–20, GPU_common_types/shader_builtin23–24. Private header
includes BLI_map/span/string_ref11–13, GPU_shader/worker/create_info/interface15–18,
deque/string20–21. Profile header11–20 includes BLI_map/mutex/string_ref, fmt/format,
fstream/iostream/mutex/sstream/thread. These exact edges are observed, not a claim
that all recursive targets or generated definitions have been certified.

Selected ProfileReport header is directly included by cc27 and is a new include
scope beyond previous two-header scope. Five explicit inline methods30–36/38–42/
45–49/51–77/79–93 structurally checked and whole mapped,5 partial/0 missing-text.
Owner blender::gpu::ProfileReport; no same-body mapping previously found (compiler
only invokes ProfileReport). Stream constructor/destructor, singleton reference,
locked Map/thread hash and two trace format methods preserve source order. No
open-error check or name JSON escaping invented. See gpu-profile-report-audit.tsv.
No conditional body/method macro exists in this selected header.

Current cc __APPLE__282, GPU_SHADER_PRINTF_ENABLE422, NDEBUG435 condition sites
remain unexpanded source evidence. Direct header GPU_SHADER_FREE_SAFE437–443 is
observed body (already preserved in StaticShader destructor), not counted an extra
method. Private MEM_CXX_CLASS_ALLOC_FUNCS286 remains macro candidate/parser error;
allocator expansion outputs not assumed. datatoc declaration cc39 is generated-data
declaration, not implementation; concrete generated-data certification remains outside
this pass. Source inventory records all other macro/include lines exactly.

Completed prior independent scopes: cc89 partial/0 text missing, two direct headers
21 definitions19 maps+2 source-only/0 text missing,120 declarations100 reviewed maps+
1 prior link+19 pure. Selected additional header5 partial/0 missing independently.
Do not aggregate this into fullRuntime completion. GLShader71/preprocessor105/log3,
dependency blocked247 and other owners unchanged. Recursive create-info/interface/
worker/backend/BLI/processor/generated headers and macro configuration/expansion
semantic certification remain unreviewed. Native stream/Map/static/mutex/layout/
ownership/exception ABI gaps retained. No compile/render/generator/merge/push;
std .rti/.rtc/.rtg/.rts --unproved unchanged.
