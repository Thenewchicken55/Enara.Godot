# Enara

*Enara* is Arabic for **light** — enlightenment.

Enara is a first-person narrative game about falling and getting back up on
the spiritual journey to God. You start far from Him. A tribulation happens.
You return, and feel a little better — then forsake Him, and fall again.
The whole game is that rhythm, played out over one night in a forest that
does not want to let you through.

Built with **Godot 4** (Forward+). Every asset you see and hear is generated
procedurally at runtime — geometry, materials, even the music — so the repo is
fully playable out of the box with zero downloads.

## The journey (spoiler-light)

- A late-night drive through the hills. Metal on the radio. A sign for camp.
- The crash is unpreventable. Injured, you limp through the forest looking
  for help — and every few steps a quick-time event appears. Hit it in time
  and you whisper the Jesus Prayer:
  *"Lord Jesus Christ, Son of God, have mercy on me, a sinner."*
- The prayers heal you... and then you stop needing them.
- At a fork in the trail, three tribulations:
  - **Path 1 — The Old Man**: an angel's warning, a golden idol offering an
    easy life for one small bow, a shivering companion as the world darkens,
    and what you were *really* doing all along.
  - **Path 2 — Tower of Babel**: a town that has forgotten God, hauling
    stones up a tower meant to storm Heaven, a king who speaks every tongue,
    and the wind that ends it.
  - **Path 3 — The Monastery**: angelic chanting drawing you to an empty
    church, one Icon, and Psalm 50 — because even the pious get harder
    tribulations.
- One ending. Help is found. It insists none of it was real.

## Getting started

1. Install **Godot 4.x** from [godotengine.org](https://godotengine.org/download)
   (standard build; Forward+ needs Vulkan).
2. Open Godot → **Import** → select this folder's `project.godot`.
3. Press **F5** (Run Project).

First run generates all audio streams, so the first scene may hitch briefly.

### Controls

| Input | Action |
| --- | --- |
| `W A S D` / arrows | Move |
| Mouse | Look |
| `E` | Interact / advance dialogue |
| `Space` | Advance dialogue · hold to fast-forward cutscenes |
| `Esc` | Pause menu (save, settings, quit) |
| On-screen key | Quick-time events |

## Documentation

Read in this order:

1. `docs/SETUP.md` — install Godot, open the project, troubleshooting.
2. `docs/ARCHITECTURE.md` — how the code is organized and why everything is procedural.
3. `docs/ROADMAP.md` — what's done, what's next.
4. `docs/SCENE_GUIDE.md` — where each chapter lives and how to tweak it.
5. `docs/ASSETS.md` — real art/audio/voice assets worth adding later.
6. `AGENTS.md` — conventions for AI assistants (and humans) editing this repo.

## Current status

The full story spine is implemented and playable end-to-end: prologue crash,
the QTE/prayer healing arc, all three tribulation paths (including the idol's
lost ending), and the hospital resolution. Visuals are atmospheric silhouettes
built from primitives; audio is synthesized. See `docs/ROADMAP.md` for the
polish and asset roadmap.

Every GDScript file carries `##` doc comments — hover any class or method in
the editor to see what it does.
