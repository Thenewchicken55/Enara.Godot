class_name TriggerZone
extends Area3D
## Invisible volume that fires `triggered` when the player enters.
##
## Chapters await these to sequence story beats:
##   var zone := make_trigger(...)
##   await zone.triggered

signal triggered(body: Node3D)

var one_shot := true

var _fired := false


func _init(zone_size := Vector3(4, 3, 4)) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = zone_size
	cs.shape = box
	add_child(cs)
	collision_layer = 0
	collision_mask = 1


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _fired and one_shot:
		return
	if body is FirstPersonPlayer:
		_fired = true
		triggered.emit(body)


func reset() -> void:
	_fired = false
