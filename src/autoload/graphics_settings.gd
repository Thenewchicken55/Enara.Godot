extends Node
## Applies the "graphics_quality" setting (Low/Medium/High) to the viewport
## and hands out quality-scaled numbers that ForestBuilder uses while it
## procedurally builds each chapter's world.
##
## Autoloaded as `Graphics`. Call `apply(level)` whenever the setting changes;
## `apply(GameState.settings["graphics_quality"])` is also called on boot.

signal quality_changed(level: String)

const LEVELS := ["low", "medium", "high"]

var level := "high"


func apply(new_level: String) -> void:
	if not LEVELS.has(new_level):
		new_level = "high"
	level = new_level
	GameState.settings["graphics_quality"] = level

	var vp := get_viewport()
	if vp == null:
		return
	match level:
		"low":
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.85
			vp.positional_shadow_atlas_size = 1024
		"medium":
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 1.0
			vp.positional_shadow_atlas_size = 2048
		"high":
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_scale = 1.0
			vp.positional_shadow_atlas_size = 4096
	quality_changed.emit(level)


## Whether dynamic shadows should be enabled on lights this scene builds.
func shadows_enabled() -> bool:
	return level != "low"


## Scales particle/decoration counts so low-end settings stay light.
func density_scale() -> float:
	match level:
		"low":
			return 0.45
		"medium":
			return 0.75
		_:
			return 1.0


## Scales fog/glow richness a little between presets.
func glow_scale() -> float:
	return 0.6 if level == "low" else 1.0
