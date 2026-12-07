---
name: game-polish
description: Iteratively make the Enara Godot game more professional, bug-free, and realistic — validate every change headlessly, source and integrate real CC0 art/audio assets, and apply this project's specific art-direction and compatibility conventions. Use whenever asked to polish, professionalize, fix bugs in, add assets to, or improve the realism/quality of this game.
---

# Enara game-polish

This skill is the accumulated process from actually doing this work on Enara —
a Godot 4.7 first-person narrative game built **entirely procedurally at
runtime** (no imported 3D models; everything is primitive meshes assembled in
GDScript). Every past "make it better" pass found real, previously-invisible
bugs this way. Don't skip the validation step to save time — it's the reason
those bugs got caught before the player did.

## Do this in order, every time

1. **Understand before touching.** Read `docs/ARCHITECTURE.md`,
   `docs/ASSETS.md`, and the specific chapter script(s) in `scenes/*/*.gd`
   involved. All chapters extend `src/systems/chapter_base.gd`; all visuals
   go through `src/world/forest_builder.gd` (geometry) and
   `src/world/procedural_materials.gd` (`ProcMat`, materials/shaders).
2. **Make the change.**
3. **Validate immediately — before moving on, not at the end of a big batch:**
   ```
   bash .claude/skills/game-polish/scripts/validate.sh
   ```
   This imports new assets, boots the game, and loads every chapter scene
   directly (with real autoloads, the way the game is actually played) for
   ~2.5s each, failing on any `SCRIPT ERROR` / `Parse Error` / `Compile
   Error`. It catches `_ready()`/`_build_world()`-time bugs: wrong
   `tween_property()` arguments, GDScript type-inference crashes (`:=` on an
   untyped-array loop variable or a `Variant`-returning call — this class of
   bug has broken this project's autoloads more than once), null/freed-node
   references, malformed shaders.
4. **For anything gated behind time rather than input** (a cutscene beat, a
   QTE loop, a scene's ending sequence — anything behind `await wait(N)` for
   more than a couple seconds), run a longer targeted check:
   ```
   bash .claude/skills/game-polish/scripts/deep_check.sh res://scenes/prologue/drive.tscn 1000
   ```
5. **Know the blind spot(s).** `validate.sh`/`deep_check.sh` only catch things
   that throw a `SCRIPT ERROR`. They are **blind to silent logic/math bugs**
   that run without error but do the wrong thing — a car facing 180° away
   from its direction of travel produces zero errors and looks completely
   fine in a headless log. There is no substitute for either the user
   actually playing it, or you reasoning very carefully through the math by
   hand (see the yaw gotcha below) and double-checking direction/sign
   conventions against a known-working reference rather than assuming a
   copied formula transfers correctly to a new context.

   Also: nothing here simulates player input. A bug that only appears after
   an interact/dialogue-choice — like the stale `church.queue_free()`
   reference in `path1_old_man.gd` that got missed by quick checks and only
   surfaced on a fresh read-only review — needs either a manual playthrough
   or a purpose-written input-injection test. When
   asked to do a deep pass, spend some of it specifically re-reading
   `_process()` methods and anything that stores a node reference across an
   `await`, looking for a `!= null` check that should be `is_instance_valid()`.
6. **If you changed dialogue/choices**, check whether the flag being set
   (`GameState.set_flag(...)`) is ever read back with `GameState.get_flag(...)`
   anywhere. A choice that's recorded but never referenced again is a real
   quality gap here, not just style — this project's whole premise is that
   choices matter across three branching paths.

### Gotcha: the `atan2(dir.x, dir.z)` facing convention is backwards

`NPC._face()` sets `rotation.y = atan2(dir.x, dir.z)` to face a movement
direction `dir`. This formula actually points the node's local -Z (Godot's
"forward") at **`-dir`, not `dir`** — it's off by 180°. It was invisible on
`NPC` for years because NPCs are built from a radially-symmetric cylinder
body and sphere head with no front/back detail, so "facing backwards" looks
identical to facing forwards. The instant this same formula got reused for
`scenes/prologue/drive.gd`'s road-following camera rig (which has headlights
and a windshield — a very visible "front"), it produced a car that visibly
drove backwards down the road. **The correct formula is
`atan2(-dir.x, -dir.z)`.** If you ever add facing/orientation logic to
anything with a visible front (a vehicle, a directional light, a camera
rig), do not copy `NPC._face()`'s sign convention without independently
verifying it — derive it or test it against a known landmark, since this
class of bug produces no script error and is only obvious once something
non-symmetric is looking the wrong way.

## What "professional / realistic" means for THIS project specifically

Don't reach for generic AAA/photorealistic advice — it doesn't fit a
procedurally-built low-poly night game and most of it isn't achievable
without an art pipeline this project doesn't have. Instead:

- **Bugs first, always.** A beautiful scene that throws a script error the
  moment a player interacts with it is not professional. Run validate.sh.
- **Route legibility.** This project's #1 recurring player complaint has been
  "I don't know where to go." A forest with trees scattered loosely around a
  differently-colored strip of ground is not enough — commit to it: tight
  tree corridors (`ForestBuilder.scatter_trees`'s `corridor` argument should
  leave only 3–4.5m of clear ground beyond the walkable width, not 6–9m),
  visible curbs (`ForestBuilder.trail_curbs`), and lit markers along the
  route (`ForestBuilder.trail_markers`) that read through fog regardless of
  ground texture. Apply the same instinct to any new area: is it obvious
  where to walk?
- **Real assets over synthesis, where it's easy.** `AudioManager` and
  `ProcMat` both already have a drop-in convention — `assets/audio/<name>.
  {ogg,mp3,wav}` and `assets/textures/<name>.{png,jpg,jpeg,webp}` — checked
  automatically before falling back to procedural generation. See "Sourcing
  real assets" below. Don't touch the loader code; just add correctly-named
  files.
- **Motivate every effect.** A crash needs something visible to hit, not
  just camera shake. A swerve needs actual lateral movement, not just a yaw
  wiggle. A "glowing" character needs an actual light + halo, not just an
  emissive material. When asked to make something feel more real, ask what
  physical thing is missing that would make the current effect make sense.
- **GL Compatibility renderer constraints.** `project.godot` pins
  `renderer/rendering_method` to `gl_compatibility` deliberately — it's what
  actually runs on the developer's hardware and is the most portable choice
  across platforms. This means: **no SSAO** (guard any `ssao_enabled` behind
  `RenderingServer.get_current_rendering_method() != "gl_compatibility"`),
  **no automatic screen-texture reads** — a canvas/spatial shader using
  `hint_screen_texture` needs an explicit `BackBufferCopy` node ahead of it
  in the tree (see `src/autoload/screen_effects.gd` for the pattern), and no
  SDFGI/volumetric fog. Reach for `Environment.fog_height`/
  `fog_height_density` (ground-hugging mist), a custom `shader_type sky;`
  Sky resource, and per-fragment noise (`fbm`) in `ShaderMaterial`s instead —
  all of which work fine under Compatibility and are cheap.
- **Ambient light source.** Keep `Environment.ambient_light_source` on
  `AMBIENT_SOURCE_COLOR` with an explicit color. Switching it to
  `AMBIENT_SOURCE_SKY` to match a custom sky shader has already caused a
  visible lighting regression once (surfaces picking up a wrong tint from
  the sky's own color balance) — the sky shader is for the background only.
- **First-person voice for player-character lines.** When a beat is the
  player character's own thought/reaction (not narration), write it as a
  first-person line in quotes via `say()`/`say_wait()`, or as a `{"speaker":
  "You", ...}` line through `DialogueSystem`, not third-person narration.

## Sourcing real assets

**Textures** (fully automated): `ambientCG.com` publishes everything as CC0
with a stable public API and predictable download URLs — no login, no manual
license-checking needed since the whole site is CC0 by policy.
```
bash .claude/skills/game-polish/scripts/fetch_texture.sh "<search terms>" <output-name>
```
This searches, downloads the top match's 1K color map, installs it as
`assets/textures/<output-name>.png`, and logs the source in
`assets/textures/SOURCES.md`. Re-run `validate.sh`'s import step (or just
`validate.sh` itself) afterward so Godot generates the `.import` file before
the texture is usable. Keep names matching what `ProcMat.textured()` and the
custom terrain shaders look for (`grass`, `dirt`/`dirt_path`, `bark`,
`stone`, `dark_stone`, `wood`, `asphalt`, `snow` — see `docs/ASSETS.md` for
the full list); use a new name for anything not in that list and wire it up
in `procedural_materials.gd` the same way the existing ones are.

**Audio** (manual, but repeatable): no equally clean API exists for CC0
audio. In order of reliability:
1. **Kenney.nl** — CC0, no login, direct zip downloads (`impact-sounds`,
   `rpg-audio`, `ambience` packs cover most one-shot SFX needs).
2. **OpenGameArt.org** — filter to the CC0 license specifically; best source
   for longer ambience/chant/drone loops.
3. **Pixabay** (pixabay.com/sound-effects) — Pixabay License (free,
   commercial-safe, no attribution required), direct downloads.
Skip Freesound.org unless you find a file servable without an account —
downloads normally require auth this environment doesn't have.

For each file: verify it's genuinely CC0/public-domain/Pixabay-License on
the source page (never guess), download with `curl -sL -o <path> "<url>"`,
verify it's real audio with `file <path>` (not an HTML error page), save it
as `assets/audio/<name>.{ogg,mp3,wav}` matching a name `AudioManager`
already plays (`wind`, `drone`, `chant`, `church_hymn`, `bell`, `crash`,
`rumble`, `whip`, `creak`, `footstep`, `heartbeat`, `metal`, `screech`) or a
new one you've wired into `ProceduralAudio.generate()`'s fallback, and log
it in `assets/audio/SOURCES.md` (source URL, author, exact license). Loop
tracks should be genuinely long/seamless — a short obviously-looping clip is
worse than the procedural fallback it replaces.

If you can't confidently verify a license, don't include the file. Leave
that sound/texture on its procedural fallback instead — licensing
correctness matters more than completeness for a project the user will
actually ship.

## Definition of done for one polish pass

- [ ] `validate.sh` passes clean.
- [ ] Any newly time-gated behavior spot-checked with `deep_check.sh`.
- [ ] Any new asset is CC0/equivalent and logged in the relevant `SOURCES.md`.
- [ ] Any new story flag set is actually read somewhere, or there's a clear
      reason it's write-only (e.g. it's purely for save-file bookkeeping).
- [ ] `git status` reviewed — no stray temp/test files left behind (this
      skill's own test scripts write to `/tmp`, not the repo).
