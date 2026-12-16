class_name U
extends RefCounted
## v10 공용 도구: 언리얼 cm 좌표 → Godot m, json 읽기, 도형 부품(언리얼 BasicShapes 와 같은 크기 규칙).
##
## 좌표: 설계(x 동, y 북, z 위, m) = 언리얼 (X=x·100, Y=-y·100, Z=z·100 cm) = Godot (x, z, -y) m
##       → Godot = (UE_X, UE_Z, UE_Y) / 100. (x 동, y 위, z 남 — 옛 town9 와 같은 방향)
## 인물·손 같은 "몸 기준" 좌표: 언리얼 (X 앞, Y 오른쪽, Z 위, cm) → Godot (Y, Z, -X) / 100.
## 회전: 언리얼 FRotator(Pitch, Yaw, Roll) → Godot 오일러 YXZ (pitch, -yaw, roll) 도(rot_ue).

const DATA := "res://modules/story/data/"


## story.json·pace_paths.json 등의 [X, Y, Z] (UE cm) → Godot m
static func p(a) -> Vector3:
	if a == null or not (a is Array) or a.size() < 3: return Vector3.ZERO
	return Vector3(float(a[0]), float(a[2]), float(a[1])) / 100.0


static func has_p(d: Dictionary, k: String) -> bool:
	return d.has(k) and d[k] is Array and (d[k] as Array).size() >= 3


## 몸 기준 cm (X 앞, Y 오른쪽, Z 위) → Godot 로컬 m
static func b(x: float, y: float, z: float) -> Vector3:
	return Vector3(y, z, -x) / 100.0


static func bv(v: Vector3) -> Vector3:
	return Vector3(v.y, v.z, -v.x) / 100.0


## 언리얼 회전(도) → Godot 오일러(라디안, YXZ)
static func rot_ue(pitch: float, yaw: float, roll: float) -> Vector3:
	return Vector3(deg_to_rad(pitch), deg_to_rad(-yaw), deg_to_rad(roll))


## 언리얼 yaw(도, 0 = 동, 90 = 남) → Godot 몸 yaw(라디안, rotation.y)
static func yaw_ue(yaw: float) -> float:
	return deg_to_rad(-(yaw + 90.0))


## Godot 방향 → 몸 yaw(앞 = -Z)
static func yaw_of(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func dist2d(a: Vector3, c: Vector3) -> float:
	return Vector2(a.x - c.x, a.z - c.z).length()


static func json(path: String):
	if not FileAccess.file_exists(path): return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func num(d: Dictionary, k: String, def: float) -> float:
	var v = d.get(k)
	return float(v) if (v is float or v is int) else def


static func str_(d: Dictionary, k: String, def := "") -> String:
	var v = d.get(k)
	return String(v) if v is String else def


static func bool_(d: Dictionary, k: String, def: bool) -> bool:
	var v = d.get(k)
	return bool(v) if v is bool else def


static func col3(d: Dictionary, k: String, def: Color) -> Color:
	var a = d.get(k)
	if a is Array and a.size() >= 3: return Color(float(a[0]), float(a[1]), float(a[2]))
	return def


## 지수 보간(언리얼 FInterpTo 와 같은 느낌)
static func interp(cur: float, to: float, dt: float, speed: float) -> float:
	if speed <= 0.0: return to
	var d := to - cur
	if absf(d) < 1e-5: return to
	return cur + d * clampf(dt * speed, 0.0, 1.0)


static func interp_v(cur: Vector3, to: Vector3, dt: float, speed: float) -> Vector3:
	if speed <= 0.0: return to
	return cur + (to - cur) * clampf(dt * speed, 0.0, 1.0)


## 일정 속도로 다가감(FInterpConstantTo)
static func approach(cur: float, to: float, dt: float, speed: float) -> float:
	var st := dt * speed
	if absf(to - cur) <= st: return to
	return cur + signf(to - cur) * st


static func smooth01(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func angle_diff(a: float, c: float) -> float:
	return wrapf(a - c, -PI, PI)


static func interp_angle(cur: float, to: float, dt: float, speed: float) -> float:
	return cur + angle_diff(to, cur) * clampf(dt * speed, 0.0, 1.0)


# ------------------------------------------------------------------ 도형 부품
static var _mats := {}
static var _meshes := {}


static func mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var k := "%s/%s" % [c.to_html(), unshaded]
	if _mats.has(k): return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if unshaded: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if c.a < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[k] = m
	return m


## 언리얼 BasicShapes 같은 1 m 기본 모양(중심 피벗). kind: Cube, Sphere, Cylinder, Cone
static func shape(kind: String) -> Mesh:
	if _meshes.has(kind): return _meshes[kind]
	var m: Mesh
	match kind:
		"Cube":
			var bm := BoxMesh.new(); bm.size = Vector3.ONE; m = bm
		"Sphere":
			var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 16; sm.rings = 8; m = sm
		"Cylinder":
			var cm := CylinderMesh.new(); cm.top_radius = 0.5; cm.bottom_radius = 0.5; cm.height = 1.0; cm.radial_segments = 12; cm.rings = 1; m = cm
		"Cone":
			var co := CylinderMesh.new(); co.top_radius = 0.0; co.bottom_radius = 0.5; co.height = 1.0; co.radial_segments = 16; co.rings = 1; m = co
	_meshes[kind] = m
	return m


## 부품 하나: loc·size 는 몸 기준 cm(언리얼 그대로), rot 는 언리얼 회전(도).
static func part(parent: Node3D, kind: String, loc: Vector3, size: Vector3, c: Color, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = shape(kind)
	mi.material_override = mat(c)
	mi.position = bv(loc)
	mi.rotation = rot_ue(rot.x, rot.y, rot.z)
	mi.scale = Vector3(size.y, size.z, size.x) / 100.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func pivot(parent: Node3D, loc_cm := Vector3.ZERO, name := "") -> Node3D:
	var n := Node3D.new()
	if name != "": n.name = name
	n.position = bv(loc_cm)
	parent.add_child(n)
	return n


## 몸 기준 회전(언리얼 도)으로 노드 돌리기
static func set_rot(n: Node3D, pitch: float, yaw: float, roll: float) -> void:
	n.rotation = rot_ue(pitch, yaw, roll)


## 땅 찾기(위에서 아래로 한 줄). 못 찾으면 p 그대로.
static func ground(w: World3D, at: Vector3, up := 2.5, down := 12.0, exclude: Array[RID] = []) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, up, 0), at - Vector3(0, down, 0))
	q.exclude = exclude
	var h := w.direct_space_state.intersect_ray(q)
	return h["position"] if not h.is_empty() else at


## 번역: 고정 키 → 지금 언어(modules/story/i18n/strings.csv, tools/godot10/make_strings.py 가 만듦).
## 키 규칙: 장면표 단계 STORY_<k>_<칸>(k = make_story 가 붙인 "<장면 id>_L<줄>" 등), 장 STORY_<장 id>_title/_sub,
## 말하는 이 WHO_<id>(make_story WHO_IDS → 단계 "wk"), 코드 글 HUD_*/UI_*. 번역이 없거나 비었으면 ko(원문) 그대로.
static func T(key: String, ko: String) -> String:
	if ko == "" or key == "":
		return ko
	var t := String(TranslationServer.translate(key))
	return ko if (t == key or t == "") else t


## 장면표 단계의 글 칸(대사·목표·안내 …)을 번역해서 꺼냄
static func ST(step: Dictionary, field: String) -> String:
	var ko := str_(step, field)
	if field == "who":
		return T("WHO_" + str_(step, "wk"), ko) if step.has("wk") else ko
	return T("STORY_%s_%s" % [str_(step, "k"), field], ko) if step.has("k") else ko
