class_name WaterTap
extends Usable
## 수도꼭지: 틀면 물줄기(가늘고 반투명한 원기둥)가 나옴. 원점 = 꼭지 끝, 물은 아래로 fall m.

var fall := 0.45
var _water: MeshInstance3D
var _snd: AudioStreamPlayer3D


func _ready() -> void:
	super()
	reach = 1.5
	_water = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.007
	cm.bottom_radius = 0.011
	cm.height = fall
	cm.radial_segments = 8
	_water.mesh = cm
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.85, 0.95, 0.45)
	m.roughness = 0.05
	m.emission_enabled = true
	m.emission = Color(0.2, 0.25, 0.3)
	_water.material_override = m
	_water.position = Vector3(0, -fall / 2, 0)
	add_child(_water)
	_water.visible = state
	if state: _snd = Sfx.loop(self, "water_loop", -10.0)


func label() -> String:
	return "물 잠그기" if state else "물 틀기"


func set_state(v: bool, instant := false) -> void:
	state = v
	if _water: _water.visible = v
	if not is_inside_tree(): return
	if not instant: Sfx.play(self, "tap_turn", -8.0)
	if v and _snd == null: _snd = Sfx.loop(self, "water_loop", -10.0)
	elif not v and _snd != null:
		_snd.queue_free()
		_snd = null
