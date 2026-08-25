class_name ChapterBase
extends Node3D
## Shared helpers for every playable chapter.
##
## Chapters extend this, build their world in _build_world(), then run their
## story beats in an async `_run()` started from _ready().

var player: FirstPersonPlayer


## Spawns the player at a position facing `yaw_degrees` (-Z forward at 0).
func spawn_player(pos: Vector3, yaw_degrees := 0.0, limp := 0.0) -> FirstPersonPlayer:
	player = FirstPersonPlayer.new()
	add_child(player)
	player.global_position = pos
	player.rotation.y = deg_to_rad(yaw_degrees)
	player.limp_amount = limp
	return player


## Awaitable scaled wait — respects cutscene fast-forward.
func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Fire-and-forget subtitle.
func say(text: String, duration := 3.5) -> void:
	Subtitles.show_line(text, duration)


## Subtitle that awaits its own display duration.
func say_wait(text: String, duration := 3.5) -> void:
	Subtitles.show_line(text, duration)
	await get_tree().create_timer(duration).timeout


## Records progress and persists it immediately.
func checkpoint(chapter_id: String) -> void:
	GameState.checkpoint(chapter_id)


func make_trigger(size: Vector3, pos: Vector3) -> TriggerZone:
	var tz := TriggerZone.new(size)
	add_child(tz)
	tz.global_position = pos
	return tz


func make_interactable(prompt: String, pos: Vector3, size: Vector3, action: Callable) -> Interactable:
	var it := Interactable.new(prompt, size)
	it.action = action
	add_child(it)
	it.global_position = pos
	return it
