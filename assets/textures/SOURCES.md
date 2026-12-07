# Texture Sources

All textures below are sourced from **ambientCG.com**, which publishes every asset under the
**CC0 1.0 Universal (Public Domain)** license — free for any use, commercial or otherwise, with
no attribution required. Only the Color/Albedo map from each asset's PBR set was kept; normal,
roughness, displacement, ambient-occlusion, and preview/material files were discarded.

Each file was downloaded at 1K resolution (1024x1024) directly from ambientCG's public,
no-login-required download endpoint:
`https://ambientcg.com/get?file=<AssetID>_1K-PNG.zip`

| File | ambientCG Asset | Asset Page | License |
|---|---|---|---|
| `grass.png` | Ground037 | https://ambientcg.com/view?id=Ground037 | CC0 1.0 (Public Domain) |
| `dirt.png` | Ground054 | https://ambientcg.com/view?id=Ground054 | CC0 1.0 (Public Domain) |
| `bark.png` | Bark012 | https://ambientcg.com/view?id=Bark012 | CC0 1.0 (Public Domain) |
| `stone.png` | Rock058 | https://ambientcg.com/view?id=Rock058 | CC0 1.0 (Public Domain) |
| `dark_stone.png` | Rock035 | https://ambientcg.com/view?id=Rock035 | CC0 1.0 (Public Domain) |
| `wood.png` | Wood049 | https://ambientcg.com/view?id=Wood049 | CC0 1.0 (Public Domain) |
| `asphalt.png` | Asphalt033 | https://ambientcg.com/view?id=Asphalt033 | CC0 1.0 (Public Domain) |
| `snow.png` | Snow006 | https://ambientcg.com/view?id=Snow006 | CC0 1.0 (Public Domain) |

Author/publisher of all assets: **Lennart Demes**, via ambientCG (https://ambientcg.com), released
under CC0 per ambientCG's site-wide licensing terms (https://ambientcg.com/faq — "All assets are
licensed as CC0 (Public Domain)").

## Notes on selection

- `grass.png` (Ground037) was specifically chosen over a plain lawn-grass texture for its mossy,
  twig-strewn forest-floor look, which best matches the game's damp, near-black night forest —
  per the brief, exact brightness/color doesn't matter since it's tinted at runtime, only that it
  reads as real ground cover.
- `stone.png` (Rock058) is a light-to-mid gray rough rock face, suited to church/monastery walls.
- `dark_stone.png` (Rock035) is a dark slate-toned rough rock, suited to the idol base, cairns,
  and roofs.
- All eight are seamlessly tiling PBR scan textures (ambientCG materials are tileable by design),
  used at 1024x1024, well within the project's size budget.

## Added via the game-polish skill's fetch_texture.sh

| File | ambientCG Asset | Asset Page | License |
|---|---|---|---|
| `foliage.png` | Leaf001 | https://ambientcg.com/view?id=Leaf001 | CC0 1.0 (Public Domain) |

Used for tree canopies and bushes (`ProcMat.foliage()`), previously an
untextured flat color.
