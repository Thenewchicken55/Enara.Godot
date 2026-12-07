# Enara

*Enara* is Arabic for **light** — enlightenment.

Enara is a first-person narrative game about falling and getting back up on
the spiritual journey to God. You start far from Him. A tribulation happens.
You return, and feel a little better — then forsake Him, and fall again.
The whole game is that rhythm, played out over one night in a forest that
does not want to let you through.

Built with **Godot 4** (Compatibility renderer, for broad low-end/older GPU
support). Every asset you see and hear is generated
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
  - **Path 1 — The Devil, Baal, and the Church**: before the church, a
    strangely unclothed old man appears, covered only by vessels, feathers,
    snares, and traps. He is the Devil, and he explains how each trap targets
    the head, ears, mouth, chest, hands, back, and feet. A short dialogue lets
    you ask about his craft, cross yourself, or ask why he is covered in
    traps; a blessing exposes him and he vanishes in smoke. Later, bells guide
    you through the forest toward a church, but a gold statue of Baal stops
    you. His head follows
    you as he offers an easy life. You can ask what he is, ask what he wants,
    shake your head, say the quick prayer, leave, or explicitly worship him.
    Worship means bowing down and entering a covenant; a wrong-shaped star
    sigil burns onto your arm and begins the **Covenant Ending** — rescue,
    marriage, divorce, children growing distant, declining health, a mental
    hospital, and a life of increasing loneliness. The promise is fulfilled,
    but peace never arrives. If you leave Baal alone, the hymns grow louder as
    you approach the church; opening its doors makes every voice stop. Inside
    is an empty Orthodox church, a central Icon of Christ, a random prayer,
    and an abbot who gives you food, bandages, and a place to rest before you
    call for help from a telephone.
  - **Path 2 — Tower of Babel**: a town that has forgotten God, hauling
    stones up a tower meant to storm Heaven, a king who speaks every tongue,
    and the wind that ends it.
  - **Path 3 — The Monastery**: angelic chanting drawing you to an empty
    church, one Icon, and Psalm 50 — because even the pious get harder
    tribulations.
- The non-covenant routes reach the church and eventually find help. The
  Covenant Ending is different: Baal rescues you, but the life he gives you
  slowly collapses into divorce, family separation, illness, institutional
  care, and loneliness. Both endings ask what it means to be saved — and what
  kind of salvation you actually accepted.

## Getting started

1. Install **Godot 4.x** from [godotengine.org](https://godotengine.org/download)
   (standard build; the project ships on the Compatibility renderer, so no
   Vulkan GPU is required).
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

The full story spine is implemented and playable end-to-end: the prologue
crash, QTE/prayer healing arc, the three tribulation paths, the Path 1 Devil
encounter, and the Baal encounter. Path 1 includes the church-bell approach, Baal's tracking head,
question/prayer/refusal choices, the explicit bowing covenant, the arm sigil,
the Covenant Ending's rescue-to-loneliness life montage, and the alternate
empty Orthodox church ending with hymns, random prayer, abbot aid, and a help
call. The church hymn has a drag-and-drop asset slot at
`assets/audio/church_hymn.ogg` (with `.wav` also supported); until a recording
is added, the game uses its procedural chant fallback. Visuals are
atmospheric silhouettes built from primitives; audio is synthesized. See
`docs/ROADMAP.md` for the polish and asset roadmap.

Every GDScript file carries `##` doc comments — hover any class or method in
the editor to see what it does.
