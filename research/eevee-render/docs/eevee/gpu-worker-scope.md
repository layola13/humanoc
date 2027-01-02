# GPUWorker source scope — baseline684e1e43

## Constructor batch — baselinea838dae6

Whole constructor13–25 mapped: callback_(callback) then queue init/assignment,
IndexRange loop, PerThread make_shared or nullptr, lambda [this,thread_context]
invoking run with shared_ptr, make_unique thread then append. Thread starts before
append. No initial queue value/guard/failure rollback invented. Member defaults,
index conversion, shared captures/releases and partial construction unwind remain
native dependencies. Previous5 mappings unchanged.

Complete cc reparsed without errors,6 exact signatures/ranges match TSV and6 mapping
paths exist: independent source6 definitions6 partial0 missing-text. This finishes
explicit source-text ledger, not native thread/queue implementation certification.
Direct GPU_worker.hh has0 inline definitions and6 declarations: constructor52,
destructor53,push_work55,cancel_work56,is_empty57,run60. Their signatures link to
these6 cc definitions (run shared_ptr parameter name only differs). Header fields/
enum/aliases remain data/types, not additional methods; recursive includes and
macro expansion not certified. Historical counts below retained.

Prior SELF nowa838dae6; new constructor SELF next batch. Other owners/independent
counts/old sources/dependency blocker247 unchanged. Native ABI/synchronization/
shared and unique ownership/destructor lifecycle/exception gaps remain. GPL/fixed
SHA unchanged. No fullRuntime claim/compile/render/merge/push; std companions and
--unproved unchanged.

Fixed SHA0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a; GPL-2.0-or-later.
Recursive edge gpu_shader_private.hh -> GPU_worker.hh -> gpu/intern/gpu_worker.cc.
GPU_worker.hh includes BLI_threads11/BLI_vector12/GPU_context13 and atomic15/
condition_variable16/functional17/memory18/mutex19/thread20. Header52–60 contains
six member declarations,0 explicit inline definitions,0 generating-method macros.
ContextType39–44 and WorkCallback24/WorkID25 are types, not method implementations.
Source includes GPU_worker.hh9, BLI_assert30 and UNUSED_VARS19 observed unexpanded.

Entire source structure parsed without errors:6 explicit definitions and exact
signatures/ranges in gpu-worker-audit.tsv.5 whole bodies27–66 now partial mapped;
1 missing-text constructor13–25 (callback initialization, queue init, per-thread
shared context conditional and lambda thread append). Lambda isn't an extra member
definition. No constructor initialization or worker state fabricated this batch.

Destructor preserves assert/nowait/wait_finish/join/free order. Push/cancel/empty
return native queue results. Run optionally activates shared context then pops until
nullptr and invokes callback, without invented deactivation/free. Native member
destruction and shared_ptr parameter release remain ownership dependencies.

Owner blender::gpu::GPUWorker, not ShaderCompiler. Existing compiler lifecycle/
async maps only call/create this owner, no duplicate body mappings found. Interface29,
cc89/header21/120 declaration/profile5/GLShader71/preprocessor105/log3 remain independent.
Native queue/thread/context implementations, recursive child headers and macro
expansion/generated certification unreviewed. Existing dependency generated-instance
blocker247 retained, no repeated unavailable-instance inventory. Native ABI/thread
join/blocking/synchronization/shared ownership/exception gaps remain partial. Old
provenance retained; prior SELF now684e1e43; new5 SELF next batch. No fullRuntime
count/compile/render/merge/push; std .rti/.rtc/.rtg/.rts --unproved unchanged.
