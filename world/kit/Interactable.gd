@tool
class_name Interactable
extends Marker3D
## A thing the player can examine. Story.explore() decides which ids are active and what they do.

@export var id := ""
@export var label := "살펴보기"
@export var radius := 1.8
@export_enum("both", "2026", "2036") var era := "both"

func _ready() -> void:
	add_to_group("interactable")

func active_in(e: String) -> bool:
	return era == "both" or era == e
