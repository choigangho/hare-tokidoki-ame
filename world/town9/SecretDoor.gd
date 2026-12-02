class_name SecretDoor
extends Node3D
## A hinged door the player opens/closes with [E]. Placed by Town9 from the exported "doors" list.
## Origin = hinge at floor level; the panel extends along local +X, facing local +Z.

@export var id := ""
@export var width := 0.9
@export var height := 2.0
@export var color := Color(0.17, 0.165, 0.18)
@export var open_angle := 1.75   # rad
@export var swing := 1           # +1: opens toward local +Z (the passage side), -1: toward -Z
@export var reach := 1.9

var is_open := false
var _pivot: Node3D
var _prompting := false


func _ready() -> void:
	add_to_group("secret_door")
	_pivot = Node3D.new()
	add_child(_pivot)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, height, 0.07)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	mi.material_override = mat
	mi.position = Vector3(width * 0.5, height * 0.5, 0.0)
	_pivot.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = bm.size
	cs.shape = bs
	cs.position = mi.position
	body.add_child(cs)
	_pivot.add_child(body)


func set_open(v: bool, instant := false) -> void:
	is_open = v
	var target := -open_angle * swing if v else 0.0
	if instant:
		_pivot.rotation.y = target
	else:
		create_tween().tween_property(_pivot, "rotation:y", target, 0.45).set_trans(Tween.TRANS_SINE)


func _near() -> bool:
	var pl: Node3D = Game.player
	if pl == null:
		return false
	var c := global_transform * Vector3(width * 0.5, 0.0, 0.0)
	var d := pl.global_position - c
	return Vector2(d.x, d.z).length() < reach and absf(d.y) < 2.0


func _process(_dt: float) -> void:
	var n := _near() and not UI.is_busy()
	if n:
		UI.prompt("[E] " + ("닫기" if is_open else "열기"))
		_prompting = true
	elif _prompting:
		UI.prompt("")
		_prompting = false


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interact") and _near() and not UI.is_busy():
		set_open(not is_open)
		get_viewport().set_input_as_handled()
