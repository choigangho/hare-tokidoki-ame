class_name HareStoryCabin extends Node3D
## 주인공 차의 안쪽. 운전석은 오른쪽(+X). 좌표는 HareStoryCar 와 같다(앞이 -Z).
## steer(각도) 운전대, dials(시속, 밝기) 계기판
const SEAT := Vector3(.37,.0,.16)
const HUB := Vector3(.37,.872,-.375)
const TILT := .42
const RIM := .182
var wheel := Node3D.new()
var gauge := ShaderMaterial.new()
var glow := OmniLight3D.new()
var clock := Label3D.new()

func paint(color: Color,rough := .7,kind := 2,relief := .5) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://story/shared/Person.gdshader")
	for pair: Array in [["kind",kind],["tone",color],["rough",rough],["relief",relief],["thread",.0016]]:
		mat.set_shader_parameter(pair[0],pair[1])
	return mat

func add(mesh: Mesh,at: Vector3,mat: Material,turn := Vector3.ZERO,parent: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation = turn
	parent.add_child(node)
	return node

func box(at: Vector3,size: Vector3,mat: Material,turn := Vector3.ZERO,parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(mesh,at,mat,turn,parent)

## 모서리가 둥근 덩어리. 방석과 등받이, 문 손잡이에 쓴다.
static func pillow(size: Vector3,power := 5.) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var count := 0
	for axis in 3:
		for way: float in [-1.,1.]:
			for i in n+1:
				for k in n+1:
					var p := Vector3.ZERO
					p[axis] = way
					p[(axis+1)%3] = (i*2./n-1.)*way
					p[(axis+2)%3] = k*2./n-1.
					var long := pow(pow(absf(p.x),power)+pow(absf(p.y),power)+pow(absf(p.z),power),1./power)
					var q := p/long
					var up := Vector3(signf(q.x)*pow(absf(q.x),power-1.)/size.x,signf(q.y)*pow(absf(q.y),power-1.)/size.y,signf(q.z)*pow(absf(q.z),power-1.)/size.z).normalized()
					st.set_normal(up)
					st.set_uv(Vector2(q.x*size.x,q.y*size.y)*.5)
					st.set_uv2(Vector2(q.z*size.z*.5,0))
					st.add_vertex(q*size*.5)
			for i in n:
				for k in n:
					var a := count+i*(n+1)+k
					for v: int in [a,a+n+1,a+1,a+1,a+n+1,a+n+2]:
						st.add_index(v)
			count += (n+1)*(n+1)
	return st.commit()

## 옆에서 본 윤곽(z, y)을 폭만큼 민다.
static func run(line: Array,wide: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fine: Array[Vector2] = []
	for i in line.size()-1:
		for k in 4:
			fine.append((line[i] as Vector2).cubic_interpolate(line[i+1],line[maxi(i-1,0)],line[mini(i+2,line.size()-1)],k/4.))
	fine.append(line[-1])
	for i in fine.size()-1:
		for one: Array in [[i,-1.],[i,1.],[i+1,1.],[i,-1.],[i+1,1.],[i+1,-1.]]:
			var p := fine[one[0]]
			st.set_smooth_group(0)
			st.set_uv(Vector2(one[1]*wide*.5,p.y))
			st.set_uv2(Vector2(p.x,0))
			st.add_vertex(Vector3(one[1]*wide*.5,p.y,p.x))
	st.generate_normals()
	return st.commit()

func _ready() -> void:
	var vinyl := paint(Color("1b1c1e"),.62)
	var hard := paint(Color("131416"),.5)
	var fabric := paint(Color("26282c"),.92,1,1.)
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(.45,.45,.45)
	chrome.metallic = .8
	chrome.roughness = .3
	# 계기판 덩어리
	add(run([Vector2(-1.02,.955),Vector2(-.90,.968),Vector2(-.74,.965),Vector2(-.66,.945),Vector2(-.635,.90),Vector2(-.645,.80),Vector2(-.67,.70),Vector2(-.76,.60),Vector2(-.90,.55)],1.50),Vector3.ZERO,vinyl)
	add(run([Vector2(-.80,.955),Vector2(-.72,1.005),Vector2(-.62,1.022),Vector2(-.565,1.012),Vector2(-.57,1.000),Vector2(-.66,.985)],.36),Vector3(HUB.x,0,0),vinyl)
	for x: float in [-.18,.18]:
		box(Vector3(HUB.x+x,.955,-.625),Vector3(.022,.11,.12),vinyl)
	# 바늘 계기 둘
	gauge.shader = preload("res://story/shared/Gauge.gdshader")
	var face := QuadMesh.new()
	face.size = Vector2(.33,.115)
	add(face,Vector3(HUB.x,.942,-.628),gauge,Vector3(-.28,0,0))
	# 가운데: 바람구멍, 라디오, 시계
	box(Vector3(0,.76,-.655),Vector3(.30,.36,.05),hard,Vector3(-.10,0,0))
	for x: float in [-.076,.076]:
		for k in 5:
			box(Vector3(x,.868+k*.012,-.632),Vector3(.13,.003,.014),vinyl,Vector3(.5,0,0))
	for x: float in [-.66,.66]:
		for k in 5:
			box(Vector3(x,.868+k*.012,-.636),Vector3(.12,.003,.014),vinyl,Vector3(.5,0,0))
	box(Vector3(0,.775,-.632),Vector3(.18,.052,.012),hard,Vector3(-.10,0,0))
	clock.text = "0:41"
	clock.font_size = 64
	clock.pixel_size = .00042
	clock.modulate = Color(.35,.95,.75)
	clock.outline_size = 0
	clock.position = Vector3(0,.775,-.6235)
	clock.rotation.x = -.10
	add_child(clock)
	var knob := CylinderMesh.new()
	knob.top_radius = .017
	knob.bottom_radius = .019
	knob.height = .022
	for x: float in [-.085,0.,.085]:
		add(knob,Vector3(x,.68,-.632),hard,Vector3(PI*.5-.10,0,0))
	# 운전대
	wheel.position = HUB
	wheel.rotation.x = -TILT
	add_child(wheel)
	var ring := TorusMesh.new()
	ring.inner_radius = RIM-.0145
	ring.outer_radius = RIM+.0145
	ring.rings = 72
	ring.ring_segments = 14
	add(ring,Vector3.ZERO,paint(Color("121314"),.45),Vector3(PI*.5,0,0),wheel)
	add(pillow(Vector3(.17,.125,.055),3.2),Vector3(0,-.005,-.008),vinyl,Vector3.ZERO,wheel)
	for a: float in [0.,PI,PI*1.5]:
		var bar := add(pillow(Vector3(.12,.034,.018),3.),Vector3(cos(a),sin(a),0)*.122,hard,Vector3(0,0,a),wheel)
		bar.position.z = -.008
	var post := CylinderMesh.new()
	post.top_radius = .036
	post.bottom_radius = .05
	post.height = .26
	add(post,HUB+Vector3(0,-.055,-.14),vinyl,Vector3(PI*.5-TILT,0,0))
	for side: float in [-1.,1.]:
		box(HUB+Vector3(side*.10,.0,-.075),Vector3(.13,.014,.016),hard,Vector3(0,side*.12,side*-.14))
	# 좌석
	for x: float in [SEAT.x,-SEAT.x]:
		add(pillow(Vector3(.50,.17,.54)),Vector3(x,.50,.04),fabric,Vector3(.12,0,0))
		add(pillow(Vector3(.48,.64,.15)),Vector3(x,.83,.40),fabric,Vector3(.24,0,0))
		for side: float in [-1.,1.]:
			add(pillow(Vector3(.085,.50,.15),3.),Vector3(x+side*.215,.80,.355),fabric,Vector3(.24,0,side*.05))
			add(pillow(Vector3(.075,.10,.48),3.),Vector3(x+side*.225,.565,.05),fabric,Vector3(.12,0,0))
		add(pillow(Vector3(.26,.17,.10),3.4),Vector3(x,1.245,.495),fabric,Vector3(.18,0,0))
		for side: float in [-.05,.05]:
			var rod := CylinderMesh.new()
			rod.top_radius = .006
			rod.bottom_radius = .006
			rod.height = .12
			add(rod,Vector3(x+side,1.14,.475),chrome,Vector3(.2,0,0))
	add(pillow(Vector3(1.24,.18,.50)),Vector3(0,.52,.80),fabric,Vector3(.10,0,0))
	add(pillow(Vector3(1.24,.56,.15)),Vector3(0,.80,1.0),fabric,Vector3(.36,0,0))
	box(Vector3(0,.945,1.22),Vector3(1.24,.02,.40),fabric)
	# 가운데 턱과 손잡이
	add(pillow(Vector3(.19,.20,.92),6.),Vector3(0,.47,-.12),vinyl)
	add(pillow(Vector3(.17,.09,.32),5.),Vector3(0,.63,.16),vinyl)
	add(pillow(Vector3(.045,.075,.05),3.),Vector3(0,.70,-.32),vinyl,Vector3(-.2,0,0))
	box(Vector3(0,.62,-.31),Vector3(.014,.14,.014),chrome,Vector3(-.15,0,0))
	# 문 안쪽: 팔걸이와 창턱
	for side: float in [-1.,1.]:
		for z: float in [-.16,.68]:
			add(pillow(Vector3(.09,.055,.50),4.),Vector3(side*.735,.735,z),vinyl)
			add(pillow(Vector3(.03,.17,.70),6.),Vector3(side*.778,.86,z),vinyl)
			box(Vector3(side*.755,.845,z-.22),Vector3(.02,.03,.10),chrome)
	# 앞기둥 밑동 덮개
	for side: float in [-1.,1.]:
		add(pillow(Vector3(.13,.10,.34),4.),Vector3(side*.70,.985,-.80),vinyl,Vector3(0,side*.10,0))
	# 뒷거울과 해가리개
	add(pillow(Vector3(.235,.068,.030),4.),Vector3(.02,1.292,-.385),hard,Vector3(.10,.24,0))
	var glass := QuadMesh.new()
	glass.size = Vector2(.215,.054)
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color(.55,.60,.68)
	silver.metallic = 1.
	silver.roughness = .06
	add(glass,Vector3(.02,1.292,-.385)+Basis.from_euler(Vector3(.10,.24,0))*Vector3(0,0,.0165),silver,Vector3(.10,.24,0))
	for x: float in [-.33,.33]:
		box(Vector3(x,1.352,-.19),Vector3(.38,.012,.13),paint(Color("77736a"),.9,1),Vector3(.20,0,0))
	glow.position = Vector3(HUB.x,.95,-.52)
	glow.light_color = Color(.95,.86,.70)
	glow.omni_range = 1.5
	glow.light_energy = .10
	glow.light_size = .1
	glow.light_volumetric_fog_energy = 0.
	add_child(glow)
	dials(0.,1.)

## 운전석 안전벨트. 어깨 뒤 기둥에서 가슴을 지나 가운데 걸쇠로
func belt() -> void:
	var line := [Vector3(.70,1.12,.34),Vector3(.565,1.115,.20),Vector3(.505,1.06,.06),Vector3(.43,.93,-.01),Vector3(.35,.80,-.02),Vector3(.26,.67,.0),Vector3(.15,.57,.14)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fine: Array[Vector3] = []
	for i in line.size()-1:
		for k in 6:
			fine.append((line[i] as Vector3).cubic_interpolate(line[i+1],line[maxi(i-1,0)],line[mini(i+2,line.size()-1)],k/6.))
	fine.append(line[-1])
	var edge: Array = []
	for i in fine.size():
		var d := (fine[mini(i+1,fine.size()-1)]-fine[maxi(i-1,0)]).normalized()
		var out := (fine[i]-Vector3(.37,fine[i].y,.20)).normalized()
		edge.append(d.cross(out).normalized()*.023)
	for i in fine.size()-1:
		for one: Array in [[i,-1.],[i,1.],[i+1,1.],[i,-1.],[i+1,1.],[i+1,-1.]]:
			st.set_uv(Vector2(one[1]*.023,one[0]*.02))
			st.set_uv2(Vector2.ZERO)
			st.add_vertex(fine[one[0]]+edge[one[0]]*one[1])
	st.generate_normals()
	add(st.commit(),Vector3.ZERO,paint(Color("202124"),.7,1,.3))
	box(Vector3(.14,.55,.165),Vector3(.022,.06,.045),paint(Color("0e0e0f"),.5))

func steer(turn: float) -> void:
	wheel.rotation = Vector3(-TILT,0,turn)
	wheel.rotation_order = EULER_ORDER_XYZ

func dials(speed: float,bright: float) -> void:
	gauge.set_shader_parameter("speed",speed)
	gauge.set_shader_parameter("bright",bright)
	glow.light_energy = .42*bright
	clock.visible = bright>.02

## 운전대 테의 한 점. 각도는 위가 0, 오른쪽(운전자 쪽에서 볼 때)이 양수
func grip_at(angle: float) -> Transform3D:
	var b := global_basis*Basis.from_euler(Vector3(-TILT,0,0))
	return Transform3D(b,global_transform*(HUB)+b*Vector3(sin(angle),cos(angle),0)*RIM)
