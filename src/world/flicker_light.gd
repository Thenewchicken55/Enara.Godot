class_name FlickerLight
extends OmniLight3D
## Candle-style flickering omni light.

var base_energy := 1.0

var _seed_offset := randf() * 10.0


func _ready() -> void:
	base_energy = light_energy


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0 + _seed_offset
	light_energy = base_energy * (0.82 + 0.13 * sin(t * 11.0) * sin(t * 5.3) + 0.05 * sin(t * 23.0))
