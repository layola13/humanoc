# GPUSecondaryContext selected source scope — baseline2b3e1897

Fixed SHA0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a; GPL-2.0-or-later.
Worker header GPU_worker.hh13 includes GPU_context.hh, which includes cstdint13/
cstdio14/GPU_platform.hh16. Selected class GPUSecondaryContext183–193 has0 inline
definitions and3 declarations188/189/192; linked to gpu_context.cc767–793. Selected
class data_185 uses GPUSecondaryContextData161–164 with explicit nullptr field defaults.
No generated-method macro in selected class; BLI_assert775/782/789 source only, not
expanded/certified. Header WITH_VULKAN_BACKEND77–84 lies outside selected scope.

Three selected method definitions structurally parsed with no syntax errors and
whole mapped:3 definitions3 partial0 missing-text. Exact signatures/ranges in TSV.
Constructor calls create and assigns; destructor non-main assert/discard GPU/release
GHOST/get system/assert/dispose; activation non-main assert/GHOST activate/GPU active
set. No status checking/recovery or alternate destroy helper invented. Native member
defaults and ownership/thread/TLS/GHOST/exception behavior remain dependencies.

Existing worker constructor/run only call this owner; no body maps found. Source
gpu_context.cc other classes/free functions and header DebugScopePipelineCreation
inline203–210 not audited here, not counted or modified. Whole context owner scope
and recursive headers remain unfinished. Worker6/Interface29/cc89/header21/120/profile5/
GLShader71/preprocessor105/log3 independent counts unchanged. No cross-owner body edits.
Native create helper/GHOST/queue/thread implementations and recursive macro/generated
data certification remain unreviewed. Existing generated-instance dependency blocker247
unchanged; no repeated unavailable-instance inventory. Prior SELF now2b3e1897; new3
SELF next batch. Old sources/other partial/native ABI synchronization ownership exception
gaps preserved. No fullRuntime total/compile/render/merge/push; std companions/--unproved unchanged.
