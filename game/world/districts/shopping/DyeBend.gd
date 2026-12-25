extends "res://world/nature/BankPlants.gd"
## 염색 공방 맞은편의 두 벽면. 계단 옆에는 기초가 드러나고 아래 굽이에는 화분이 남는다.
const BASE := Vector3(130.95,27.45,-100.54)
const RUN := Vector3(6.,0.,-4.11)
# 고갯길에서 계단을 내려와 돌아서는 자리를 비운다. 기단과 충돌 경계를 같이 물린다.
const LANDING := .32
const POST := Vector3(4.38,0.,1.06)

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"stone":["b8a688"],
	"painted":["4f665c"],
	"old_wood":["815139"]}

static func frame() -> Transform3D:
	var axis := RUN.normalized()
	return Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),BASE)

static func blocked(at: Vector2) -> bool:
	var p := frame().affine_inverse()*Vector3(at.x,BASE.y,at.y)
	if Vector2(p.x-POST.x,p.z-POST.z).length_squared()<.30*.30:
		return true
	return p.x>LANDING-.22 and p.x<RUN.length()+.14 and p.z>-.1 and p.z<1.117

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint=="bank":
		var bay := preload("res://world/districts/hillside/BayLane.gd").new()
		var stone := bay.diamond_bank()
		bay.free()
		return stone
	return super.part_material(tint)

func high_bank() -> void:
	# 석축 앞면과 위의 집은 west/CornerHome.gd가 짓고 여기서는 속을 채운다.
	var length_m := RUN.length()-LANDING
	var mid := LANDING+length_m*.5
	piece(Vector3(mid,-.36,.466),Vector3(length_m,2.71,.821),"bank",Basis(Vector3.RIGHT,-.064))
	var tubes := {}
	tube(tubes,POST+Vector3.UP*1.95,.078,6.35,"5f4a40")
	tube(tubes,POST-Vector3.UP*.42,.099,1.59,"5b605f")
	for h: float in [.41,1.37,1.73,3.59,4.95]:
		tube(tubes,POST+Vector3.UP*h,.09,.052,"414341")
	finish_tubes(tubes)
	for hook: Vector3 in [Vector3(.73,2.72,.159),Vector3(6.53,2.61,.13)]:
		piece(hook,Vector3(.055,.071,.357),"454442")
		span(POST+Vector3.UP*4.99,hook,.014,.016,"343333")

func ledge(upper: bool) -> void:
	var along := (RUN if upper else Vector3(7.38,0,-2.29)).normalized()
	basis = Basis(along,Vector3.UP,along.cross(Vector3.UP))
	position = BASE if upper else Vector3(136.95,27.45,-104.65)
	if upper:
		high_bank()
	finish_parts()

func trough(x: float,z: float,width: float,plant: ArrayMesh) -> void:
	var center := Vector3(x,0,z)
	for side: float in [-1.,1.]:
		piece(center+Vector3(side*(width*.5-.078),.033,0),Vector3(.092,.078,.31),"514438")
		piece(center+Vector3(0,.156,side*.134),Vector3(width,.201,.028),"815139")
		piece(center+Vector3(side*(width*.5-.016),.156,0),Vector3(.032,.201,.24),"6b4633")
	piece(center+Vector3(0,.13,0),Vector3(width-.06,.152,.25),"46372c")
	var count := ceili(width/.33)
	for i in count:
		var bush := MeshInstance3D.new()
		bush.mesh = plant
		bush.position = center+Vector3(width*((i+.5)/count-.5),.197,0)
		bush.rotation.y = leaves.rng.randf()*TAU
		bush.scale = Vector3.ONE*leaves.rng.randf_range(.69,1.02)
		add_child(bush)

# 좁아지는 갓돌의 앞선에 맞춰 줄기마다 시작 깊이를 바꾼다.
func spill(x: float,z: float,slope: float,count: int,drop: float) -> void:
	for i in count:
		var t := (i+.5)/count
		var dx := (t-.5)*count*.097
		var root := Vector3(x+dx,.015,z+dx*slope+.012)
		var length_m := drop*(.38+.62*sin(PI*t))*leaves.rng.randf_range(.46,1.14)
		tendril(self,root,length_m,leaves.rng.randf()*TAU,true)
