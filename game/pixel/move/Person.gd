extends "res://pixel/move/Fighter.gd"
## 동네 사람. 서 있거나 정해 둔 길을 오가고, 말을 걸면 돌아보고, 스쿠터가 오면 비켜선다. 옷과 머리는 덩어리로만.
var look := {}                 # shirt pants skin hair skirt apron hat
var path: Array[Vector3] = []
var leg := 0
var pace := 1.15
var pause := 0.
var talking := false
var home := 0.
var hop := 0.
var hop_way := Vector3.ZERO
var idle := "Idle_Loop"
var still := false
var nod := 0.

func _ready() -> void:
	good = true
	super()
	home = yaw
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = .85
	var skin_c := Color(look.get("skin","d8ac8c")); var top := Color(look.get("shirt","8a93a8")); var low := Color(look.get("pants","4b4a55")); var short: bool = look.get("short",false)
	puppet.dress(func(p: Vector3) -> Color:
		var x := absf(p.x)
		if x>.72 or (short and x>.38): return skin_c
		if p.y>1.5 and x<.2: return skin_c
		if p.y<.085: return Color("3a3436")
		if p.y<.95: return low if not look.has("skirt") or p.y>.6 else skin_c
		return top,m)
	var hair := StandardMaterial3D.new(); hair.albedo_color = Color(look.get("hair","2b2422")); hair.roughness = .8
	var cap := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .122; s.height = .25; cap.mesh = s; cap.material_override = hair; cap.position = Vector3(0,1.75,-.04); cap.scale = Vector3(1,.98,1.03); puppet.wear("Head",cap)
	if look.has("bun"): var b := cap.duplicate(); b.scale = Vector3.ONE*.42; b.position = Vector3(0,1.8,-.14); puppet.wear("Head",b)
	if look.has("hat"):
		var h := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .115; c.bottom_radius = .128; c.height = .09; h.mesh = c; var hm := StandardMaterial3D.new(); hm.albedo_color = Color(look.hat); h.material_override = hm; h.position = Vector3(0,1.81,-.01); puppet.wear("Head",h)
	for q: String in ["skirt","apron"]:
		if look.has(q):
			var k := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .155; c.bottom_radius = .25 if q=="skirt" else .2; c.height = .5; c.cap_bottom = false; k.mesh = c
			var km := StandardMaterial3D.new(); km.albedo_color = Color(look[q]); km.cull_mode = BaseMaterial3D.CULL_DISABLED; k.material_override = km; k.position = Vector3(0,.78,0.01); k.scale = Vector3(1.12,1,.95); puppet.wear("pelvis",k)
	puppet.at = randf()*0.+float(name.hash()%100)*.03
	puppet.use(idle,.0)

func live(delta: float) -> void:
	var nagi: Node3D = game.nagi
	var far := position.distance_to(nagi.position)
	puppet.gaze = nagi.position+Vector3(0,1.6,0) if (far<4. or talking) else Vector3.INF
	nod = maxf(0.,nod-delta)
	puppet.lean = Vector3(sin(clampf(nod/.9,0.,1.)*PI)*.42,0,0)
	speed.x = 0.; speed.z = 0.
	if still: return
	var s: Node3D = game.scooter
	if hop<=0. and s.v>6. and not game.fighting:
		var to := position-s.position; to.y = 0.
		var go := Vector3(sin(s.way),0,cos(s.way))
		if to.length()<9. and to.normalized().dot(go)>.86:
			hop = .75; var side := go.cross(Vector3.UP); hop_way = side*(1. if side.dot(to)>0. else -1.); game.sound("cloth",position,-6.)
	if hop>0.:
		hop -= delta
		speed.x = hop_way.x*4.6*hop; speed.z = hop_way.z*4.6*hop
		face(s.position,delta,14.); puppet.use("Jump_Loop",.1,1.); pause = 1.4
		return
	if game.fighting and far<11.:
		var away := (position-nagi.position); away.y = 0.; away = away.normalized()
		face(position+away,delta); speed.x = away.x*4.; speed.z = away.z*4.; puppet.use("Jog_Fwd_Loop",.2,1.15); return
	if talking: face(nagi.position,delta,7.); return
	pause -= delta
	if path.is_empty() or pause>0.:
		if path.is_empty(): yaw = lerp_angle(yaw,home,1.-exp(-delta*3.))
		puppet.use(idle,.3); return
	var to := path[leg]-position; to.y = 0.
	if to.length()<.3: leg = (leg+1)%path.size(); pause = 1.6 if leg%2==0 else 0.; return
	# 서 있는 사람과 고양이는 넉넉히 돌아서 간다
	var goal: Vector3 = path[leg]; var go := to.normalized(); var side := go.cross(Vector3.UP)
	for o: Array in [[nagi.position,2.6 if nagi.state=="cine" else 1.3],[game.life.cat.position,1.1]]:
		var off: Vector3 = o[0]-position; off.y = 0.
		var along := off.dot(go)
		if along>-.6 and along<o[1]*2. and absf(off.dot(side))<o[1]: goal = position+go*1.5+Vector3(0,0,-signf(position.z)*1.)*(o[1]-absf(off.dot(side))+.3)
	face(goal,delta,5.); speed.x = ahead().x*pace; speed.z = ahead().z*pace; puppet.use("Walk_Loop",.25,pace/1.42/size)

func talk(on: bool) -> void:
	talking = on
	puppet.use("Idle_Talking_Loop" if on else idle,.3)

func take(_kind: String,_way: Vector3,_pain: float,_hold: float) -> void: pass
