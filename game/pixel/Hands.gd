extends Node3D
## 일인칭의 내 두 손. 소매를 걷은 단순한 입체 손이고, 모양은 tools/pixel/own/hand3d.py 가 자세마다 떠 둔 그물(art/hands3d.bin)이다.
## 어느 가게에서든 하나 만들어 장마다 부른다. 부르지 않은 손은 내려간다.
##   reach("stick"|"point"|"coin", 끝이 닿을 자리, 쥔 정도)   오른손. 젓가락 끝, 검지 끝, 집은 동전이 그 자리에 온다
##   hold("bowl_r"|"bowl_l"|"cup_l", 쥔 물건의 자리와 기울기, 쥔 정도)   그릇은 바닥 가운데, 병과 잔은 가운데 축. 물건의 +x 가 내 쪽이다
const POSES := {"stick":[5,Vector3(.041,-.317,.006)],"point":[1,Vector3(.030,-.172,-.006)],"coin":[2,Vector3(.036,-.165,.030)],"bowl":[3,Vector3(.090,.046,-.170)],"cup":[1,Vector3(.082,-.012,-.088)]}
const NAMES := ["stick","point","coin","bowl_r","bowl_l","cup_l"]
static var nets := {}
var hands := {}        # 이름 → 아래 Hand
var arms: Array = []   # 오른쪽 왼쪽 소매
var floor_ := -99.     # 쉬는 손이 이보다 낮게 내려가지 않는다. 상을 뚫지 않고 상 위로 물러난다

class Hand:
	var node: MeshInstance3D
	var kind := ""
	var left := false
	var at := Transform3D.IDENTITY
	var goal := Transform3D.IDENTITY
	var up := 0.
	var on := false
	var shut := 0.
	var wide := 0.
	var quick := 18.

static func read_nets() -> void:
	if nets: return
	var head: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://pixel/art/hands3d.json"))
	var all := FileAccess.get_file_as_bytes("res://pixel/art/hands3d.bin")
	for title: String in head:
		var at := int(head[title][0])
		var n := int(head[title][1])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = all.slice(at,at+n*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = all.slice(at+n*12,at+n*24).to_vector3_array()
		a[Mesh.ARRAY_COLOR] = all.slice(at+n*24,at+n*40).to_color_array()
		a[Mesh.ARRAY_INDEX] = all.slice(at+n*40,at+n*40+int(head[title][2])*4).to_int32_array()
		var net := ArrayMesh.new()
		net.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		nets[title] = net

func make(_town: Control,layer: int) -> void:
	read_nets()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://pixel/hand.gdshader")
	for title: String in NAMES+["arm_r","arm_l"]:
		var node := MeshInstance3D.new()
		node.material_override = mat
		node.layers = layer
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		if title.begins_with("arm"):
			node.mesh = nets.sleeve0
			arms.append(node)
			continue
		var h := Hand.new()
		h.node = node
		h.kind = title.split("_")[0]
		h.left = title.ends_with("_l")
		hands[title] = h

func reach(title: String,to: Vector3,shut: float,quick := 18.,wide := 0.) -> void: hold(title,Transform3D(Basis.IDENTITY,to),shut,quick,wide)

func hold(title: String,to: Transform3D,shut: float,quick := 18.,wide := 0.) -> void:
	var h: Hand = hands[title]
	for other: Hand in hands.values():      # 왼손도 오른손도 하나뿐이다. 나중에 부른 일을 한다
		if other.left==h.left: other.on = false
	h.on = true
	h.goal = to
	h.shut = lerpf(h.shut,shut,.5) if h.up>.1 else shut
	h.quick = quick
	h.wide = lerpf(h.wide,wide,.18)

func where(title: String) -> Vector3: return hands[title].at.origin

# 손 그물이 놓일 자리
func place(h: Hand,at: Transform3D,eye: Vector3,elbow: Vector3) -> Transform3D:
	if h.kind in ["stick","point","coin"]:
		var y := (at.origin-elbow).normalized()
		if h.kind!="point": y = (y+Vector3.DOWN*.35).normalized()      # 손목이 살짝 꺾여 끝이 아래를 본다
		var z := (eye-at.origin).normalized()+Vector3.UP*.5
		var x := y.cross(z).normalized()
		return Transform3D(Basis(x,y,x.cross(y)),at.origin)
	return Transform3D(at.basis*Basis.from_scale(Vector3(1,1,-1)),at.origin) if h.left else at

# eye 는 부모 기준의 눈, right 와 ahead 는 몸의 오른쪽과 앞쪽(부모 기준)
func tick(delta: float,eye: Vector3,right: Vector3,ahead: Vector3) -> void:
	var sleeve := [null,null]
	for h: Hand in hands.values():
		var side := -1. if h.left else 1.
		var low := eye+right*.30*side-Vector3.UP*.34-ahead*.22      # 쉬는 손은 몸 쪽으로 물러나 눈 밖에 있다
		low.y = maxf(low.y,floor_)
		var elbow := eye+right*(.27+h.wide)*side-Vector3.UP*(.46-h.wide*.5)+ahead*h.wide*1.1
		elbow.y = maxf(elbow.y,floor_)
		var wrist: Vector3 = POSES[h.kind][1]
		if h.on:
			if h.up<.01:
				h.at = Transform3D(h.goal.basis,low)
				for other: Hand in hands.values():      # 하던 일을 놓고 옮겨 간다. 손목이 있던 데서 잇는다
					if other!=h and other.left==h.left and other.up>.05:
						h.at.origin = h.goal.origin+other.node.transform*(POSES[other.kind][1] as Vector3)-place(h,h.goal,eye,elbow)*wrist
						other.up = 0.
						other.node.visible = false
						h.up = .9
			h.at = h.at.interpolate_with(h.goal,1.-exp(-delta*h.quick))
			h.up = move_toward(h.up,1.,delta*5.)
		elif h.up>0.:
			h.at.origin = h.at.origin.lerp(low,1.-exp(-delta*9.))
			h.up = move_toward(h.up,0.,delta*2.6)
		h.on = false
		h.node.visible = h.up>.02
		if not h.node.visible: continue
		var steps: int = POSES[h.kind][0]
		h.node.mesh = nets[h.kind+str(clampi(roundi(h.shut*(steps-1)),0,steps-1))]
		h.node.transform = place(h,h.at,eye,elbow)
		if sleeve[int(h.left)]==null or h.up>sleeve[int(h.left)][0]: sleeve[int(h.left)] = [h.up,h.node.transform*wrist,elbow]
	for i in 2:
		arms[i].visible = sleeve[i]!=null
		if sleeve[i]==null: continue
		var wrist: Vector3 = sleeve[i][1]
		var y: Vector3 = (wrist-sleeve[i][2]).normalized()
		var x: Vector3 = y.cross(eye-wrist).normalized()
		arms[i].transform = Transform3D(Basis(x,y,x.cross(y)),wrist)
