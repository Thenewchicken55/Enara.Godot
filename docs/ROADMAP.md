# ROADMAP

## Done (this build)

- [x] Godot 4 project scaffold: autoloads, input map, Compatibility renderer
- [x] First-person controller with injury limp, footsteps, stumble, glide
- [x] Procedural audio engine (wind, chant, metal riff, bell, heartbeat, …)
- [x] Dialogue system with typewriter text + branching choices
- [x] QTE manager (target-key and any-key prompts)
- [x] Subtitles, pause menu, settings, save/load (JSON)
- [x] Scene router with fade transitions + cutscene fast-forward
- [x] Prologue: drive cutscene, deer, crash; wake-up in the wreck
- [x] Chapter 1: Forest Limp — QTE → Jesus Prayer → healing → forsaking beat
- [x] The Fork — three-path choice with lanterns and signs
- [x] Path 1: bell-guided church approach · Baal statue with tracking head ·
      questions / head shake / prayer / leave / explicit worship covenant ·
      arm sigil · consequence montage ending · non-covenant route also meets
      an old-man temptation walk (world darkens, Woman of Light rescue) and a
      noose/attic nightmare vision between the idol and the church
- [x] Path 2: Babel town (beggar, thief) · helical tower ascent · multilingual
      king · punishment babble · glide descent
- [x] Path 3: chant-guided approach · empty church · Icon of Christ (mosaic
      shader) · Psalm 50 with mid-psalm tribulation
- [x] Endings: hospital denial dialogue (branching) + resolution; lost ending

## Next (polish)

1. **Playtest pass** — pacing of QTE intervals, walk distances, ramp slopes,
   Baal's conversation loop, and church-door interaction.
2. Replace procedural audio with real recordings (see `docs/ASSETS.md`).
3. Real environment art: textured terrain, tree/rock models, skybox stars.
4. Character models for NPCs (the idol deserves sculpting).
5. Voice acting — especially the multilingual King of Babel lines.
6. Localization-ready subtitle system (externalize story strings).

## Later / ideas

- Path-specific return beats that reference your earlier choices at the ending.
- A "second fall" epilogue loop mirroring the theme.
- Gamepad support (input map is code-generated — add joypad events there).
- Steam/itch build pipeline (`godot --headless --export-release`).
