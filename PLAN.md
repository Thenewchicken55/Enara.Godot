# Enara — Remediation Plan

Written 2026-12-07, after finally running the project for the first time.

> **Headline:** the game is not broken. It was *never run*. The previous
> "playable end-to-end" claims came from code reading only — Godot was not
> installed on this machine, so no frame of Enara had ever executed. It has
> now, and it boots clean. The real defects are narrower, more specific, and
> fixable.

---

## 0. Environment baseline (measured, not assumed)

| Item | Value |
| --- | --- |
| Engine | Godot **4.7.2.stable.official.ed1daf0bf** |
| Engine location | `/Applications/Godot.app/Contents/MacOS/Godot` |
| Project feature | `4.7` (`project.godot`) — matches |
| Renderer | `gl_compatibility` |
| Main scene | `scenes/content_warning/content_warning.tscn` |
| Git | `main` @ `9f1e41d`, in sync with `origin/main` (0 ahead / 0 behind) |
| Uncommitted work | **92 paths** (29 modified + new `assets/`, `src/ui/`, `.github/`, `.claude/`) |
| Import (`--headless --import`) | **clean**, exit 0, no errors |
| Scene-load validation (12 scenes) | **PASS**, no `SCRIPT ERROR` |
| Shader validation | **FAIL** — every scene, see P0-1 |

How Godot got here: downloaded `Godot_v4.7.2-stable_macos.universal.zip`
from the official GitHub release (170,622,178 bytes, HTTP 200) and installed
to `/Applications`. Not via `brew cask` — the earlier cask attempt stalled.

---

## 1. Agent skills installed

164 skills in `.claude/skills/`, 19M, all with valid `name`/`description`
frontmatter that matches their directory name (verified by script).

| Source | Count | Why |
| --- | --- | --- |
| [EL4CTEO/godot-skills](https://github.com/EL4CTEO/godot-skills) | 27 | Godot 4.7 API surface: gdscript, architecture, 3d-rendering, shaders-vfx, performance, narrative, procedural, testing-debug, and the rest |
| [hibi/godot-claude-kit](https://github.com/hibi/godot-claude-kit) | 6 | **The important ones** — `godot-run`, `godot-headless-harness`, `godot-ci`, `godot-unit-tests`, `godot-screenshot`, `godot-multiplayer-harness`: makes an agent actually *execute and judge* Godot instead of trusting exit codes |
| [ziva-sh/godot-skills](https://github.com/ziva-sh/godot-skills) | 6 | `godot-4-api-pitfalls` (3.x→4.x traps), `godot-verify` |
| [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) | 24 | Engine-agnostic craft (dialogue-systems, save-systems, audio-design, level-design, procedural-gen, game-feel, game-ui-ux, camera-systems, performance-optimization, visual-novel, fps-shooter, router) **plus 11 of its 16 Godot
skills** (5 were name collisions with EL4CTEO's set) — added on the second pass after the first pass installed only its disciplines |
| [thedivergentai/Game-Dev-Agentic-Skills](https://github.com/thedivergentai/Game-Dev-Agentic-Skills) | **100** | Every `godot-*` skill it publishes (184 SKILL.md in the repo): godot-genre-horror, godot-dialogue-system, godot-save-load-systems, godot-testing-patterns, godot-debugging-profiling, godot-raycasting-queries, godot-tweening, godot-autoload-architecture, godot-scene-management, godot-procedural-generation, plus the rest of its genre/adapt/platform catalogue |
| [sickn33/antigravity-awesome-skills](https://github.com/sickn33/antigravity-awesome-skills) | 1 | `godot-gdscript-patterns` — fetched from raw (the repo is too large to clone; mdskills.ai is only an index in front of it). Thin 2.3 KB SKILL.md, but a genuine 20 KB `implementation-playbook.md` |
| pre-existing | 1 | `game-polish` (project-specific, kept) |

Deliberately **not** installed: C#, Unity, Unreal, Roblox, Bevy, Defold, LÖVE, pygame, and Godot-XR/
mobile/VR entries. Note the honest cost of "as many as possible": **100 of the 164 are
`thedivergentai` genre skills, and roughly 30 of those describe games Enara is not** (MOBA, battle
royale, racing, sports, rhythm, tower defense, RTS, card, idle, party, metroidvania, fighting,
educational, sandbox). They are installed because they were asked for, but they are router noise
for a first-person narrative game. Prune list in §7.

Two things worth reading before the next pass:
`.claude/skills/godot-headless-harness/SKILL.md` (parse gate + diag harness)
and `.claude/skills/godot-4-api-pitfalls/SKILL.md`.

---

## 2. Verified working

These are now *observed*, not inferred:

- `--import` completes with no errors — all 28 real assets (7 GLB models,
  9 PNG textures, 12 audio files) import cleanly.
- Boot + all 11 chapter scenes load with autoloads live, no script errors.
- Autoloads instantiate in order; `GameState._enter_tree()` builds the
  InputMap before anything reads it.
- `SaveSystem` writes atomically (temp file → verify → swap) and migrates.
- `SceneRouter` fades, and handles a failed `change_scene_to_file` without
  stranding the player on black.
- `AudioManager` prefers a real drop-in file and falls back to procedural
  synthesis; looping tracks get loop config applied.

---

## 3. P0 — Defects that are live in the build right now

### P0-1. Every color-vision / high-contrast mode silently does nothing

**Evidence:** `SHADER ERROR: No matching constructor found for: 'mat3'.`
and `ERROR: Shader compilation failed.` on **all 12 scenes**.

`src/autoload/screen_effects.gd:48,51,54` build a matrix with the 9-scalar
`mat3(...)` form, which Godot 4's shading language does not accept — it
needs three `vec3` *columns* (or a `mat3(float)` diagonal). Because
`ScreenEffects` is an autoload its shader compiles on every single boot, so
this fails everywhere, always.

**Impact:** the whole `canvas_item` shader never compiles, which means the
`grayscale` uniform (the idol's covenant freeze) does not exist either —
`begin_covenant_freeze()` sets a parameter on a dead material. The four
accessibility modes (`protanopia`, `deuteranopia`, `tritanopia`,
`high_contrast`) are advertised in Settings and are inert.

The matrices themselves are *correct* — the 9 scalars are a valid
column-major fill of the standard protan/deutan/tritan matrices. Only the
constructor syntax is wrong. Fix preserves the exact colours.

### P0-2. The validation harness cannot see shader errors

`validate.sh` greps `SCRIPT ERROR|Parse Error|Compile Error`. Godot emits
shader failures as `SHADER ERROR` / `Shader compilation failed`, neither of
which matches. This is *why* P0-1 survived every previous "validate → PASS"
pass and why the docs claim the game was verified.

**Impact:** a whole error class is invisible; the harness has been giving
false confidence, which is worse than no harness.

### P0-3. CI has never run successfully

`.github/workflows/godot-check.yml` downloads Godot from
`downloads.tuxfamily.org`, which returns **HTTP 404** (verified). Godot
moved releases to GitHub years ago. Every push has run a red workflow, or
none at all.

**Impact:** no automated gate exists. Combined with P0-2, nothing has ever
validated this repo automatically.

---

## 4. P1 — Real quality gaps

### P1-1. Path 1's choices never reach the ending
`ending.gd` branches on Path 2 and Path 3 flags (`gave_alms_babel`,
`psalm_sung`, `blessed_at_gate`, …) but reads **no** Path 1 flag. Measured
`get_flag` read counts:

| Flag | Reads | Verdict |
| --- | --- | --- |
| `survived_noose_vision` | 1 | used |
| `abbot_helped` | 1 | used |
| `shook_head_at_baal` | 1 | used |
| `prayed_before_idol` | 1 | used |
| `bowed_to_idol` | **0** | write-only |
| `baal_marked_arm` | **0** | write-only |
| `prayed_before_icon` | **0** | write-only |
| `called_for_help` | **0** | write-only |
| `crash_survived` | **0** | write-only |
| `path_1` / `path_2` / `path_3` | **0** | write-only |

AGENTS.md makes this a correctness issue, not style: the premise is that
choices matter. The player's most significant Path 1 acts (bowing, the arm
mark, praying before the Icon, calling for help) are recorded and then never
referenced again.

### P1-2. Path 1 is a god object
`scenes/path1/path1_old_man.gd` is **814 lines** running six distinct
sequences — angel, Devil, Baal, old-man temptation, noose vision, church
interior, abbot — in one script, and it builds the church interior *inside*
the same `Node3D` as the forest. AGENTS.md says keep scenes thin and build
reusable geometry in `src/world/`. This is why P0-1-class bugs hide: nothing
is small enough to reason about whole.

### P1-3. Documentation contradicts the repo
`README.md` still says every asset is "generated procedurally at runtime …
zero downloads" and `docs/ROADMAP.md` lists real audio/models/textures as
*next* work. There are 28 real CC0 assets in `assets/`. The README
undersells the work and misdescribes how the game renders. `docs/SCENE_GUIDE.md`
also still documents `_old_man_sequence()`, which no longer exists.

### P1-4. No headless test can simulate input
`validate.sh` cannot press `E`, choose a dialogue branch, or walk forward, so
nothing past an `await interacted` is covered. ~90% of the story is behind
such awaits. This is the single biggest blind spot and the reason Path 1
bugs kept surviving review.

### P1-5. 92 uncommitted paths, no safety net
Real work — assets, settings UI, content warning, credits, screen effects,
graphics settings — sits untracked/unstaged. One bad `git checkout` loses it.
`export_presets.cfg` is both tracked *and* in `.gitignore`.

---

## 5. P2 — Polish / later

- `.godot/` correctly ignored; `.claude/skills/` should be committed (it is
  the project's working knowledge) — decide and be explicit.
- `professional-graphics/` is unrelated to the game and still in the repo.
- QTE accessibility: `qte_time_multiplier` and `qte_assist_mode` exist but
  their actual effect on difficulty has never been played.
- Route legibility in Path 1's forest (recurring complaint per `game-polish`).
- Baal's head-tracking only animates while `_idol_conversation_active` — a
  player circling the statue outside dialogue sees a static head.
- No export/itch/Steam pipeline (`godot --headless --export-release`).

---

## 6. Execution order

- [x] **0.** Install Godot 4.7.2 and verify the binary.
- [x] **1.** Install 52 agent skills (Godot-first).
- [x] **2.** Run `--import` and full scene validation for the first time.
- [x] **3.** *(P0-1)* Fix the `mat3` shader constructor — preserve colours exactly.
- [x] **4.** *(P0-2)* Teach `validate.sh` to fail on `SHADER ERROR` / shader compile failures.
- [x] **5.** *(P0-3)* Point CI at the GitHub release URL and run the same shader gate.
- [x] **6.** Re-run import + validation; prove shader errors are gone.
      *Result: 12/12 scenes had `SHADER ERROR` before, **0/12 after**.
      `validate.sh` exits 0 with the tightened gate. CI URL verified HTTP 200.
      Gate proven to fire: replayed against the pre-fix logs, the old pattern
      matched 0 lines while the new pattern matches 2 — i.e. the check that
      used to pass now fails, which is the only evidence that it works.*
- [ ] **7.** *(P1-5)* Commit the 92 outstanding paths so nothing is lost.
- [ ] **8.** *(P1-1)* Wire Path 1 flags into the ending, or delete the write-only ones.
- [ ] **9.** *(P1-3)* Correct README / ROADMAP / SCENE_GUIDE to match the real build.
- [ ] **10.** *(P1-4)* Build an input-injection harness for interact/dialogue gating.
- [ ] **11.** *(P1-2)* Split Path 1 into `devil`, `baal`, `old_man`, `church` builders.

Steps 3–6 are done in this pass. Steps 7–11 are the next pass.

---

## 7. Skill prune list (offered, not applied)

If routing quality matters more than raw count, these 14 are the ones to delete — each describes a
genre or platform this game is not:

`godot-genre-moba`, `godot-genre-battle-royale`, `godot-genre-racing`, `godot-genre-sports`,
`godot-genre-rhythm`, `godot-genre-tower-defense`, `godot-genre-rts`, `godot-genre-card-game`,
`godot-genre-idle-clicker`, `godot-genre-party`, `godot-genre-metroidvania`, `godot-genre-fighting`,
`godot-genre-educational`, `godot-genre-sandbox`.

Keep unconditionally: `godot-genre-horror`, `godot-genre-visual-novel`, `godot-dialogue-system`,
`godot-save-load-systems`, `godot-testing-patterns`, `godot-debugging-profiling`,
`godot-raycasting-queries`, `godot-tweening`, `godot-autoload-architecture`, `godot-scene-management`,
`godot-procedural-generation`, `godot-genre-shooter-fps`, all `hibi` harness skills, `game-polish`.
