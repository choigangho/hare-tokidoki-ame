class_name Skin10
extends Node3D
## 인물 진짜 몸(VRoid .vrm → Godot VRM 플러그인으로 가져온 장면)을 도형 인형(Figure10)에 입힘.
## 에셋이 없으면 아무것도 안 함(도형 그대로) → 파일만 넣으면 코드 안 바꾸고 바뀜.
##   몸:   res://modules/story/chars/<id>/<id>.vrm         (가져오기 뒤처리 = chars/vrm_post_import.gd: 툰 재질 → 빛 받는 재질)
##   걷기: res://modules/story/anim/ual.res              (Quaternius UAL, 휴머노이드 BoneMap 으로 리타깃한 AnimationLibrary. 로컬에 Mixamo 동작이 있으면 MoveLibrary 가 얹음)
##   동작: res://modules/story/anim/acts.res             (애니 이름 = Acting10 동작 표 이름. 없는 동작은 SkinPose10 이 도형 자세를 뼈로 옮김)
## 도형 몸은 숨기되 우산·손 소품(Acting10 이 만든 것)은 그대로 둠.
## 위치·방향·속도는 지금처럼 감독·Figure10 이 정하고, 이 노드는 겉만 바꿈.

const CHAR_DIR := "res://modules/story/chars/%s/%s.vrm"
const ACTS_LIB := "res://modules/story/anim/acts.res"
## UAL 애니 이름(받은 판에 따라 다를 수 있음 → 맥에서 이 표만 고침). 속도 m/s 기준점.
const MOVE := [[0.0, &"ual/Idle_Loop"], [0.95, &"ual/Walk_Loop"], [3.2, &"ual/Jog_Fwd_Loop"], [5.2, &"ual/Sprint_Loop"]]
## 인물 결: 있으면 MOVE 이름 뒤에 붙인 판을 씀(make_ual_lib.gd: _F 여자 걸음·둘러보는 서기, _Old 나이 든 사람)
const STYLE := {"shiori": "_F"}
## VRM 1.0 은 +Z 를 봄, Godot 인형 앞은 -Z → 반 바퀴. 맥에서 확인.
@export var mesh_yaw_deg := 180.0
## 도형 인형 키(Figure10 기준 1.58 m)와 모델 키가 다르면 맞춤(1 = 그대로)
@export var height_scale := 1.0

var fig: Node3D
var model: Node3D
var anim: AnimationPlayer
var tree: AnimationTree
var _act_node: AnimationNodeAnimation
var _cur_act: StringName = &""
var _tried := false
var pose_mod: SkinPose10
var _face: MeshInstance3D
var _blink_i := -1
var _blink_t := 2.0

func _ready() -> void:
	fig = get_parent() as Node3D
	set_process(true)

func has_skin() -> bool:
	return model != null

func _process(_dt: float) -> void:
	if not _tried:
		_try_apply()
	if tree == null or fig == null:
		return
	_blink(_dt)
	var spd: float = fig.get("cur_speed") if fig.get("cur_speed") != null else 0.0
	tree.set("parameters/move/blend_position", spd)
	# 걷기 애니(0.95 m/s)보다 빠르거나 느리게 걸으면 발이 미끄러지므로 재생 속도를 맞춤(걷기 구간만)
	var ts := 1.0
	if spd > 0.2 and spd < 2.2:
		ts = clampf(spd / 0.95, 0.75, 1.45)
	tree.set("parameters/move_ts/scale", ts)
	# 동작: Acting10 의 지금 동작·섞임 정도를 따라감
	var acting: Node = fig.get("acting")
	var act: StringName = &""
	var w := 0.0
	if acting != null:
		var c = acting.get("cur")
		act = StringName(c) if c != null else &""
		var ww = acting.get("w")
		w = float(ww) if ww != null else 0.0
	var has := act != &"" and anim.has_animation(StringName("acts/" + String(act)))
	if has and act != _cur_act:
		_act_node.animation = StringName("acts/" + String(act))
		tree.set("parameters/seek/seek_request", 0.0)
		_cur_act = act
	if not has:
		_cur_act = &""
	tree.set("parameters/act/blend_amount", smoothstep(0.0, 1.0, w) if has else 0.0)
	# 애니가 없는 동작은 도형 자세를 뼈로(SkinPose10). 우산 든 오른팔은 동작 없이도.
	if pose_mod:
		var mask := 7
		if act != &"" and Acting10.TABLE.has(String(act)):
			mask = int(Acting10.TABLE[String(act)].get("mask", 7))
		var pw := 0.0 if has else smoothstep(0.0, 1.0, w)
		pose_mod.w_arm_l = pw if mask & 1 else 0.0
		pose_mod.w_arm_r = maxf(pw if mask & 1 else 0.0, 1.0 if (fig.get("umbrella") and not has) else 0.0)
		pose_mod.w_legs = pw if mask & 2 else 0.0
		pose_mod.w_body = pw if mask & 4 else 0.0

## 눈 깜빡임: 2~6초마다 0.15초(가끔 두 번). 얼굴 블렌드셰이프를 바로 씀(애니 나무와 안 겹침)
func _blink(dt: float) -> void:
	if _blink_i < 0:
		return
	_blink_t -= dt
	var v := 0.0
	if _blink_t < 0.15:
		v = sin(clampf(_blink_t / 0.15, 0.0, 1.0) * PI)
	if _blink_t <= 0.0:
		_blink_t = randf_range(2.0, 6.0) if randf() > 0.2 else 0.35
	_face.set_blend_shape_value(_blink_i, v)

func _try_apply() -> void:
	_tried = true
	if fig == null:
		return
	var id := String(fig.get("id")) if fig.get("id") != null else ""
	if id == "":
		_tried = false                       # 이름이 붙을 때까지 다시
		return
	var path := CHAR_DIR % [id, id]
	if not ResourceLoader.exists(path):
		return                               # 에셋 없음 → 도형 그대로
	var ps := load(path) as PackedScene
	if ps == null:
		return
	model = ps.instantiate() as Node3D
	model.name = "Skin"
	model.rotation.y = deg_to_rad(mesh_yaw_deg)
	model.scale = Vector3.ONE * height_scale
	add_child(model)
	_hide_primitives()
	_chest_cam_to_bone()
	_setup_anim()
	_face = model.find_child("Face", true, false) as MeshInstance3D
	if _face and _face.mesh:
		_blink_i = _face.find_blend_shape_by_name(&"Fcl_EYE_Close")
	print("[asa] %s 진짜 몸 입힘" % id)

## 도형 몸 숨기기: 우산(이름에 "Umbrella")·손 소품(그룹 "prop") 밑은 남김
func _hide_primitives() -> void:
	for n in fig.find_children("*", "MeshInstance3D", true, false):
		if model.is_ancestor_of(n):
			continue
		if _keep(n):
			continue
		(n as MeshInstance3D).visible = false

func _keep(n: Node) -> bool:
	if n == fig.get("chest_cam"):
		return true
	var p := n
	while p != null and p != fig:
		if p.is_in_group("prop") or String(p.name).containsn("umbrella"):
			return true
		p = p.get_parent()
	return false

## 가슴 카메라(Figure10.chest_cam)를 모델 가슴 뼈에 붙임(휴머노이드 이름 UpperChest → Chest)
func _chest_cam_to_bone() -> void:
	var cam := fig.get("chest_cam") as Node3D
	var sk := model.find_children("*", "Skeleton3D", true, false)
	if cam == null or sk.is_empty():
		return
	var skel := sk[0] as Skeleton3D
	for b in ["UpperChest", "Chest", "J_Bip_C_UpperChest", "J_Bip_C_Chest"]:
		if skel.find_bone(b) >= 0:
			var ba := BoneAttachment3D.new()
			ba.bone_name = b
			skel.add_child(ba)
			cam.reparent(ba, false)
			_dress_chest_cam(cam as MeshInstance3D)
			return

## 도형용 상자 → 목에 건 작은 필름 사진기: 가슴 가운데 앞(뼈 기준 +Z = 몸 앞), 몸통 + 렌즈 + 목끈
func _dress_chest_cam(cam: MeshInstance3D) -> void:
	if cam == null:
		return
	cam.transform = Transform3D(Basis(), Vector3(0, -0.075, 0.135))
	var bm := BoxMesh.new(); bm.size = Vector3(0.115, 0.068, 0.034)
	cam.mesh = bm
	var dark := StandardMaterial3D.new(); dark.albedo_color = Color(0.07, 0.07, 0.075); dark.roughness = 0.45
	var metal := StandardMaterial3D.new(); metal.albedo_color = Color(0.62, 0.62, 0.6); metal.metallic = 0.8; metal.roughness = 0.35
	cam.material_override = dark
	var top := MeshInstance3D.new(); var tb := BoxMesh.new(); tb.size = Vector3(0.115, 0.012, 0.034); top.mesh = tb
	top.position = Vector3(0, 0.034, 0); top.material_override = metal; cam.add_child(top)
	var lens := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.021; cy.bottom_radius = 0.023; cy.height = 0.03
	lens.mesh = cy; lens.rotation.x = PI / 2; lens.position = Vector3(0.008, -0.004, 0.032); lens.material_override = dark; cam.add_child(lens)
	var ring := MeshInstance3D.new(); var rc := CylinderMesh.new(); rc.top_radius = 0.0235; rc.bottom_radius = 0.0235; rc.height = 0.004
	ring.mesh = rc; ring.rotation.x = PI / 2; ring.position = Vector3(0.008, -0.004, 0.047); ring.material_override = metal; cam.add_child(ring)
	for sx: float in [-1.0, 1.0]:                 # 목끈: 사진기 귀 → 목 옆(어깨선 안쪽)
		var a := Vector3(sx * 0.058, 0.02, 0.0)
		var b := Vector3(sx * 0.07, 0.24, -0.16)
		var st := MeshInstance3D.new(); var sc := CylinderMesh.new(); sc.top_radius = 0.004; sc.bottom_radius = 0.004; sc.height = a.distance_to(b)
		st.mesh = sc; st.material_override = dark
		st.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0)
		cam.add_child(st)

func _setup_anim() -> void:
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim == null:
		anim = AnimationPlayer.new()
		anim.name = "AnimationPlayer"
		model.add_child(anim)
	anim.root_node = anim.get_path_to(model)
	var moves := MoveLibrary.open()
	if moves and not anim.has_animation_library(&"ual"):
		anim.add_animation_library(&"ual", moves)
	if ResourceLoader.exists(ACTS_LIB) and not anim.has_animation_library(&"acts"):
		anim.add_animation_library(&"acts", load(ACTS_LIB))
	# 나무: move(속도 BlendSpace1D) ─┬─ act(Blend2) ─ output
	#                         seek → act_anim ┘
	var bt := AnimationNodeBlendTree.new()
	var bs := AnimationNodeBlendSpace1D.new()
	bs.min_space = 0.0
	bs.max_space = 6.0
	var sfx: String = STYLE.get(String(fig.get("id")), "")
	for m in MOVE:
		var an: StringName = m[1]
		if sfx != "" and anim.has_animation(StringName(String(an) + sfx)):
			an = StringName(String(an) + sfx)
		if anim.has_animation(an):
			var a := AnimationNodeAnimation.new()
			a.animation = an
			bs.add_blend_point(a, m[0])
	bt.add_node(&"move", bs)
	bt.add_node(&"move_ts", AnimationNodeTimeScale.new())
	bt.connect_node(&"move_ts", 0, &"move")
	_act_node = AnimationNodeAnimation.new()
	bt.add_node(&"act_anim", _act_node)
	bt.add_node(&"seek", AnimationNodeTimeSeek.new())
	bt.add_node(&"act", AnimationNodeBlend2.new())
	bt.connect_node(&"seek", 0, &"act_anim")
	bt.connect_node(&"act", 0, &"move_ts")
	bt.connect_node(&"act", 1, &"seek")
	bt.connect_node(&"output", 0, &"act")
	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	model.add_child(tree)
	tree.anim_player = tree.get_path_to(anim)
	tree.tree_root = bt
	tree.active = true
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		pose_mod = SkinPose10.new()
		pose_mod.name = "ActPose"
		pose_mod.fig = fig as Figure10
		(sks[0] as Skeleton3D).add_child(pose_mod)                 # 애니 뒤에 돎(SkeletonModifier3D)
