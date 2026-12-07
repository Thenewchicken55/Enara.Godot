# Model sources

All models below are from **Kenney's "Nature Kit"** (kenney.nl/assets/nature-kit),
licensed **CC0 1.0 (Public Domain)** — free for any use, no attribution
required. Downloaded as the kit's GLTF-format export; only the `.glb` files
listed below were kept (the kit contains hundreds of unrelated pieces —
cliffs, hexagon tiles, palm trees, etc. — not copied into this project).

| File | Source file in kit | Used by |
|---|---|---|
| `tree_pine_a.glb` | `tree_pineTallA.glb` | `ForestBuilder.tree()` |
| `tree_pine_b.glb` | `tree_pineTallC.glb` | `ForestBuilder.tree()` |
| `tree_broadleaf_a.glb` | `tree_default_dark.glb` | `ForestBuilder.tree()` |
| `tree_broadleaf_b.glb` | `tree_thin_dark.glb` | `ForestBuilder.tree()` |
| `rock_a.glb` | `rock_largeA.glb` | `ForestBuilder.rock()` |
| `rock_b.glb` | `rock_largeC.glb` | `ForestBuilder.rock()` |
| `bush_a.glb` | `plant_bushDetailed.glb` | `ForestBuilder.bush()` |
| `bush_b.glb` | `plant_bush.glb` | `ForestBuilder.bush()` |

## Important: these are recolored, not used as-authored

The kit's own materials (bright/stylized colors meant for a colorful
low-poly game) are intentionally discarded at load time —
`ForestBuilder._load_recolored_model()` overwrites every mesh surface's
material with this project's own dark palette (`ProcMat.bark()`,
`ProcMat.foliage()`, `ProcMat.dark_stone()` — which themselves pick up the
real bark/foliage/stone photo textures already sourced into
`assets/textures/`, see that folder's `SOURCES.md`), so the geometry reads
as "real tree/rock shape" while staying visually consistent with the rest of
Enara's near-black, fog-heavy night art direction. If you replace or add a
model, make sure a call site passes an appropriate palette rather than
using the model's original colors directly.

Each model is also auto-scaled to a target real-world height based on its
own bounding box (`ForestBuilder._place_model()`), since Kenney's kit isn't
built at one single consistent scale across pieces.

If a listed `.glb` file is ever missing, the corresponding `ForestBuilder`
function transparently falls back to its original primitive-geometry
version (a cone-stack tree, a sphere rock, a foliage-puff bush) — nothing
breaks, it just looks less detailed.
