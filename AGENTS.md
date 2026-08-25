# AGENTS.md

## Project identity

Enara is a first-person narrative game about falling and returning on a
spiritual journey. Preserve its contemplative tone and treat religious
references with care. Horror may be intense, but it should serve the story,
not become gratuitous spectacle.

## Technical conventions

- Use Godot 4.x and typed GDScript where practical.
- Keep scenes thin. Build reusable geometry, materials, and effects in
  `src/world/`; put chapter-specific story in `scenes/<chapter>/`.
- Add `##` documentation to every new class and every non-obvious public
  method.
- Use autoload APIs for cross-scene state, audio, dialogue, subtitles, and
  transitions. Do not create duplicate global managers.
- Story state must be represented by named `GameState` flags and checkpointed
  through `GameState.checkpoint()` or `go_to_chapter()`.
- Keep input actions in `GameState._setup_input_map()` unless editor-authored
  bindings become necessary.
- Do not commit generated `.godot/` data, exports, secrets, or unlicensed
  assets.

## Editing workflow

1. Read the relevant chapter and `docs/ARCHITECTURE.md` first.
2. Make the smallest change that addresses the request.
3. Run Godot headless validation when the Godot executable is available:
   `godot --headless --path . --editor --quit`.
4. Play the affected scene with F6 and check transitions, interaction prompts,
   dialogue, and save behavior.
5. Update `docs/ROADMAP.md`, `docs/SCENE_GUIDE.md`, or `docs/ASSETS.md` when
   behavior or production requirements change.

## Narrative guardrails

- Keep the player's choices legible; worship/covenant choices must be
  explicit, never hidden behind an accidental input.
- The Baal covenant ending should portray consequences and spiritual absence,
  not claim that illness or mental-health struggles are moral punishment.
- If adding self-harm imagery, include content notes and keep the camera away
  from instructional detail.
- Multilingual dialogue requires native-speaker review before voice recording.
