class_name HareLocal extends "res://world/buildings/Structure.gd"
## 바다 쪽 본선을 달리는 두 칸짜리 보통열차. +X가 진행 방향이다.
const CREAM := "eee2bf"
const DARK := "283735"
const TEAL := "166260"
const SEAL := "1e292b"
const METAL := "918e80"
const STRIPE := "e79443"
const LENGTH := 17.6
# 창 유리. 여느 색과 달리 비쳐 보인다. 운전실은 바깥보다 어두워 조금 짙다.
const GLASS := "glass"
const CAB_GLASS := "cab"
# 객실 안. 등이 늘 켜져 있어 밤에도 스스로 조금 밝다.
const WALL := "d9d3c0"
const CEILING := "e4e0d3"
const FLOOR := "6f6a60"
const CLOTH := "3a5263"
const COVER := "dcd8ca"
const STEEL := "b9bab2"
const STRAP := "e9e4d4"
const LIT := "fff6e2"
const INSIDE := [WALL,CEILING,FLOOR,CLOTH,COVER,STEEL,STRAP]
const CEIL := 3.05
const BASE := .95
# 좌석이 놓인 자리. 색이 같은 것끼리 한 번에 그린다.
var chairs: Array[Transform3D] = []

func part_material(tint: String) -> Material:
	if tint in [GLASS,CAB_GLASS]:
		var pane := StandardMaterial3D.new()
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.albedo_color = Color(.10,.15,.16,.30 if tint==GLASS else .52)
		pane.roughness = .08
		pane.metallic_specular = .6
		return pane
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint in INSIDE:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = .40
	elif tint==LIT:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 1.6
	elif tint in ["fff4ca","db392a"]:
		mat.emission_enabled = true
		mat.emission = Color(tint)
		mat.emission_energy_multiplier = 2.3
	return mat

func build(front: bool) -> void:
	# 차량의 지붕과 어깨는 여섯 단면으로 모서리를 둥글게 잇는다.
	shell(1. if front else -1.)
	cabin(1. if front else -1.)
	piece(Vector3(0,.894,0),Vector3(17.45,.23,2.74),TEAL)
	piece(Vector3(0,.715,0),Vector3(17.24,.18,2.51),DARK)
	for i in range(6):
		var width := 2.*(1.06+sqrt(.31*.31-pow(.05*i,2)))
		piece(Vector3(0,3.12+i*.05,0),Vector3(17.42,.056,width),METAL)
	for x: float in [-5.,0.,5.]:
		piece(Vector3(x,3.456,0),Vector3(2.25,.171,1.73),"aaa99e")
		for i in range(7):
			piece(Vector3(x-.81+.27*i,3.55,0),Vector3(.16,.025,1.24),"696f6b")
	for x: float in [-3.9,-1.9,.38,2.81,4.7]:
		piece(Vector3(x,.49,0),Vector3(1.58,.52,1.95),"444947")
	for x: float in [-6.09,6.09]:
		piece(Vector3(x,.46,0),Vector3(3.18,.41,2.02),SEAL)
		for off: float in [-.96,.96]:
			for sign_side: float in [-1.,1.]:
				var wheel := MeshInstance3D.new()
				var tire := CylinderMesh.new()
				tire.top_radius = .394
				tire.bottom_radius = .394
				tire.height = .135
				tire.radial_segments = 20
				tire.rings = 1
				wheel.mesh = tire
				wheel.material_override = part_material("393d3b")
				wheel.rotation.x = PI/2
				wheel.position = Vector3(x+off,.394,sign_side*.534)
				add_child(wheel)
				piece(Vector3(x+off,.383,sign_side*1.055),Vector3(.42,.23,.15),METAL)
	for s: float in [-1.,1.]:
		piece(Vector3(0,1.352,s*1.366),Vector3(17.4,.544,.03),TEAL)
		piece(Vector3(0,1.661,s*1.368),Vector3(17.4,.062,.03),STRIPE)
		piece(Vector3(0,3.067,s*1.37),Vector3(17.45,.05,.065),DARK)
		for i in range(8):
			var x := (i-3.5)*1.36
			rim(Vector3(x,2.325,s*1.38),Vector3(1.256,1.056,.048),Vector2(1.158,.959),SEAL)
			piece(Vector3(x,2.325,s*1.395),Vector3(1.158,.959,.010),GLASS)
			piece(Vector3(x,2.614,s*1.421),Vector3(1.178,.032,.018),METAL)
			if (i+int(front))%4==0:
				piece(Vector3(x,2.703,s*1.423),Vector3(1.15,.183,.02),"b4af96")
		for end: float in [-1.,1.]:
			var x := end*6.31
			for off: float in [-.721,.721]:
				piece(Vector3(x+off,1.913,s*1.398),Vector3(.028,2.085,.04),DARK)
			for y: float in [.882,2.944]:
				piece(Vector3(x,y,s*1.398),Vector3(1.47,.023,.04),DARK)
			for side: float in [-1.,1.]:
				var cx := x+side*.355
				var hole := Vector2(cx,2.321)
				rim(Vector3(cx,1.92,s*1.426),Vector3(.684,2.03,.03),Vector2(.49,.934),"c6c3b6",hole)
				rim(Vector3(cx,2.321,s*1.444),Vector3(.53,.974,.012),Vector2(.49,.934),SEAL)
				piece(Vector3(cx,2.321,s*1.43),Vector3(.49,.934,.010),GLASS)
				piece(Vector3(cx,1.386,s*1.45),Vector3(.68,.45,.021),TEAL)
			rim(Vector3(end*7.88,2.322,s*1.38),Vector3(1.11,1.065,.048),Vector2(1.03,.985),SEAL)
			piece(Vector3(end*7.88,2.322,s*1.391),Vector3(1.03,.985,.010),CAB_GLASS if (end>0.)==front else GLASS)
	# 운전실 앞창, 행선 표시 유리, 두 줄의 전조등과 후미등
	var nose := 1. if front else -1.
	# 앞창 둘을 뺀 앞판
	piece(Vector3(nose*8.71,1.6625,0),Vector3(.046,.160,2.56),DARK)
	piece(Vector3(nose*8.71,2.8835,0),Vector3(.046,.308,2.56),DARK)
	for z: float in [-1.2425,0.,1.2425]:
		piece(Vector3(nose*8.71,2.236,z),Vector3(.046,.987,.075 if z else .090),DARK)
	piece(Vector3(nose*8.72,1.346,0),Vector3(.066,.551,2.73),TEAL)
	piece(Vector3(nose*8.732,1.658,0),Vector3(.066,.062,2.73),STRIPE)
	piece(Vector3(nose*8.74,2.91,0),Vector3(.033,.223,1.05),"171d1c")
	piece(Vector3(nose*8.77,2.91,0),Vector3(.024,.081,.55),"e7b468")
	piece(Vector3(nose*8.7,.565,0),Vector3(.19,.46,2.3),DARK)
	for s: float in [-1.,1.]:
		piece(Vector3(nose*8.754,2.236,s*.625),Vector3(.010,.987,1.16),CAB_GLASS)
		span(Vector3(nose*8.794,1.8,s*.95),Vector3(nose*8.794,2.28,s*.47),.025,.025,SEAL)
		piece(Vector3(nose*8.759,1.31,s*.96),Vector3(.083,.26,.55),SEAL)
		piece(Vector3(nose*8.813,1.31,s*.96),Vector3(.037,.15,.344),"fff4ca" if front else "db392a")
	piece(Vector3(-nose*8.85,1.87,0),Vector3(.36,2.34,1.42),SEAL)
	finish_parts()
	for node in get_children():
		var batch := node as MultiMeshInstance3D
		if batch and (batch.multimesh.mesh.surface_get_material(0) as StandardMaterial3D).transparency:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## 가운데가 뚫린 판. hole 을 주면 구멍의 가운데가 그 자리(x, y)에 온다.
func rim(at: Vector3,size: Vector3,gap: Vector2,tint: String,hole := Vector2.INF) -> void:
	var mid := hole if hole.is_finite() else Vector2(at.x,at.y)
	var low := at.y-size.y*.5
	var high := at.y+size.y*.5
	var under := mid.y-gap.y*.5
	var over := mid.y+gap.y*.5
	piece(Vector3(at.x,(low+under)*.5,at.z),Vector3(size.x,under-low,size.z),tint)
	piece(Vector3(at.x,(over+high)*.5,at.z),Vector3(size.x,high-over,size.z),tint)
	for side: float in [-1.,1.]:
		var wide := (size.x-gap.x)*.5
		piece(Vector3(at.x+side*(size.x-wide)*.5,mid.y,at.z),Vector3(wide,gap.y,size.z),tint)

## 속이 빈 차체. 창과 창 사이의 기둥만 남기고 바깥은 크림색, 안쪽은 객실 벽으로 댄다.
func shell(nose: float) -> void:
	const LOW := 1.846
	const HIGH := 2.788
	piece(Vector3(0,.888,0),Vector3(17.4,.125,2.70),FLOOR)
	piece(Vector3(0,3.075,0),Vector3(17.4,.05,2.66),CEILING)
	# 창이 뚫린 자리. 가운데 여덟, 양끝의 문 둘과 창 하나.
	var gaps: Array[Vector2] = []
	for i in 8:
		gaps.append(Vector2((i-3.5)*1.36,1.158))
	for end: float in [-1.,1.]:
		for side: float in [-1.,1.]:
			gaps.append(Vector2(end*6.31+side*.355,.49))
		gaps.append(Vector2(end*7.88,1.03))
	gaps.sort_custom(func(a: Vector2,b: Vector2) -> bool: return a.x<b.x)
	for s: float in [-1.,1.]:
		for skin: Array in [[1.347,.026,CREAM],[1.322,.024,WALL]]:
			var z: float = s*skin[0]
			piece(Vector3(0,(.825+LOW)*.5,z),Vector3(17.4,LOW-.825,skin[1]),skin[2])
			piece(Vector3(0,(HIGH+3.095)*.5,z),Vector3(17.4,3.095-HIGH,skin[1]),skin[2])
			var from := -8.7
			for gap in gaps+[Vector2(8.7,0.)]:
				var to: float = gap.x-gap.y*.5
				piece(Vector3((from+to)*.5,(LOW+HIGH)*.5,z),Vector3(to-from,HIGH-LOW,skin[1]),skin[2])
				from = gap.x+gap.y*.5
	# 앞뒤 끝판. 운전실 쪽은 앞창 높이에서 끊는다.
	piece(Vector3(-nose*8.68,1.96,0),Vector3(.04,2.27,2.66),CREAM)
	piece(Vector3(-nose*8.65,1.96,0),Vector3(.02,2.27,2.64),WALL)
	piece(Vector3(nose*8.68,1.284,0),Vector3(.04,.917,2.66),CREAM)
	piece(Vector3(nose*8.68,2.912,0),Vector3(.04,.365,2.66),CREAM)

## 좌석과 손잡이, 등, 짐 선반. 사람은 태우지 않는다.
func cabin(nose: float) -> void:
	var tubes := {}
	# 등받이가 창턱 위로 올라오는 두 사람짜리 좌석. 가는 쪽을 본다.
	for s: float in [-1.,1.]:
		for i in 12:
			seat(Vector3((i-5.5)*.91,BASE,s*.83))
		# 문 옆 끝 쪽은 벽에 붙은 긴 의자다. 운전실 자리는 비운다.
		bench(Vector3(-nose*7.86,BASE,s*1.10),1.36,s)
		# 짐 선반
		for j in 4:
			tube(tubes,Vector3(0,2.83,s*(1.02+j*.075)),.008,10.9,STEEL,PI*.5)
		for i in 9:
			piece(Vector3((i-4)*1.36,2.84,s*1.16),Vector3(.025,.05,.33),STEEL)
		# 천장의 긴 등
		for i in 5:
			piece(Vector3((i-2)*3.1,CEIL-.022,s*.42),Vector3(2.5,.036,.13),LIT)
		# 손잡이 봉은 통로 위 두 줄이다.
		tube(tubes,Vector3(-nose*.5,2.80,s*.40),.014,14.6,STEEL,PI*.5)
		for i in 7:
			tube(tubes,Vector3((i-3)*2.3-nose*.5,2.925,s*.40),.010,.25,STEEL)
		# 문가의 기둥
		for x: float in [-7.13,-5.49,5.49]:
			tube(tubes,Vector3(nose*x,(BASE+CEIL)*.5,s*.98),.017,CEIL-BASE,STEEL)
	finish_tubes(tubes,10)
	seats()
	straps(nose)
	bulkhead(nose)

## 객실과 운전실 사이 벽. 가운데 문에 창이 있다.
func bulkhead(nose: float) -> void:
	var x := nose*7.24
	for s: float in [-1.,1.]:
		piece(Vector3(x,2.,s*.83),Vector3(.05,2.1,.94),WALL)
		piece(Vector3(x,2.4,s*.29),Vector3(.05,.8,.14),WALL)
	piece(Vector3(x,1.475,0),Vector3(.05,1.05,.72),STEEL)
	piece(Vector3(x,2.925,0),Vector3(.05,.25,.72),WALL)
	piece(Vector3(x,2.4,0),Vector3(.01,.8,.44),GLASS)
	# 운전대와 계기판, 운전석
	piece(Vector3(nose*8.42,1.42,0),Vector3(.46,.94,2.5),"4d5a58")
	piece(Vector3(nose*8.46,1.93,-nose*.62),Vector3(.30,.16,.92),"303836",Basis(Vector3.BACK,nose*.35))
	piece(Vector3(nose*8.26,1.95,-nose*.86),Vector3(.05,.13,.05),SEAL)
	piece(Vector3(nose*7.66,1.42,-nose*.62),Vector3(.42,.12,.46),"38443f")
	piece(Vector3(nose*7.48,1.80,-nose*.62),Vector3(.10,.62,.44),"38443f")

func seat(at: Vector3) -> void:
	chairs.append(Transform3D(Basis.IDENTITY,at))

func bench(at: Vector3,long: float,side: float) -> void:
	# 긴 의자는 같은 옆모습을 벽 쪽으로 돌려 늘인다.
	chairs.append(Transform3D(Basis(Vector3.UP,side*PI*.5)*Basis.from_scale(Vector3(1.,.78,long/.96)),at))

func straps(nose: float) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = .046
	ring.outer_radius = .060
	ring.rings = 18
	ring.ring_segments = 6
	ring.material = part_material(STRAP)
	var spots: Array[Transform3D] = []
	for s: float in [-1.,1.]:
		for i in 34:
			# 문 앞은 촘촘하고 좌석 사이는 드문드문하다.
			var x := (i-16.5)*.42-nose*.5
			if absf(x)<5.2 and i%2:
				continue
			var lean := .10*sin(i*2.4+s)
			var top := Vector3(x,2.80,s*.40)
			var axes := Basis(Vector3.RIGHT,lean)
			piece(top+axes*Vector3(0,-.10,0),Vector3(.022,.20,.006),STRAP,axes)
			spots.append(Transform3D(axes*Basis(Vector3.UP,.5*sin(i*1.7))*Basis(Vector3.RIGHT,PI*.5),top+axes*Vector3(0,-.25,0)))
	many(ring,spots)

func many(shape: Mesh,spots: Array[Transform3D]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = spots.size()
	for i in spots.size():
		batch.set_instance_transform(i,spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	add_child(node)

func seats() -> void:
	# 등받이, 흰 머리받이, 방석, 받침의 옆모습(x 앞, y 위)과 폭의 절반
	var parts := [
		[CLOTH,.45,[[-.20,.40],[-.33,1.06],[-.325,1.13],[-.29,1.165],[-.235,1.155],[-.205,1.10],[-.085,.50],[-.09,.42]]],
		[COVER,.41,[[-.335,1.00],[-.342,1.08],[-.333,1.145],[-.29,1.178],[-.228,1.166],[-.193,1.10],[-.178,1.00],[-.20,1.00]]],
		[CLOTH,.45,[[-.16,.31],[-.16,.44],[.24,.47],[.31,.45],[.33,.40],[.30,.33]]],
		[STEEL,.40,[[-.10,0.],[-.10,.31],[.20,.33],[.14,0.]]]]
	for part: Array in parts:
		var line := PackedVector2Array()
		for p: Array in part[2]:
			line.append(Vector2(p[0],p[1]))
		many(HareSlab.mesh(line,part[1],part_material(part[0])),chairs)
