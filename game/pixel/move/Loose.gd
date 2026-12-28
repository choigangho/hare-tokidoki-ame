extends Node3D
## 가벼운 상자와 고깔. 스쿠터나 날아온 상대에 부딪히면 굴러간다.
var game: Node3D
var all: Array[Dictionary] = []

func _ready() -> void:
	var dice := RandomNumberGenerator.new(); dice.seed = 9
	for s: Array in [[-20,63.4],[-19.2,63.6],[-19.6,63.5,.62],[2.,60.4],[2.9,60.6],[2.4,60.5,.62],[3.6,60.2],[22,63.8],[22.8,63.6],[-6.,39.],[-5.2,39.4],[24.,-3.3],[24.8,-3.4],[24.4,-3.35,.62],[-23.,3.4],[-23.8,3.3]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.62,.6,.56); m.mesh = b; m.material_override = game.yard.color("b3895f"); add_child(m)
		var p := Vector3(s[0],0,s[1]); p.y = game.yard.ground(p,20.)+.3+(s[2] if s.size()>2 else 0.)
		m.position = p; m.rotation.y = dice.randf()*.7
		all.append({"node":m,"v":Vector3.ZERO,"w":Vector3.ZERO,"on":false})
	for i in 9:
		var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .03; c.bottom_radius = .17; c.height = .6; m.mesh = c; m.material_override = game.yard.color("d9743a"); add_child(m)
		m.position = Vector3(40.5+(i%2)*2.4,0,12.+i*4.6); m.position.y = game.yard.ground(m.position,20.)+.3
		all.append({"node":m,"v":Vector3.ZERO,"w":Vector3.ZERO,"on":false})

func tick(d: float) -> void:
	if d<=0.: return
	var s: Node3D = game.scooter
	for q in all:
		var m: MeshInstance3D = q.node
		var hit := Vector3.ZERO
		if absf(s.v)>2. and Vector2(m.position.x-s.position.x,m.position.z-s.position.z).length()<.85 and absf(m.position.y-s.position.y)<1.6: hit = Vector3(sin(s.way),0,cos(s.way))*s.v*.95+(m.position-s.position)*3.
		for f: Node3D in game.foes:
			if f.state=="fly" and f.position.distance_to(m.position)<1.2: hit = f.speed*.8
		if hit!=Vector3.ZERO and q.v.length()<hit.length()*.6:
			q.v = hit+Vector3(0,hit.length()*.28+1.2,0); q.w = Vector3(hit.z,hit.x*.4,-hit.x)*.7; q.on = true
			game.sound("clack",m.position,-7.,.7); game.fx.dust(m.position,3,1.,.4); game.shake(.14)
		if not q.on: continue
		q.v.y -= 19.*d; m.position += q.v*d
		if q.w.length()>.05: m.basis = Basis(q.w.normalized(),q.w.length()*d)*m.basis
		var r: Array = game.yard.push(m.position,.3); m.position = r[0]
		if r[1]!=Vector3.ZERO: q.v = q.v.bounce(r[1])*.45
		var g: float = game.yard.ground(m.position,m.position.y)+.28
		if m.position.y<g:
			m.position.y = g; if q.v.y<-2.: game.sound("thud",m.position,-14.,1.6)
			q.v = Vector3(q.v.x*.7,-q.v.y*.35 if q.v.y<-1.5 else 0.,q.v.z*.7); q.w *= .6
			if q.v.length()<.5: q.v = Vector3.ZERO; q.w = Vector3.ZERO; q.on = false; m.rotation = Vector3(snappedf(m.rotation.x,PI*.5),m.rotation.y,snappedf(m.rotation.z,PI*.5))
