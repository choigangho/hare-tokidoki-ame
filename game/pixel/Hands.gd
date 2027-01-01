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
var limbs: Array = []  # 오른팔 왼팔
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
	for i in 2:
		limbs.append(Arm.new())
		limbs[i].left = i==1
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
	h.wide = wide

# 그 손의 끝이 실제로 있는 자리
func where(title: String) -> Vector3:
	var h: Hand = hands[title]
	return h.node.transform.origin if h.node.visible else h.at.origin

# 손 그물이 놓일 자리
func place(h: Hand,at: Transform3D,eye: Vector3,elbow: Vector3) -> Transform3D:
	if h.kind in ["stick","point","coin"]:
		var y := (at.origin-elbow).normalized()
		if h.kind!="point": y = (y+Vector3.DOWN*.35).normalized()      # 손목이 살짝 꺾여 끝이 아래를 본다
		var z := (eye-at.origin).normalized()+Vector3.UP*.5
		var x := y.cross(z).normalized()
		return Transform3D(Basis(x,y,x.cross(y)),at.origin)
	return Transform3D(at.basis*Basis.from_scale(Vector3(1,1,-1)),at.origin) if h.left else at

# 팔 하나. 손이 바뀌어도 팔은 하나라서, 바뀐 순간의 어긋남을 품었다가 서서히 푼다
class Arm:
	var left := false
	var now: Hand              # 지금 보이는 손
	var gone := 0.             # 부르는 이가 없는 지
	var wrist := Vector3.ZERO  # 그린 손목
	var turn := Quaternion.IDENTITY
	var off := Vector3.ZERO    # 아직 풀지 못한 어긋남
	var twist := Quaternion.IDENTITY
	var elbow := Vector3.ZERO
	var way := Vector3.ZERO    # 팔꿈치에서 손목으로
	var side := Vector3.RIGHT  # 소매가 말린 쪽
	var wide := 0.
const KEEP := .10      # 이만큼 안 불러도 그 자리에 둔다. 한두 장 끊긴다고 손이 내려갔다 오지 않는다
const SPEED := 2.6     # 손목이 낼 수 있는 가장 빠른 걸음(m/초)
const SPIN := 7.       # 손목과 팔이 도는 가장 빠른 걸음(라디안/초)
const ELBOW := 9.

static func turn_of(h: Hand,b: Basis) -> Quaternion:
	var c := b*Basis.from_scale(Vector3(1,1,-1)) if b.determinant()<0. else b      # 왼손은 뒤집힌 그물이다
	return c.orthonormalized().get_rotation_quaternion()

# eye 는 부모 기준의 눈, right 와 ahead 는 몸의 오른쪽과 앞쪽(부모 기준)
func tick(delta: float,eye: Vector3,right: Vector3,ahead: Vector3) -> void:
	for i in 2:
		var arm: Arm = limbs[i]
		var side := -1. if arm.left else 1.
		var low := eye+right*.28*side-Vector3.UP*.44+ahead*.10      # 쉬는 손은 팔꿈치 바로 앞, 눈 밖에 있다. 거기서 앞으로 뻗는다
		low.y = maxf(low.y,floor_)
		var want: Hand = null
		for h: Hand in hands.values():
			if h.left!=arm.left: continue
			if h.on: want = h
			h.on = false
		var h := arm.now
		var fresh := false
		if want:
			arm.gone = 0.
			if want!=h:      # 하던 일을 놓고 옮겨 간다
				if h:
					want.up = h.up
					h.up = 0.
					h.node.visible = false
				else: want.up = 0.
				want.at = want.goal
				fresh = true
				h = want
				arm.now = h
		elif h: arm.gone += delta
		if not h:
			arms[i].visible = false
			continue
		var idle := arm.gone>KEEP
		arm.wide = lerpf(arm.wide,0. if idle else h.wide,1.-exp(-delta*6.))
		var elbow := eye+right*(.27+arm.wide)*side-Vector3.UP*(.46-arm.wide*.5)+ahead*arm.wide*1.1
		elbow.y = maxf(elbow.y,floor_)
		arm.elbow = elbow if h.up<=0. else arm.elbow.lerp(elbow,1.-exp(-delta*ELBOW))      # 팔꿈치는 조금 늦게 따라온다
		if idle:
			h.at.origin = h.at.origin.lerp(low,1.-exp(-delta*7.))
			h.up = move_toward(h.up,0.,delta*2.2)
		else:
			h.at = h.at.orthonormalized().interpolate_with(h.goal.orthonormalized(),1.-exp(-delta*h.quick))
		var wrist_at: Vector3 = POSES[h.kind][1]
		var put := place(h,h.at,eye,arm.elbow)
		var q := turn_of(h,put.basis)
		var w := put*wrist_at
		if fresh:
			if h.up<=0.:      # 쉬던 팔은 눈 밖에서 올라온다
				arm.wrist = low
				arm.turn = q
				arm.side = Vector3.ZERO
				arm.way = Vector3.ZERO
			arm.off = arm.wrist-w
			arm.twist = arm.turn*q.inverse()
			if arm.twist.w<0.: arm.twist = -arm.twist
		if not idle: h.up = move_toward(h.up,1.,delta*5.)
		var ease_ := exp(-delta*10.)
		arm.off *= ease_
		arm.twist = Quaternion.IDENTITY.slerp(arm.twist,ease_)
		var goal := w+arm.off
		var far := goal-arm.wrist
		if not fresh and far.length()>SPEED*delta:      # 너무 먼 데는 나누어 간다
			goal = arm.wrist+far.normalized()*SPEED*delta
			arm.off = goal-w
		arm.wrist = goal
		var to := (arm.twist*q).normalized()
		var bend := arm.turn.angle_to(to)
		if bend>SPIN*delta:
			to = arm.turn.slerp(to,SPIN*delta/bend)
			arm.twist = (to*q.inverse()).normalized()
			if arm.twist.w<0.: arm.twist = -arm.twist
		arm.turn = to
		h.node.visible = h.up>.02
		if not h.node.visible and idle:
			arm.now = null
			arms[i].visible = false
			continue
		var steps: int = POSES[h.kind][0]
		h.node.mesh = nets[h.kind+str(clampi(roundi(h.shut*(steps-1)),0,steps-1))]
		var b := Basis(arm.turn)
		if put.basis.determinant()<0.: b = b*Basis.from_scale(Vector3(1,1,-1))
		h.node.transform = Transform3D(b,arm.wrist-b*wrist_at)
		# 소매. 말린 쪽은 앞 장의 것을 이어받아 팔이 눈길과 나란해져도 뒤집히지 않는다
		var y := (arm.wrist-arm.elbow).normalized()
		if arm.way!=Vector3.ZERO:
			var lean := arm.way.angle_to(y)
			var most := SPIN*delta*(1.6 if h.up<.6 else 1.)      # 막 올라올 때는 아직 눈 밖이다
			if lean>most and lean<PI-.05: y = arm.way.slerp(y,most/lean).normalized()
		arm.way = y
		var x := y.cross((eye-arm.wrist).normalized())
		if arm.side==Vector3.ZERO: arm.side = x
		var kept := arm.side-y*arm.side.dot(y)
		x = kept.normalized().lerp(x,(1.-exp(-delta*6.))*clampf(x.length()*2.,0.,1.)) if kept.length()>.01 else x
		x = (x-y*x.dot(y)).normalized()
		arm.side = x
		arms[i].visible = h.node.visible
		arms[i].transform = Transform3D(Basis(x,y,x.cross(y)),arm.wrist)
