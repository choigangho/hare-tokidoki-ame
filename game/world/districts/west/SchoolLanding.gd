extends RefCounted
## 학교 위 세 갈래. 위쪽 두 길 사이의 바위와 가로등은 보행면 밖에 둔다.
const LAMP := Vector3(158.99,41.04,-206.69)
const POST := Vector3(158.77,41.04,-207.58)
const BOARD := Vector3(157.12,41.78,-206.16)

static func build(hill: HareHill,rock: Texture2D) -> void:
	hill.wall_boundary(PackedVector3Array([BOARD, LAMP, POST]))
	if DisplayServer.get_name()=="headless":
		return
	var parts := {}
	for row: Array in [[.155,.19,.39],[.36,.153,.08],[.475,.119,.19],[.593,.107,.062],
			[2.44,.063,3.72],[4.29,.11,.085],[4.44,.188,.224],[4.59,.228,.075]]:
		hill.tube(parts,LAMP+Vector3.UP*row[0],row[1],row[2],"e8e0ca" if row[0]==4.44 else "be8478")
	hill.tube(parts,POST+Vector3.UP*3.28,.113,7.02,"a3a5a2")
	for h: float in [1.1,1.95,3.8,4.04,5.2,5.6]:
		hill.tube(parts,POST+Vector3.UP*h,.122,.034,"575855")
	# 지붕을 넘기 전 계단 널담 바깥에서 한 번 받쳐 전선이 처마를 관통하지 않게 한다.
	var relay := Vector3(165.69,45.68,-202.09)
	hill.tube(parts,relay-Vector3.UP*5.77,.104,12.48,"9a9a94")
	for h: float in [0.,.22,.44]:
		hill.tube(parts,relay-Vector3.UP*h,.125,.036,"575855")
	hill.finish_tubes(parts,14)
	hill.span(POST+Vector3.UP*3.7,POST+Vector3(-.43,3.88,.19),.054,.054,"575855")
	hill.piece(POST+Vector3(-.55,3.87,.24),Vector3(.51,.099,.165),"a3a5a2",Basis(Vector3.UP,.41))
	for i in 3:
		var a := POST+Vector3.UP*(5.6-.27*i)
		var mid := relay-Vector3.UP*(.22*i)
		var end := preload("res://world/districts/school/SchoolLine.gd").POSTS[3]+Vector3.UP*float([8.31,7.24,6.11][i])
		cable(hill,a,mid,.23)
		cable(hill,mid,end,.39)
	var frame := Basis(Vector3.UP,.68)
	for side: float in [-1,1]:
		hill.piece(BOARD+frame.x*side*.174+Vector3.UP*.51,Vector3(.036,1.27,.045),"bbbdb7",frame)
	hill.piece(BOARD+Vector3.UP*.996,Vector3(.415,.44,.051),"e3e3d9",frame)
	hill.piece(BOARD+Vector3.UP*.64,Vector3(.346,.098,.036),"bbc5ba",frame)
	bank(hill,rock)
	loft(hill)

# 옹벽에서 비스듬히 드러난 암반은 층마다 물러나고, 틈에서 잎이 자란다.
static func bank(hill: HareHill,rock: Texture2D) -> void:
	var mesh := preload("res://world/buildings/Border.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 60036
	mesh.rng.seed = 61036
	for i in 15:
		var t := float(i)/14.
		var base := Vector3(158.13-6.32*t,41.43+2.65*t,-206.94+1.26*t-.20*sin(PI*t))
		var height := rng.randf_range(2.18,2.88)+.32*sin(t*12.)
		var width := rng.randf_range(.48,.81)
		var shade := Color("615d53").lerp(Color("9a958a"),rng.randf())
		var prev := PackedVector3Array()
		for k in 5:
			var center := base+Vector3(0,height*k*.25-.31,-k*.086)
			var row := PackedVector3Array()
			for j in 9:
				var a := TAU*j/9.
				var r := (.08 if k==4 else .87)*rng.randf_range(.84,1.13)
				row.append(center+Vector3(width*cos(a)*r,rng.randf_range(-.102,.102),.81*sin(a)*r))
			if k>0:
				for j in 9:
					var c := shade.darkened(.09*(4-k))
					mesh.face(prev[j-1],prev[j],row[j],c,c.lightened(.03))
					mesh.face(prev[j-1],row[j],row[j-1],c,shade)
			prev = row
		for j in 9:
			mesh.face(prev[j-1],prev[j],base+Vector3.UP*(height-.2)-Vector3.BACK*.344,shade,shade)
		for j in 27:
			var at := base+Vector3(rng.randf_range(-.47,.47),height-.59+rng.randf_range(-.2,.22),.21)
			mesh.leaf(at,Vector3.RIGHT.rotated(Vector3.UP,j*2.4),rng.randf_range(.12,.41),rng.randf_range(.15,.39),.045,Color("18361f").lerp(Color("61782f"),rng.randf()))
	# 큰 잎 밑의 잔가지는 길 쪽으로 처진다.
	var leaves := preload("res://world/nature/Glory.gd").new()
	hill.add_child(leaves)
	# 돌 위 잎 무리에서 몇 가닥만 배수로 쪽으로 길게 늘어진다.
	for j in 49:
		var t := (j+rng.randf())/49.
		var crown := Vector3(157.97-7.42*t,43.42+3.21*t+.36*sin(12.*t),-206.69+1.55*t-.19*sin(PI*t))
		var spread := rng.randf_range(.27,.59)
		var tone := Color("102e1d").lerp(Color("4c672b"),rng.randf())
		for k in 48:
			var angle := k*2.4
			var radius := spread*sqrt(rng.randf())
			var tip := crown+Vector3(radius*cos(angle),rng.randf_range(-.12,.64),radius*sin(angle))
			leaves.heart(tip,rng.randf_range(.079,.18),tone.lightened(rng.randf_range(0.,.08)),sin(angle),cos(angle))
		if j%3==1 and absf(crown.x-BOARD.x)>.31:
			var length := rng.randf_range(.39,1.22)
			for k in 22:
				var f := k/21.
				var tip := crown+Vector3(.085*sin(8.*f+j),-length*f,.32+.16*f)
				leaves.heart(tip,.142-.068*f,tone,sin(3.*k),cos(k)*.88)
	leaves.finish_vines()
	var bank_mesh := MeshInstance3D.new()
	bank_mesh.mesh = mesh.mesh_from_faces()
	if rock:
		var surface := bank_mesh.mesh.surface_get_material(0) as StandardMaterial3D
		surface.uv1_triplanar = true
		surface.uv1_scale = Vector3.ONE*.53
		surface.albedo_texture = rock
		surface.albedo_color = Color(1.84,1.84,1.84)
	hill.add_child(bank_mesh)

static func net(hill: HareHill,path: PackedVector3Array) -> void:
	hill.wall_boundary(path)
	hill.curb_run(path,false)
	# 철망은 긴 참의 위쪽에서 끝나고 아래는 턱과 낭떠러지 경계만 이어진다.
	for i in range(path.size()-4):
		var foot := path[i]
		if i%3==0 or i==path.size()-5:
			hill.piece(foot+Vector3.UP*.5,Vector3(.048,1.0,.048),"407e76")
		if i==0:
			continue
		var last := path[i-1]
		for j in 11:
			var rise := Vector3.UP*(.19+j*.079)
			var size := .037 if j==10 else .006
			hill.span(last+rise,foot+rise,size,size,"528e83")
		var count := ceili(last.distance_to(foot)/.078)
		for j in count:
			hill.piece(last.lerp(foot,float(j)/count)+Vector3.UP*.56,Vector3(.007,.81,.007),"47776c")


static func cable(hill: HareHill,a: Vector3,b: Vector3,drop: float) -> void:
	var last := a
	for j in range(1,13):
		var t := j/12.
		var point := a.lerp(b,t)-Vector3.UP*(4.*drop*t*(1.-t))
		hill.span(last,point,.013,.013,"373536")
		last = point

# 사진에서 참을 따라 내려온 물길이 꺾여 계단 아래 덮개와 만난다.
static func gutter(hill: HareHill,path: PackedVector3Array) -> void:
	hill.wall_boundary(path)
	if DisplayServer.get_name()=="headless":
		return
	hill.curb_run(path,false,.091)
	for i in range(1,path.size()):
		var a := path[i-1]+Vector3.UP*.094
		var b := path[i]+Vector3.UP*.094
		var side := Vector3.UP.cross(b-a).normalized()
		hill.span(a,b,.122,.011,"343831")
		for sign_side: float in [-1.,1.]:
			var shift := side*sign_side*.087+Vector3.UP*.021
			hill.span(a+shift,b+shift,.063,.079,"938e80")
	# 덮개는 맨 아래 디딤판과 나란히 놓아 챌판을 가로지르지 않는다.
	var frame := Basis(Vector3.UP,-1.155)
	var center := Vector3(159.48,41.201,-205.19)
	hill.piece(center,Vector3(1.28,.009,.205),"353a3b",frame)
	for i in 32:
		hill.piece(center+frame.x*(i-15.5)*.039+Vector3.UP*.007,Vector3(.014,.009,.2),"758184",frame)
	for i: float in [-.098,.098]:
		hill.piece(center+frame.z*i+Vector3.UP*.006,Vector3(1.29,.014,.014),"6e7674",frame)

# N062·061에서 기와 사이로 보이는 좁은 윗방. 낮은 쪽 처마는 비탈을 향한다.
static func loft(hill: HareHill) -> void:
	var center := Vector3(157.44,42.23,-199.91)
	var turn := Basis(Vector3.UP,-.04)
	var slope := turn*Basis(Vector3.RIGHT,-.31)
	var wood := ["352d2a","393432","3e3834","322b2a","362f2b"]
	hill.piece(center+Vector3.DOWN*1.56,Vector3(1.85,2.30,2.06),"382f2c",turn)
	for i in 17:
		var offset := turn*Vector3((i-8)*.108,-1.57,-1.035)
		hill.piece(center+offset,Vector3(.102,2.29,.042),wood[(i*7)%5],turn)
	for side: float in [-1.,1.]:
		for j in 10:
			var z := (j-4.5)*.205
			var height := 2.66+z*.32
			hill.piece(center+turn*Vector3(.93*side,height*.5-2.8,z),Vector3(.044,height,.20),wood[j%5],turn)
		hill.piece(center+turn*Vector3(.94*side,-1.58,-1.08),Vector3(.068,2.26,.067),"786454",turn)
	hill.piece(center,Vector3(2.24,.062,2.83),"602a26",slope)
	for i in 39:
		var seam := i%10==4
		var tint: String = "ac8068" if seam else ["6a2e26","652b28","713832"][i%3]
		hill.piece(center+slope*Vector3((i-19)*.057,.034,0),Vector3(.024,.028 if seam else .012,2.84),tint,slope)
	hill.piece(center+slope*Vector3(0,-.048,-1.39),Vector3(2.2,.068,.05),"533b31",slope)

	# 빗물받이에서 꺾여 널벽을 타고 내려오는 관과 비탈 쪽 짧은 덧지붕.
	var elbow := center+turn*Vector3(-.77,-.62,-1.13)
	hill.span(center+slope*Vector3(-1.01,-.06,-1.39),elbow,.047,.047,"979b94")
	hill.piece(elbow+Vector3.DOWN*.96,Vector3(.052,1.926,.052),"959b97")
	for h: float in [.13,1.18]:
		hill.piece(elbow+Vector3.DOWN*h,Vector3(.071,.04,.14),"493e36",turn)
	hill.piece(center+turn*Vector3(0,-2.28,-1.072),Vector3(1.87,.59,.054),"855953",turn)
	var lean := turn*Basis(Vector3.BACK,.21)
	hill.piece(center+turn*Vector3(-1.45,-.75,.23),Vector3(1.12,.055,1.6),"554b43",lean)
	for z: float in [-.36,.88]:
		hill.span(center+turn*Vector3(-.91,-1.46,z),center+turn*Vector3(-1.83,-.88,z),.062,.063,"483b32")
