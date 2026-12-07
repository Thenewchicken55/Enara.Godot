# ASSETS

The current build is deliberately self-contained: all geometry, materials,
particles, and audio are generated at runtime. This keeps iteration fast and
makes the narrative playable before an art team exists.

## Production asset targets

### Environment

- Dense nighttime forest kit: firs, broadleaf silhouettes, undergrowth, rocks,
  roots, fallen branches, mud and leaf decals.
- Small stone church: nave, bell tower, wooden doors, interior icons, candles,
  pews, altar, fog-lit windows.
- Wrecked car and roadside props: dashboard, glass, road signs, flares.
- Babel town: modular mud-brick houses, ramps, scaffolding, stone blocks,
  rope, dust, mountain rock.
- Hospital room: bed, fluorescent fixture, monitor, window, clinical props.

### Characters

- First-person arms/hands: injured limp, prayer pose, interaction, visible
  forearm for the covenant mark.
- Baal: imposing gold statue with a separate head/neck rig, animated eye glow,
  facial blend shapes, and a sigil material.
- Devil/old man: gaunt figure whose only covering is a burden of vessels,
  feathers, cords, snares, and traps; no ordinary clothing. Keep the design
  symbolic rather than graphic and make each body-area temptation readable in
  silhouette.
- The Light / Woman: luminous humanoid with cloth simulation and a soft halo.
- Old Man, king, slaves, beggar, thief, doctor: low-poly base models first,
  then facial animation and clothing variants.

### Audio

- Forest wind, distant wildlife, car engine, radio static, crash impacts,
  footsteps by surface, rope creak, crowd murmur, hospital ambience.
- Original music: distorted metal for the drive; restrained drones for the
  forest; Byzantine-inspired chant for the monastery (record respectfully).
- **Any sound, drop-in**: `AudioManager` checks
  `assets/audio/<name>.{ogg,mp3,wav}` for every sound it plays (`wind`,
  `drone`, `chant`, `church_hymn`, `bell`, `crash`, `rumble`, `whip`, `creak`,
  `footstep`, `heartbeat`, `metal`) and uses it automatically in place of the
  procedural fallback — no code changes needed. Music/ambience tracks loop
  automatically; one-shot SFX do not.
- Bell recordings with several pitches and distant/near variants.
- Orthodox church interior ambience, door, telephone receiver, and room tone.
- Voice actors for Baal, the Light, the Old Man, Woman, king, townsfolk, and
  doctor. Babel needs multilingual performers or careful native review.

## Licensing checklist

## Source note: Abba Makarios passage

The Devil encounter is adapted from the user-provided extract identified as
Hypothesis IX, section B.8, approximately pages 56–59 of Volume III. The game
uses an original condensation of the encounter and temptation categories;
consult the source edition and permissions before shipping quoted text or
commissioned voice lines.

Before adding an asset, record its source, license, author, and attribution in
this file or an adjacent `LICENSES.md`. Prefer CC0, CC-BY with attribution,
or assets commissioned specifically for Enara. Do not commit ripped game
assets or unlicensed recordings.

## Import conventions

- Textures: PNG/TGA, power-of-two dimensions, source files kept outside the
  repo if large.
- Audio: WAV for SFX and voice, OGG for music; normalize consistently and
  leave headroom for dialogue.
- Models: glTF/GLB; apply transforms before import; keep collision meshes
  separate and named `UCX_<mesh>` when appropriate.

## Drop-in texture convention

`ProcMat` checks `assets/textures/<name>.{png,jpg,jpeg,webp}` for a tiling
surface texture before falling back to a flat procedural color, applied
triplanar so any mesh (including the giant ground slab) tiles cleanly with no
UV setup required. Recognized names:

- `grass` — forest ground floor (blended with the procedural terrain noise)
- `dirt` / `dirt_path` — worn trail surface
- `bark` — tree trunks
- `foliage` — tree canopy / bushes
- `stone`, `dark_stone` — church, monastery, cairns, idol base
- `snow`, `asphalt`, `wood` — as named

All must be CC0 or public domain (or licensed for this project) — record the
source, author, and license below before committing the file.

## Drop-in model convention

`ForestBuilder.tree()`, `.rock()`, and `.bush()` each check a small pool of
real `.glb` models in `assets/models/` (`tree_pine_a/b.glb`,
`tree_broadleaf_a/b.glb`, `rock_a/b.glb`, `bush_a/b.glb`) before falling back
to their primitive-geometry version. A found model is recolored with this
project's own materials (discarding the source asset's own colors) and
auto-scaled from its bounding box — see `assets/models/SOURCES.md` for the
current set (Kenney's CC0 "Nature Kit") and exactly how the recoloring
works. Missing a file breaks nothing; that call just uses primitives again.
