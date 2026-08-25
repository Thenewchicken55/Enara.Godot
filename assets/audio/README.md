# Audio asset slots

Drop the church hymn recording into this folder using the exact filename:

- `church_hymn.ogg` (preferred for music)
- `church_hymn.wav` (also supported)

The Path 1 church will automatically use the file when the audio resource
hook is wired in `AudioManager`. Until then, the project uses the procedural
chant fallback, so development does not depend on the recording existing.

Keep recordings licensed for this project and document their source in
`docs/ASSETS.md`.
