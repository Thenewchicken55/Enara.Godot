# SETUP

## 1. Install Godot

- Download **Godot 4.x (standard build)** from <https://godotengine.org/download>.
  - Windows/macOS/Linux desktop builds all work.
  - This project ships with `renderer/rendering_method` set to
    **Compatibility** (`project.godot`), so it runs without a Vulkan-capable
    GPU and targets low-end/older hardware by default. If you have a
    higher-end GPU and want nicer visuals (better post-processing, etc.), you
    can open Project Settings → *Rendering → Renderer* and switch to
    **Forward+**, but that isn't required and isn't how the project ships.

## 2. Open the project

1. Clone this repo.
2. Launch Godot → **Import** → select this folder's `project.godot`.
3. When the import finishes, press **F5** to run. If asked for a main scene,
   pick `scenes/boot/boot.tscn` (it is already configured).

## 3. First-run notes

- The first scene generates all audio streams procedurally; expect a short
  hitch while sounds synthesize. Later runs reuse cached data.
- Saves live at `user://enara_save.json`. Delete it (or use *New Journey*) to
  reset progress.
- Settings (volumes, sensitivity, fullscreen) persist inside the save file
  and are applied at boot by `boot.gd`.

## 4. Running scenes directly

You can F6 any chapter scene — autoloads provide all state, so chapters are
self-contained. Note that story flags from previous chapters won't be set,
which only matters for dialogue branches.

## Exporting

`export_presets.cfg` is intentionally **not** committed (see `.gitignore`) —
export presets can embed machine-specific paths and, for signed/encrypted
builds, private keys, so each developer or CI environment generates its own.

1. In the Godot editor, open **Project > Export...** and add an export
   preset (e.g. **Linux**), pointing `export_path` at a build output
   directory such as `build/linux/Enara.x86_64`. This writes a local
   `export_presets.cfg` that stays untracked.
2. Make sure the matching export templates for this project's Godot version
   (`config/features` in `project.godot` — currently `4.7`) are installed via
   **Editor > Manage Export Templates**.
3. To export from the command line once a preset exists (used for local
   builds and by CI), run headless:

   ```sh
   godot --headless --path . --export-release "Linux" build/linux/Enara.x86_64
   ```

   Swap `--export-release` for `--export-debug` for a debug build, and
   swap the preset name for whichever preset(s) you configured.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Vulkan/GPU errors on launch | The project already ships on Compatibility (see step 1); if you switched to Forward+ yourself and hit GPU errors, switch back to Compatibility in Project Settings → Rendering → Renderer. |
| No sound | Check pause-menu settings; volumes map to Godot buses Master/Music/SFX. |
| Save/Continue missing after playing in editor | The save writes on checkpoints and chapter changes — finish a chapter transition first. |
