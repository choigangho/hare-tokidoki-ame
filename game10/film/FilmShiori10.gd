class_name FilmShiori10
extends Node3D
## 단편 영화의 시오리(웅크림). 원점 = 엉덩이 아래 바닥, -Z = 얼굴 쪽(벽 반대).
## VRM 몸(res://game10/chars/shiori/shiori.vrm)에 FilmCrouch10 을 붙여 자세를 잡음. 없으면 도형 덩어리.
## 블렌더 동작(game10/anim/shiori/crouch.glb: crouch_sob·crouch_still·crouch_raise)이 생기면 그걸 우선.

const VRM := "res://game10/chars/shiori/shiori.vrm"
const ANIM := "res://game10/anim/shiori/crouch.glb"

var model: Node3D
var skel: Skeleton3D
var crouch: FilmCrouch10
var anim: AnimationPlayer
var wet := false


func _ready() -> void:
	if ResourceLoader.exists(VRM):
		model = (load(VRM) as PackedScene).instantiate() as Node3D
		add_child(model)
		model.rotation_degrees.y = 0.0          # VRM 1.0 은 +Z 를 봄 → 아래에서 뒤집음
		for n in model.find_children("*", "Skeleton3D", true, false):
			skel = n as Skeleton3D
			break
		if skel:
			crouch = FilmCrouch10.new()
			skel.add_child(crouch)
		# VRM 앞(+Z)을 이 노드의 앞(-Z)으로
		model.rotation_degrees.y = 180.0
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	else:
		_blob()


func _blob() -> void:
	var c := Color(0.12, 0.14, 0.26)
	U.part(self, "Cube", Vector3(0, 0, 25), Vector3(30, 34, 50), c)
	U.part(self, "Cube", Vector3(12, 0, 52), Vector3(20, 20, 20), Color(0.06, 0.05, 0.05))


## 머리카락을 젖은 듯(어둡고 매끈하게)
func set_wet(b: bool) -> void:
	wet = b
	if model == null: return
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.get_surface_override_material_count():
			var mat := m.get_active_material(i)
			if mat == null: continue
			var nm := (String(mat.resource_name) + String(m.name)).to_lower()
			if not ("hair" in nm): continue
			if mat is StandardMaterial3D:
				var sm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				sm.albedo_color = sm.albedo_color.darkened(0.35)
				sm.roughness = 0.22
				sm.metallic_specular = 0.8
				m.set_surface_override_material(i, sm)


func set_raise(a: float, look_at: Vector3) -> void:
	if crouch:
		crouch.raise = a
		crouch.look_at = look_at
		crouch.eye_lock = clampf(a * 1.5, 0.0, 1.0)


func set_sob(a: float) -> void:
	if crouch: crouch.sob = a
