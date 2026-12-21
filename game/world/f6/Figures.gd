extends Node3D
## Jointed silhouettes. Local front is +Z, with the feet fixed to the landing.
const HAIR := "292634"
const SKIN := "e8b392"
const CLOTH := "1e1e28"
const INK := "272632"
var maker: Node
var torso: Node3D
var head: Node3D
var sleeve: Node3D
var forearm: Node3D
var arm: Node3D
var wrist: Node3D
var hem: Node3D
var umbrella: Node3D
var kitten: Node3D
var tail: Array[Node3D] = []


func joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

func oval(parent: Node3D,at: Vector3,size: Vector3,color: String) -> Node3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 12
	shape.rings = 7
	var node: Node3D = maker.part(parent,shape,at,color)
	node.scale = size
	return node

func taper(parent: Node3D,at: Vector3,top: float,bottom: float,h: float,color: String,thin := 1.) -> Node3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = 16
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = h
	var node: Node3D = maker.part(parent,shape,at,color)
	node.scale.z = thin
	return node

# UV.y follows the strand from crown to tip, or the skirt waist to hem.
func ring_point(k: int,j: int,lock: int) -> Vector3:
	var a := TAU*k/64.
	if lock<0:
		var r := (.119+.129*j)*(1.+.043*cos(16.*a))
		return Vector3(r*sin(a),-.137-.398*j,.76*r*cos(a))
	var v := j/12.
	if lock>=7:
		var sign_x := -1. if lock==7 else 1.
		var x_front := sign_x*(.093+.026*sin(PI*v)+.021*v)
		var z_front := .016+.161*smoothstep(.06,.45,v)
		var width_front := .033*(1.-.92*pow(v,4))
		return Vector3(x_front+width_front*sin(a),.553-v*(.549 if lock==7 else .51),z_front+width_front*.59*cos(a))
	var side := (lock-3)/3.
	var width := .053*(1.-.84*pow(v,5))
	var x := side*(.088+.102*smoothstep(0.,.62,v))
	var z := -.092-.112*smoothstep(.14,.64,v)+.06*side*side
	if lock==0 or lock==6:
		z = -.017-.07*smoothstep(.21,.68,v)
		x = side*(.108+.115*smoothstep(.15,.75,v))
		width *= .72
	return Vector3(x+width*sin(a),.18-(.593-.049*side*side)*v+.014*cos(a)*v,.041*cos(a)+z)

func fabric(parent: Node3D,lock: int,color: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 1 if lock<0 else 12
	var stride := 1 if lock<0 else 8
	for j in rows:
		for k in range(0,64,stride):
			for index in [0,2,1,1,2,3]:
				var x: int = k+(index%2)*stride
				var y: int = j+(index>>1)
				st.set_uv(Vector2(x/64.,float(y)/rows))
				st.add_vertex(ring_point(x,y,lock))
	st.generate_normals()
	maker.part(parent,st.commit(),Vector3.ZERO,color)

func uniform() -> void:
	fabric(hem,-1,"484451")
	taper(torso,Vector3(0,.064,0),.181,.17,.441,CLOTH,.78)
	taper(torso,Vector3(0,-.133,0),.174,.169,.056,"24242d",.79)
	oval(torso,Vector3(0,.265,0),Vector3(.404,.164,.283),CLOTH)
	taper(torso,Vector3(0,.367,0),.055,.064,.154,SKIN)
	taper(torso,Vector3(0,.344,0),.076,.102,.06,"fff7e6")
	# Shirt triangle, two pointed collar tips and a bottle-green ribbon.
	var shirt := SurfaceTool.new()
	shirt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-.112,.321,.119),Vector3(.112,.321,.119),Vector3(0,.136,.15)]:
		shirt.add_vertex(p)
	shirt.generate_normals()
	maker.part(torso,shirt.commit(),Vector3.ZERO,"fff7e6")
	for side: float in [-1.,1.]:
		var collar := BoxMesh.new()
		collar.size = Vector3(.076,.074,.02)
		var tip: Node3D = maker.part(torso,collar,Vector3(side*.058,.312,.137),"fffaef")
		tip.rotation.z = side*.55
		oval(torso,Vector3(.044*side,.289,.16),Vector3(.103,.071,.05),"19574e").rotation.z = side*.26
		var ribbon := BoxMesh.new()
		ribbon.size = Vector3(.041,.087,.012)
		var end: Node3D = maker.part(torso,ribbon,Vector3(side*.028,.234,.161),"22483f")
		end.rotation.z = .34*side
	oval(torso,Vector3(0,.282,.182),Vector3(.042,.048,.041),"347569")
	for i in 5:
		oval(torso,Vector3(0,.113-.056*i,.138),Vector3(.017,.017,.013),"514c50")
	fabric(torso,7,"3c303d")
	fabric(torso,8,"3c303d")
	for i in 7:
		fabric(head,i,"322934" if i%2 else "392e38")

func build(scene: Node) -> void:
	maker = scene
	var woman := joint(self,Vector3(-3.94,1.625,-2.14))
	woman.rotation.y = .88
	for side: float in [-1.,1.]:
		var ankle := joint(woman,Vector3(.082*side,0,side*.044))
		ankle.rotation.y = side*.19
		oval(ankle,Vector3(0,.055,.045),Vector3(.113,.109,.236),HAIR)
		taper(ankle,Vector3(0,.315,0),.055,.035,.55,INK)
		taper(ankle,Vector3(0,.23,0),.05,.037,.285,"34323d")
	torso = joint(woman,Vector3(0,1,0))
	hem = joint(torso,Vector3(0,.045,0))
	head = joint(torso,Vector3(0,.395,0))
	oval(head,Vector3(0,.093,.014),Vector3(.207,.26,.204),SKIN)
	oval(head,Vector3(0,.126,-.038),Vector3(.245,.277,.228),HAIR)
	oval(head,Vector3(.003,.194,.018),Vector3(.243,.15,.231),HAIR).rotation.z = -.18
	uniform()
	for side: float in [-1.,1.]:
		oval(head,Vector3(.094*side,.103,.029),Vector3(.044,.184,.111),HAIR)
	sleeve = joint(torso,Vector3(-.186,.275,0))
	taper(sleeve,Vector3(0,-.14,0),.065,.052,.283,CLOTH)
	forearm = joint(sleeve,Vector3(0,-.27,0))
	taper(forearm,Vector3(0,-.113,0),.051,.064,.215,CLOTH)
	taper(forearm,Vector3(0,-.215,0),.054,.045,.047,"24242d")
	oval(forearm,Vector3(0,-.26,0),Vector3(.077,.129,.075),SKIN)
	arm = joint(torso,Vector3(.186,.272,0))
	taper(arm,Vector3(0,-.145,0),.066,.054,.289,CLOTH).rotation.x = -.12
	wrist = joint(arm,Vector3(0,-.28,.03))
	taper(wrist,Vector3(0,0,.104),.058,.049,.218,CLOTH).rotation.x = PI*.5
	taper(wrist,Vector3(0,0,.201),.049,.049,.044,"24242d").rotation.x = PI*.5
	oval(wrist,Vector3(0,0,.23),Vector3(.074,.088,.099),SKIN)
	umbrella = joint(wrist,Vector3(0,0,.23))
	umbrella.rotation.z = .085
	taper(umbrella,Vector3(0,.417,0),.009,.009,1.006,HAIR)
	var canopy := joint(umbrella,Vector3(-.03,.898,-.04))
	taper(canopy,Vector3.ZERO,.16,.58,.147,"e29335")
	taper(canopy,Vector3(0,.088,0),.018,.165,.035,"ffc464")
	taper(canopy,Vector3(0,-.085,0),.58,.594,.024,"c8602d")
	# A seated cat in the raised bed, facing the stairs.
	var cat := joint(self,Vector3(-2.11,.93,-.81))
	cat.rotation.y = -.03
	oval(cat,Vector3(0,.16,0),Vector3(.21,.338,.234),HAIR)
	for x: float in [-.046,.046]:
		oval(cat,Vector3(x,.092,.088),Vector3(.064,.19,.061),HAIR)
		oval(cat,Vector3(x,.027,.112),Vector3(.064,.054,.076),PLAIN)
	kitten = joint(cat,Vector3(0,.324,.043))
	oval(kitten,Vector3.ZERO,Vector3(.217,.174,.173),HAIR)
	for x: float in [-.071,.071]:
		taper(kitten,Vector3(x,.086,0),0.,.045,.109,HAIR,.72).rotation.z = -x*3.
	var base := joint(cat,Vector3(0,.073,-.065))
	for i in 10:
		base = joint(base,Vector3(0,0,-.034))
		oval(base,Vector3.ZERO,Vector3(.039,.039,.068),HAIR if i<8 else PLAIN)
		tail.append(base)

const PLAIN := "f6dfb6"

func animate(t: float,wind: float,raining: bool) -> void:
	var breath := sin(t*1.96)
	var sway := sin(.74*t)
	var gesture := smoothstep(.49,.95,sin(.52*t-.3)+.14*sin(t*1.26))
	torso.rotation.y = .16*sin(t*.47)+.14*sin(t*.31)
	torso.rotation.z = .042*sway
	torso.position = Vector3(.034*sway,1.+.004*breath,0)
	head.rotation = Vector3(.13+.12*sin(t*.94)+.1*gesture,.38*sin(.67*t)-.11,.035*breath)
	sleeve.rotation = Vector3(-.11-.64*gesture,0,-.12-.12*gesture)
	forearm.rotation = Vector3(-.22-1.88*gesture,0,.48*gesture)
	hem.rotation = Vector3(.032*sin(t*2.)*wind,0,.039*sin(t*2.45)*wind)
	wrist.rotation.x = 0. if raining else 1.23+.08*sway
	arm.rotation.z = .015 if raining else .14+.035*breath
	umbrella.visible = raining
	kitten.rotation.y = .89*sin(t*.86)+.17*sin(3.*t)
	kitten.rotation.z = .14*cos(t*1.55)
	for i in tail.size():
		tail[i].rotation.y = .115+.14*sin(t*2.-.32*i)
		tail[i].rotation.x = .105+.115*cos(t*1.7-.32*i)
