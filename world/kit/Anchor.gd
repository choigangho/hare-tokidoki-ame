@tool
class_name Anchor
extends Marker3D
## Named story position. Story.anchor(name) returns its transform; offsets are in the anchor's local frame.

@export var anchor_name := ""

func _ready() -> void:
	add_to_group("anchor")
