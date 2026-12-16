extends Node3D
## 시오리 확인용 사진 묶음: 자세마다 12 프레임씩 --write-movie 로 찍고, 각 자세의 마지막 프레임을 씀.
## godot --path . --write-movie /tmp/s/f.png --fixed-fps 30 --resolution 1280x720 res://modules/animation_tools/ShioriSheet.tscn
## [애니, 몸 방향(도), 카메라 거리, 카메라 높이, 볼 높이, 화각]
const SHOTS := [
	["Idle_Loop_F", 0, 3.6, 0.95, 0.82, 32], ["Idle_Loop_F", 90, 3.6, 0.95, 0.82, 32], ["Idle_Loop_F", 180, 3.6, 0.95, 0.82, 32], ["Idle_Loop_F", 35, 3.6, 0.95, 0.82, 32],
	["Idle_Loop_F", 0, 1.1, 1.4, 1.38, 30], ["Idle_Loop_F", 30, 1.6, 1.3, 1.22, 30], ["Walk_Loop_F", 90, 3.6, 0.95, 0.82, 32], ["Walk_Loop_F", 30, 3.6, 0.95, 0.82, 32],
]
var model: Node3D
var ap: AnimationPlayer
var cam: Camera3D
var i := -1
var f := 0

func _ready() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.7, 0.72, 0.75)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.82, 0.88)
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, 25, 0); sun.light_energy = 1.0; sun.shadow_enabled = true; add_child(sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(20, 20); g.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.5, 0.5, 0.48); g.material_override = gm; add_child(g)
	model = (load("res://modules/story/chars/shiori/shiori.vrm") as PackedScene).instantiate() as Node3D
	add_child(model)
	ap = AnimationPlayer.new(); model.add_child(ap); ap.root_node = ap.get_path_to(model)
	ap.add_animation_library(&"ual", load("res://modules/story/anim/ual.res"))
	cam = Camera3D.new(); add_child(cam); cam.current = true

func _process(_dt: float) -> void:
	if f % 12 == 0:
		i += 1
		if i >= SHOTS.size():
			get_tree().quit(); return
		var s: Array = SHOTS[i]
		ap.play(StringName("ual/" + String(s[0])))
		ap.seek(0.4, true)
		model.rotation.y = deg_to_rad(float(s[1]))
		cam.fov = float(s[5])
		cam.position = Vector3(0, float(s[3]), float(s[2]))
		cam.look_at(Vector3(0, float(s[4]), 0))
	f += 1
