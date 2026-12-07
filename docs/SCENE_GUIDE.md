# SCENE GUIDE

There is almost nothing to wire by hand in the editor — every scene is a
script-built world. This guide maps each chapter to its file and calls out
the tuning knobs you're most likely to touch.

Open any scene and press **F6** to run it standalone.

| Scene | File | What it is |
| --- | --- | --- |
| Main menu | `scenes/boot/boot.gd` | Title, New Journey / Continue / Settings |
| Night drive | `scenes/prologue/drive.gd` | On-rails cutscene; `CRASH_Z`, `DRIVE_SPEED`, radio lines in `_run()` |
| Crash aftermath | `scenes/prologue/aftermath.gd` | Black → wake-up → crawl out |
| Forest Limp | `scenes/chapter1/forest_limp.gd` | QTE loop in `_qte_loop()`; `HEAL_TARGET`, prayer cadence, abandonment beat |
| The Fork | `scenes/fork/the_fork.gd` | `PATHS` array — ids, signs, angles, lantern colors |
| Path 1 | `scenes/path1/path1_old_man.gd` | Devil encounter at z≈-78 with vessels, feathers, snares, and temptation dialogue; bell-guided church approach; replaceable hymn grows louder near church; Baal at z≈-122 tracks the player; conversation branches to question / head shake / prayer / leave / explicit worship covenant; non-covenant route (i.e. no `baal_covenant` flag) continues into the old-man temptation detour — a companion begs to walk with you as the forest darkens over z≈-200 to -262, the Woman of Light banishes him, then a noose/attic nightmare vision (`_old_man_temptation()` / `_noose_vision()`) that returns the player to the same spot before entering the empty Orthodox church |
| Lost ending | `scenes/path1/lost_ending.gd` | Covenant sigil plus rescue, divorce, family separation, declining health, mental hospital, and loneliness montage |
| Church aid ending | `scenes/path1/path1_old_man.gd` | Empty church → random prayer before Christ icon → abbot food/bandages/bed → telephone call for help |
| Path 2 | `scenes/path2/path2_babel.gd` | Town houses, tower tiers, helical ramp (`_ramp_between`), summit dialogue, glide |
| Path 3 | `scenes/path3/path3_monastery.gd` | Monastery geometry, icon shader (`_icon_material`), Psalm 50 verses |
| Ending | `scenes/ending/ending.gd` | Village approach, hospital room, denial dialogue, resolution |

## Common tweaks

- **QTE difficulty** — `QTEManager.run_qte(time_limit, any_key)` call sites
  (Chapter 1 controls the interval too).
- **Story flags** — set via `GameState.set_flag("name")`; branch on
  `get_flag("name")`. Persisted automatically.
- **Adding a chapter** — add an entry to `CHAPTERS` in `game_state.gd`,
  create `scenes/<folder>/<name>.tscn` (copy any existing one) plus its
  script extending `ChapterBase`.
- **Music per scene** — first line of most chapters:
  `AudioManager.play_music("wind", -10.0)`. Track names live in
  `ProceduralAudio.generate`.

## Sequencing pattern

```gdscript
var zone := make_trigger(Vector3(10, 4, 4), Vector3(0, 1, -40))
await zone.triggered

player.frozen = true
await DialogueSystem.start([
    {"speaker": "The Idol", "text": "..."},
])
var choice := await DialogueSystem.ask("Well?", ["Yes", "No"])
player.frozen = false
```

Triggers fire when the player's body enters them; interactables show "[E]"
when the camera ray hits them. Keep trigger boxes generous (8–12 wide) so
they can't be sidestepped.
