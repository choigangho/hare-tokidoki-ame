extends MeshInstance3D
## 앞치마 한 장. 점 스물넷을 천처럼 풀어 다리와 몸짓을 따라 늘어지고 펄럭인다.
const W := 6
const H := 6
var body: Node3D
var now: Array[Vector3] = []
var was: Array[Vector3] = []
var shape := ImmediateMesh.new()

func _ready() -> void:
	mesh = shape
	var m := StandardMaterial3D.new(); m.albedo_color = Color.WHITE; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = .85
	m.albedo_texture = load("res://pixel/move/apron.png") if ResourceLoader.exists("res://pixel/move/apron.png") else ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://pixel/move/apron.png")))
	material_override = m

func pins() -> Array[Vector3]:
	var all: Array[Vector3] = []
	var hip: Transform3D = body.puppet.whole("pelvis")*body.puppet.rest[body.puppet.bone.pelvis].affine_inverse()
	for i in W:
		var a := lerpf(-1.35,1.35,i/(W-1.))
		all.append(hip*Vector3(sin(a)*.185,.985,cos(a)*.16-.005))
	return all

func tick(delta: float) -> void:
	var top := pins()
	if now.is_empty() or now[0].distance_to(top[0])>1.5:
		now.clear()
		for j in H:
			for i in W: now.append(top[i]+Vector3(0,-j*.1,0))
		was = now.duplicate()
	if delta>0.:
		var balls := []
		for side: String in ["l","r"]:
			var a: Vector3 = body.puppet.spot("thigh_"+side); var b: Vector3 = body.puppet.spot("calf_"+side); var c: Vector3 = body.puppet.spot("foot_"+side)
			for k: float in [.15,.45,.75,1.]: balls.append([a.lerp(b,k),.105-.02*k])
			balls.append([b.lerp(c,.35),.08])
		var bits := maxi(1,int(ceil(delta/.009)))
		var h := delta/bits
		for n in bits:
			for k in range(W,now.size()):
				var v := (now[k]-was[k])*.985
				was[k] = now[k]
				now[k] += v.limit_length(.14)+Vector3(0,-9.8,0)*h*h
			for i in W: now[i] = top[i]; was[i] = top[i]
			for loop in 3:
				for j in H:
					for i in W:
						var k := j*W+i
						if j<H-1: tie(k,k+W,.105,j==0)
						if i<W-1: tie(k,k+1,.082+j*.004,j==0,j==0)
				for k in range(W,now.size()):
					for b: Array in balls:
						var d: Vector3 = now[k]-b[0]
						if d.length()<b[1]: now[k] = b[0]+d.normalized()*b[1]
					var floor_at: float = body.position.y-.0
					if now[k].y<floor_at+.01 and body.state!="fly": now[k].y = floor_at+.01
	shape.clear_surfaces()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in H-1:
		for i in W-1:
			for q: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var x := i+q.x; var y := j+q.y
				var du := now[y*W+mini(x+1,W-1)]-now[y*W+maxi(x-1,0)]; var dv := now[mini(y+1,H-1)*W+x]-now[maxi(y-1,0)*W+x]
				shape.surface_set_normal(dv.cross(du).normalized())
				shape.surface_set_uv(Vector2(1.-x/(W-1.),y/(H-1.)))
				shape.surface_add_vertex(now[y*W+x])
	shape.surface_end()

func tie(a: int,b: int,long: float,held: bool,both := false) -> void:
	if both: return
	var d := now[b]-now[a]
	var l := d.length()
	if l<.0001: return
	var fix := d*(1.-long/l)
	if held: now[b] -= fix
	else: now[a] += fix*.5; now[b] -= fix*.5
