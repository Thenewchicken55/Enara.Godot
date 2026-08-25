class_name Interactable
extends Area3D
## A ray-targetable interaction hotspot.
##
## The player's camera ray looks for areas on collision layer 4; when one is
## found it shows `prompt` ("[E] Open door") and calls `action(player)` on E.

signal interacted(player: Node)

var prompt := "Interact"
var action := Callable()


func _init(prompt_text := "Interact", box_size := Vector3(1.4, 1.8, 1.0)) -> void:
	prompt = prompt_text
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	cs.shape = box
	add_child(cs)
	collision_layer = 4
	collision_mask = 0


func run(_player: Node) -> void:
	interacted.emit(_player)
	if action.is_valid():
		action.call(_player)
