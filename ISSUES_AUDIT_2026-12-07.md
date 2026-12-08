# Enara.Godot — Audit & Improvement Plan (2026-12-07)

## Scope
Read-only audit of `Thenewchicken55/Enara.Godot` (Godot 4.7 narrative first-person game, GL Compatibility). Repo was in-progress/dirty during audit; no code changes made.

## Baseline / context
- Main scene flow present (content warning -> boot/menu -> prologue/chapters/ending) with autoload architecture (`GameState`, `SaveSystem`, `SceneRouter`, `DialogueSystem`, `QTEManager`, `AudioManager`, etc.).
- Real audio/model/texture assets exist in repo alongside procedural fallbacks (docs/README still partially describe fully procedural/no-download build).
- No project test harness (no GUT/GdUnit). Smoke workflow exists in working tree but was untracked.

## High risks
- [ ] **Screen-effects shader compile risk (`src/autoload/screen_effects.gd`)**: invalid Godot 4 `mat3(...)` constructor form can break screen-effects shader, disabling covenant grayscale and accessibility color modes. Fix constructor and add shader-load gate.
- [ ] **No committed automated test/validation gate**: smoke workflow should be committed/enabled; add headless scene-load/shader-error checks in CI.

## Medium issues
- [ ] **Story flag drift / choices not fully legible**: some Path 1 flags are set but never surfaced in ending/reflection (`bowed_to_idol`, `baal_marked_arm`, `prayed_before_icon`, `called_for_help`, etc.). Either surface meaningfully or remove dead flags.
- [ ] **Docs drift**: README/ROADMAP/SCENE_GUIDE partially stale vs actual drop-in asset pipeline and current Path 1 flow.
- [ ] **Export preset policy conflict**: `export_presets.cfg` is tracked but also ignored by `.gitignore`; decide one policy and sanitize.
- [ ] **Path 1 monolith** (`scenes/path1/path1_old_man.gd`) concentrates many story systems; split into helpers/sub-scenes for maintainability.

## Low issues / hygiene
- [ ] Verify scene transition failures are user-visible (currently logs/fades back).
- [ ] Validate save/settings schema more explicitly (type/range checks).
- [ ] Keep `.claude/` tooling curated if committed; avoid accidental commit of local clutter.

## Testing / CI
- [ ] Commit/enable smoke CI (`.github/workflows/godot-check.yml` or equivalent): Godot import + load key scenes headlessly + fail on script/shader errors.
- [ ] Add tiny headless GDScript checks for chapter ID resolution, save/load round-trip, settings defaults/migration.
- [ ] Add scripted playtest harness for representative path interactions (dialogue/QTE/trigger gates).

## UX / performance / accessibility
- [ ] Re-test color modes, grayscale, reduce-motion, subtitles, QTE assist after shader fix.
- [ ] Performance pass on low preset (dense forest/town scenes, particles/lights, first-run audio generation).
- [ ] Add clearer feedback on failed scene load/save errors.

## Similar repos / patterns to study
- Godot 4 first-person narrative/horror projects with autoload scene-router/dialogue patterns.
- Godot projects using GUT/GdUnit4 for headless smoke/regression tests.
- Godot CI templates that cache editor/templates and run `--headless --import` + scene smoke loads.

## Suggested agent skills/tooling
- `godot-headless-smoke-test` skill (import, scene load, shader-error grep).
- `godot-dialogue-qte-regression` skill (scripted input/playthrough assertions).
- `godot-release-export` skill (sanitized export presets, Linux/Windows/macOS artifacts).
- Repo-specific AGENTS/checklist: keep choices legible, no unlicensed assets, run smoke validation before commit.

## Implementation plan
1. Fix `screen_effects.gd` shader constructor and verify color modes/grayscale.
2. Commit smoke validation workflow/script; make it required in CI.
3. Reconcile README/ROADMAP/SCENE_GUIDE with real asset pipeline and Path 1 flow.
4. Surface or remove unused Path 1 story flags; add ending reflection where appropriate.
5. Refactor Path 1 into smaller scripts/scenes; add headless smoke checks for chapter transitions.
