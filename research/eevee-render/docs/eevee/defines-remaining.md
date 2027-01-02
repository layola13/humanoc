# Defines remaining source items

SPDX-License-Identifier: GPL-2.0-or-later
Blender SHA: 0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a
Source: source/blender/draw/engines/eevee/eevee_defines.hh
Classification is preprocessor visibility, not implementation workload. No GPU_SHADER-only condition exists.

- 78-78 `SHADOW_TILEMAP_RES`; 未启用; #if 0 inactive
```cpp
[[maybe_unused]] static constexpr int SHADOW_TILEMAP_RES = 4;
```
- 79-79 `SHADOW_TILEMAP_LOD`; 未启用; #if 0 inactive
```cpp
[[maybe_unused]] static constexpr int SHADOW_TILEMAP_LOD = 2; /* LOG2(SHADOW_TILEMAP_RES) */
```
- 105-105 `SHADOW_PAGE_CLEAR_GROUP_SIZE`; 未启用; #if 0 inactive
```cpp
[[maybe_unused]] static constexpr int SHADOW_PAGE_CLEAR_GROUP_SIZE= 8;
```
- 106-106 `SHADOW_PAGE_RES`; 未启用; #if 0 inactive
```cpp
[[maybe_unused]] static constexpr int SHADOW_PAGE_RES= 8;
```
- 107-107 `SHADOW_PAGE_LOD`; 未启用; #if 0 inactive
```cpp
[[maybe_unused]] static constexpr int SHADOW_PAGE_LOD= 3; /* LOG2(SHADOW_PAGE_RES) */
```