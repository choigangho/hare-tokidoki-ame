extends "res://world/buildings/Shop.gd"
## 역 남서쪽 경계 밖의 B2416·B2412 지붕. 원래 네 모서리에 맞춰 지지대를 세운다.
const POSTS := [Vector3(186.32,2.97,-22.5),Vector3(175.59,2.95,-10.61),Vector3(155.28,2.88,10.46),
	Vector3(143.,2.94,21.),Vector3(130.,2.90,36.)]
const TREES := [
	["kusu",154.,2.82,17.,.84,.51],["shrub",151.,2.81,21.,1.42,1.2],
	["kaki",149.,2.79,24.,.94,-.22],["kusu",143.,2.78,30.,1.19,1.6],
	["kaki",136.,2.95,38.,1.23,.47],["shrub",133.,2.94,40.,1.35,-.83],
	["kusu",157.,2.88,25.,1.26,-1.23],["kaki",149.,2.89,32.,.94,.18],
	["kusu",161.,2.82,35.,1.19,.72],["kaki",170.,2.55,13.,1.05,-.45],
	["shrub",117.,2.96,26.,1.3,-.73],["kusu",120.,2.97,23.,1.15,-.61],
	["kaki",129.,3.05,15.,.98,.62],["kusu",137.,3.1,7.,1.03,2.61],
	["kusu",113.,2.88,28.,.91,1.09]]
const FRAME := "586764"
const TRIM := "8b9a94"
const BASE := "98948b"
const GREEN := "32625f"
const FRONT := Vector3(154.4,0,10.92)
const BACK := Vector3(157.25,0,12.12)
const END := Vector3(127.08,0,40.05)
const FAR := Vector3(129.07,0,42.11)

func support(low: Vector3,high: Vector3) -> void:
	piece((low+high)*.5,Vector3(.113,high.y-low.y,.113),FRAME)
	piece(low+Vector3.UP*.18,Vector3(.265,.44,.265),BASE)

func canopy(a: Vector3,b: Vector3,c: Vector3,d: Vector3,count: int,deck: float,roof: float) -> void:
	var along := a.direction_to(c)
	var normal := along.cross(Vector3.UP)
	for edge: Array in [[a,c],[b,d]]:
		var start: Vector3 = edge[0]
		var end: Vector3 = edge[1]
		span(start+Vector3.UP*roof,end+Vector3.UP*roof,.125,.241,GREEN)
		span(start+Vector3.UP*(roof+.138),end+Vector3.UP*(roof+.138),.148,.046,TRIM)
	for i in count+1:
		var t := lerpf(.024,.976,float(i)/count)
		var front := a.lerp(c,t)-normal*.22
		var rear := b.lerp(d,t)+normal*.18
		var up := Vector3.UP*(roof-.173)
		span(front+up,rear+up,.12,.148,FRAME)
		support(rear+Vector3.UP*(deck-.06),rear+up)
		span(rear+up-Vector3.UP*.89,rear.lerp(front,.39)+up,.066,.077,TRIM)
		if i%2==0:
			support(front+Vector3.UP*(deck-.06),front+up)
		if i<count:
			var next := b.lerp(d,lerpf(.024,.976,float(i+1)/count))+normal*.18
			for h: float in [.4,.97]:
				span(rear+Vector3.UP*(deck+h),next+Vector3.UP*(deck+h),.057,.058,TRIM)

func build(wood: Texture2D) -> void:
	timber = wood
	load_type()
	canopy(FRONT,BACK,END,FAR,12,3.07,5.8)
	var axis := FRONT.direction_to(END)
	var frame := Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var origin := (FRONT+BACK)*.5+Vector3.UP*3.07
	var mid := origin+axis*20.14
	piece(mid-Vector3.UP*.338,Vector3(40.48,.676,2.78),BASE,frame)
	for i in 12:
		var place := mid+axis*((i-5.5)*3.19)
		piece(place+Vector3.UP*.005,Vector3(.064,.012,2.32),PAPER,frame)
		if i%3==0:
			piece(place+Vector3.UP*2.49,Vector3(1.21,.078,.2),PAPER,frame)
	var sign_at := origin+axis*3.12+frame.z*1.49+Vector3.UP*2.63
	piece(sign_at,Vector3(4.76,.73,.19),GREEN,frame)
	letter("駅 南 口　駐 輪 場",sign_at+frame.z*.101,.389,PAPER,atan2(frame.z.x,frame.z.z))
	var corner := Vector3(111.82,0,31.12)
	var last := Vector3(107.19,0,36.32)
	canopy(corner,Vector3(113.06,0,32.21),last,Vector3(108.43,0,37.54),2,3.,5.84)
	var bench := corner.lerp(last,.5)-frame.z*.92+Vector3.UP*3.
	piece(bench-Vector3.UP*.365,Vector3(6.91,.73,1.68),BASE,frame)
	for side: float in [-1.,1.]:
		var seat := bench+axis*side*1.57
		piece(seat+Vector3.UP*.44,Vector3(2.46,.104,.53),"946144",frame)
		for dx: float in [-.9,.9]:
			piece(seat+axis*dx+Vector3.UP*.2,Vector3(.148,.4,.38),FRAME,frame)
	sea_shop()
	finish_parts()
	parked(origin,frame)

# 원경에서 자전거마다 따로 그리지 않도록 하나의 메시를 공유한다.
func parked(origin: Vector3,frame: Basis) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var path := ProjectSettings.globalize_path("res://assets/props/SM_P_bicycle.glb").simplify_path()
	if doc.append_from_file(path,state)!=OK:
		push_error("[town] 역 남쪽 자전거 읽기 실패")
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = (state.get_meshes()[0] as GLTFMesh).mesh.get_mesh()
	var shades := {"P_tire":"353739","P_chrome":"9a9b97","P_bike_frame":"596e71","P_saddle":"423c39",
		"P_grip":"363839","P_basket":"787b78","P_rack":"898d8d","P_fender":"999e9a"}
	for i in batch.mesh.get_surface_count():
		var kind := batch.mesh.surface_get_material(i).resource_name
		batch.mesh.surface_set_material(i,part_material(shades.get(kind,TRIM)))
	var spaces := [1,2,4,5,6,8,9,12,13,14,15,17,20,21,25,27,28,31,32,33,36,37,39,42,43,44,46,47]
	batch.instance_count = spaces.size()
	for i in spaces.size():
		var slot: int = spaces[i]
		var at := origin+frame.x*(.22+slot*.814)+frame.z*(.18*sin(slot*4.3))
		var turn := PI*.5+.133*cos(slot*1.58)+(PI if slot%5==0 else 0.)
		batch.set_instance_transform(i,Transform3D(frame*Basis(Vector3.UP,turn),at))
	var bikes := MultiMeshInstance3D.new()
	bikes.multimesh = batch
	bikes.visibility_range_end = 92.
	add_child(bikes)

# B2417의 짧은 유리 전면 두 칸. 골목 끝 바다가 보이도록 측면에는 간판을 내밀지 않는다.
func sea_shop() -> void:
	var center := Vector3(165.795,2.8,3.505)
	var right := Vector3(-5.37,0,5.83).normalized()
	var face := right.cross(Vector3.UP)
	var frame := Basis(right,Vector3.UP,face)
	var turn := atan2(face.x,face.z)
	piece(center+Vector3.UP*3.663+face*.26,Vector3(7.79,1.019,.153),"345e71",frame)
	for y: float in [3.222,4.104]:
		piece(center+Vector3.UP*y+face*.35,Vector3(7.67,.027,.042),PAPER,frame)
	letter("浜 凪　鮮 魚 店",center+Vector3.UP*3.65+face*.355,.53,PAPER,turn,83.)
	for side: float in [-1.,1.]:
		var eye := center+Vector3.UP*3.66+face*.364+right*side*2.86
		for dy: float in [-1.,1.]:
			span(eye+right*.71,eye+right*.14+Vector3.UP*.196*dy,.052,.052,PAPER)
			span(eye+right*.14+Vector3.UP*.196*dy,eye-right*.67-Vector3.UP*.15*dy,.052,.052,PAPER)
		piece(eye+right*.336,Vector3(.066,.066,.046),PAPER,frame)
	for x: float in [-3.8,0.,3.8]:
		piece(center+right*x+Vector3.UP*1.61+face*.159,Vector3(.113,3.13,.21),GREEN,frame)
	for i in 3:
		piece(center-right*1.742+Vector3.UP*(.06+i*.094)+face*(.83-i*.323),Vector3(2.13,.123+i*.21,.348),BASE,frame)
	for i in 6:
		var p := center-right*(.46+.518*i)+face*.761+Vector3.UP*2.287
		piece(p,Vector3(.491,.812,.025),"426f7e",frame)
		letter(["海","の","幸","・","浜","凪"][i],p+face*.024,.325,PAPER,turn,55.)
	var table := center+right*1.76+face*.58
	piece(table+Vector3.UP*.744,Vector3(2.87,.115,.693),TRIM,frame)
	for dx: float in [-1.21,1.21]:
		piece(table+right*dx+Vector3.UP*.312,Vector3(.131,.839,.581),FRAME,frame)
	for j in 4:
		var box := table+right*(j-.5*3.)*.687+Vector3.UP*.903
		piece(box,Vector3(.625,.228,.53),PAPER,frame)
		piece(box+Vector3.UP*.112,Vector3(.654,.046,.556),"f7f3e4",frame)
		piece(box+face*.268,Vector3(.301,.078,.013),"4a757f",frame)
