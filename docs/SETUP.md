# SETUP

## 1. Install Godot

- Download **Godot 4.x (standard build)** from <https://godotengine.org/download>.
  - Windows/macOS/Linux desktop builds all work.
  - The Forward+ renderer needs a Vulkan-capable GPU (anything from the last
    decade). On very old hardware, open Project Settings → *Rendering →
    Renderer* and switch to **Compatibility**.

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

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Vulkan/GPU errors on launch | Switch renderer to Compatibility (see step 1). |
| No sound | Check pause-menu settings; volumes map to Godot buses Master/Music/SFX. |
| Save/Continue missing after playing in editor | The save writes on checkpoints and chapter changes — finish a chapter transition first. |
