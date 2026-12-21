extends "res://world/buildings/Structure.gd"
## 해협 계단 위 갈림길부터 염색집까지. x는 내리막 거리, +z는 바다 쪽.
const BRICK_START := Vector3(101.51,29.79,-71.88)
const BRICK_END := Vector3(107.29,30.22,-74.17)
const POLE := Vector3(7.81,30.19,-1.74)
const RUN := Vector3(11.34,0,-12.75)
const LEVELS := [29.13,29.12,29.11,29.08,29.05,28.99,28.90,28.78,28.65,28.50,28.34,28.18,28.02,27.85,27.68,27.50,27.32,27.15]
const PAINT := "819792"
const IRON := "444d4c"

func grade(x: float) -> float:
	var t := x*(LEVELS.size()-1)/RUN.length()
	var i := clampi(floori(t),0,LEVELS.size()-2)
	return lerpf(LEVELS[i],LEVELS[i+1],t-i)

var finish: Callable
var verge_leaves := PackedVector3Array()

func brick_texture(channel: String) -> Texture2D:
	var path := "res://assets/textures/gen/p_tw_brick_english_%s.png"%channel
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if not img:
		return null
	img.generate_mipmaps(channel=="NormalGL")
	return ImageTexture.create_from_image(img)

func part_material(tint: String) -> Material:
	if tint=="brick":
		var brick := StandardMaterial3D.new()
		brick.albedo_texture = brick_texture("Color")
		brick.normal_texture = brick_texture("NormalGL")
		brick.normal_enabled = true
		brick.uv1_triplanar = true
		brick.uv1_world_triplanar = true
		brick.uv1_scale = Vector3.ONE*.47
		brick.albedo_color = Color("c29378")
		brick.roughness = .89
		return brick
	return finish.call(tint)

func build(beds: Array, material_for: Callable, ground: Callable) -> Array[PackedVector3Array]:
	finish = material_for
	name = "BayLane"
	position = Vector3(118.54,0,-84.34)
	var axis := RUN.normalized()
	basis = Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	# 처마 밑 측구. 도로와 벽 사이가 넓어지는 만큼 뒷턱을 넓힌다.
	for i in range(1,10):
		var a := maxf(1.12,i*RUN.length()/17.)
		var b := minf(9.72,(i+1)*RUN.length()/17.)
		var p := Vector3(a,grade(a),1.53)
		var q := Vector3(b,grade(b),1.53)
		span(p+Vector3(0,-.053,-.12),q+Vector3(0,-.053,-.12),.087,.15,"918e85")
		span(p,q,.16,.016,"343737")
		var w := .17+.03*b
		var offset := Vector3(0,-.041,.08+w/2)
		span(p+offset,q+offset,w,.153,"827f76")
	for x: float in [1.5,4.96,9.29]:
		for j in 12:
			var u := x+j*.041
			piece(Vector3(u,grade(u)+.017,1.53),Vector3(.019,.019,.186),IRON)
	# 염색집 앞 배수로와 이어지는 짧은 콘크리트 턱. 양끝 기둥도 같은 선을 쓴다.
	var edge := PackedVector3Array()
	var pipes := {}
	var prev := Vector3.ZERO
	for x: float in [9.54,10.49,11.44]:
		var foot := Vector3(x,grade(x),1.439)
		edge.append(to_global(foot))
		if not prev.is_zero_approx():
			span(prev-Vector3.UP*.24,foot-Vector3.UP*.24,.224,.63,"827f76")
			for h: float in [.32,.59,.88]:
				var delta := foot-prev
				tube(pipes,(foot+prev)*.5+Vector3.UP*h,.028 if h>.8 else .017,delta.length(),PAINT,-delta.angle_to(Vector3.UP))
		piece(foot+Vector3.UP*.08,Vector3(.143,.039,.143),IRON)
		tube(pipes,foot+Vector3.UP*.49,.038,.85,PAINT)
		tube(pipes,foot+Vector3.UP*.917,.042,.016,IRON)
		prev = foot
	window_guards()
	var wall := terrace(beds)
	var west := west_bank(beds)
	var bend := brick_bend(beds,pipes,ground)
	var borders := shaded_turn(beds,ground)
	var alley := stone_alley(beds)
	eaves(pipes)
	finish_tubes(pipes)
	finish_parts()
	return [edge,wall,west,bend,borders[0],borders[1],alley[0],alley[1]]

func window_guards() -> void:
	# 윗층 창턱이 골목 높이에 닿는 두 칸. 벽이 길에서 조금씩 멀어진다.
	var frame := Basis(Vector3.UP,-.03)
	for x: float in [2.19,4.08]:
		var sill := Vector3(x,29.15,1.769+.03*x)
		for j in 10:
			piece(sill+frame*Vector3((j-4.5)*.082,.435,-.173),Vector3(.024,.83,.032),"695344",frame)
		for h: float in [.104,.786]:
			piece(sill+frame*Vector3(0,h,-.15),Vector3(.91,.051,.046),"493a32",frame)
			for u: float in [-.408,.408]:
				piece(sill+frame*Vector3(u,h,-.07),Vector3(.042,.051,.164),IRON,frame)
		piece(sill+frame*Vector3(0,.865,-.17),Vector3(.942,.038,.074),"806653",frame)

func eaves(pipes: Dictionary) -> void:
	var frame := Basis(Vector3.UP,-.03)
	# 두 창 위에 이은 얇은 함석 차양과 벽을 타고 측구로 내려오는 홈통.
	var sill := Vector3(3.14,29.15,1.863)
	var slope := frame*Basis(Vector3.RIGHT,-.16)
	piece(sill+frame*Vector3(0,1.13,-.23),Vector3(3.64,.042,.53),"938e80",slope)
	piece(sill+frame*Vector3(0,1.066,-.49),Vector3(3.65,.068,.023),"735647",frame)
	for x: float in [-1.68,0.,1.68]:
		piece(sill+frame*Vector3(x,1.06,-.22),Vector3(.046,.063,.43),IRON,slope)
	var base := Vector3(5.31,grade(5.31),1.79)
	tube(pipes,base+Vector3.UP*1.35,.043,2.55,"918e85")
	for h: float in [.31,1.72,2.51]:
		tube(pipes,base+Vector3.UP*h,.052,.048,IRON)
		piece(base+Vector3(0,h,.08),Vector3(.038,.034,.15),IRON)
	tube(pipes,base+Vector3(0,2.6,.08),.043,.21,"918e85",0.,PI/2)
	tube(pipes,base+Vector3(0,.1,-.08),.043,.2,"918e85",0.,PI/2)

func terrace(beds: Array) -> PackedVector3Array:
	# 갈림길에서 염색집까지 돌담 위로 바람구멍이 난 블록담이 이어진다.
	const FACE := -.08
	const BACK := -1.72
	const START := 1.05
	const END := START+24*.4
	var middle := (START+END)*.5
	piece(Vector3(middle,29.04,(FACE+BACK)*.5),Vector3(END-START,1.98,FACE-BACK),"ridge_stone")
	var boundary := PackedVector3Array()
	# 양 끝의 돌담 두께도 막는다.
	for z: float in [BACK,-.9]:
		boundary.append(to_global(Vector3(START,grade(START),z)))
	for i in 9:
		var x := lerpf(START,END,i/8.)
		boundary.append(to_global(Vector3(x,grade(x),FACE)))
	for z: float in [-.9,BACK]:
		boundary.append(to_global(Vector3(END,grade(END),z)))
	# 이음새 너머로 하늘이 새지 않도록 줄눈을 블록 면보다 안쪽에 둔다.
	piece(Vector3(middle,30.33,FACE-.119),Vector3(END-START-.01,.604,.137),"605d54")
	for i in 24:
		var x := START+.2+i*.4
		for row in 4:
			var tint := "938e80" if (i+row*3)%7==1 else "817e74"
			var at := Vector3(x,30.13+row*.2,FACE-.119)
			if row==3 and i%3==1:
				for dx: float in [-.16,.16]:
					piece(at+Vector3.RIGHT*dx,Vector3(.075,.194,.16),tint)
			else:
				piece(at,Vector3(.395,.194,.16),tint)
		if i%2==0:
			piece(Vector3(x+.2,30.866,FACE-.119),Vector3(.796,.072,.217),"817e74")
	for x: float in [1.73,2.04,4.79,7.86,8.02,8.32,9.21]:
		var p := to_global(Vector3(x,grade(x)-.036,FACE+.043))
		beds.append(["fern",p.x,p.y,p.z,.39+.13*sin(x*3.),x*4.])

	# 돌담 위 화단은 빗물 홈통과 아래쪽 외부 계단을 비운다.
	for x: float in [12.85,14.09]:
		piece(Vector3(x,29.81,-1.88),Vector3(1.18,.24,.45),"825a45")
		piece(Vector3(x,29.926,-1.88),Vector3(1.21,.045,.48),"a17a60")
		piece(Vector3(x,29.952,-1.88),Vector3(1.136,.012,.414),"463631")
		for j in 3:
			var p := to_global(Vector3(x+.36*(j-1),29.884,-1.88+.042*sin(x+j)))
			var bloom := j==1 or (j==0 and x>12.)
			beds.append(["ajisai" if bloom else "shrub",p.x,p.y,p.z,.43+.087*cos(x*2+j),x*3+j])
	return boundary

# 맞은편 골목은 B2354의 긴 벽을 따라 돌담이 다가왔다가 기와 계단 앞에서 물러난다.
func west_bank(beds: Array) -> PackedVector3Array:
	var axis := Vector3(9.53,0,-8.57).normalized()
	var frame := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(109.41,0,-72.95))
	var local := global_transform.affine_inverse()*frame
	var edge := PackedVector3Array()
	var profile := [Vector3(4.3,30.,-3.68),Vector3(5.57,29.86,-2.07),
		Vector3(9.18,29.5,-2.07),Vector3(10.24,29.4,-3.55)]
	for i in range(1,profile.size()):
		var a: Vector3 = profile[i-1]
		var b: Vector3 = profile[i]
		var count := ceili(a.distance_to(b)/1.1)
		for j in count:
			edge.append(frame*a.lerp(b,float(j)/count))
		var run := Vector3(b.x-a.x,0,b.z-a.z)
		var side := run.normalized().cross(Vector3.UP)
		var axes := local.basis*Basis(run.normalized(),Vector3.UP,side)
		var center := Vector3((a.x+b.x)*.5,30.1,(a.z+b.z)*.5)
		# 길 쪽 발밑은 기존 경계에 맞추고 석축과 윗돌은 집 쪽으로 물린다.
		var lean := Basis(Vector3.RIGHT,Vector3(0,1,-.18),Vector3.BACK)
		var setback := (center.y-(a.y+b.y)*.5)*.18
		piece(local*(center-side*(.22+setback)),Vector3(run.length()+.04,1.9,.44),"ridge_stone",axes*lean)
		piece(local*(center-side*(.34+setback)+Vector3.UP*.986),Vector3(run.length()+.042,.084,.384),"938e80",axes)
		if i==2:
			var fence := local*(center-side*(.38+setback))
			for j in 19:
				piece(fence+axes*Vector3((j-9)*.194,1.377,0),Vector3(.019,.732,.019),"794c3c",axes)
			for h: float in [1.117,1.73]:
				piece(fence+Vector3.UP*h,Vector3(3.54,.033,.032),"794c3c",axes)
	edge.append(frame*profile[-1])
	piece(local*Vector3(7.375,30.07,-3.1),Vector3(3.65,1.9,1.37),"ridge_stone",local.basis)
	for x: float in [5.82,6.11,6.36,7.98,8.43,8.81]:
		var p := frame*Vector3(x,30.98,-2.7)
		beds.append(["shrub" if x>8. else "fern",p.x,p.y,p.z,.54+.09*sin(x*5.),x*3.])
	return edge

# 벽돌담 끝과 B2354 사이의 낮은 담 위로만 수로가 보인다.
func brick_bend(beds: Array,pipes: Dictionary,ground: Callable) -> PackedVector3Array:
	var run := (BRICK_END-BRICK_START)*Vector3(1,0,1)
	var axis := run.normalized()
	var frame := Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),Vector3(BRICK_START.x,0,BRICK_START.z))
	var local := global_transform.affine_inverse()*frame
	var length := run.length()
	piece(local*Vector3(length*.5,30.32,.045),Vector3(length,2.04,.222),"brick",local.basis)
	var cap := length/31.
	for i in 31:
		var color: String = ["734639","794c3c","865344"][(i*7+i/4)%3]
		piece(local*Vector3((i+.5)*cap,31.363+.003*sin(i),.045),Vector3(cap-.005,.072,.264),color,local.basis)
	if ground.is_valid():
		brick_verge(local,frame,ground,length)
	# 굽이 안쪽 돌담과 철책. 양 끝은 집 쪽으로 되접는다.
	var edge := PackedVector3Array()
	# N291·N292. 발밑의 경계는 남기고 석축 머리를 산 쪽으로 약 30 cm 물린다.
	var slope := Basis(Vector3.RIGHT,Vector3(0,1,-.17),Vector3.BACK)
	piece(local*Vector3(4.075,30.56,-2.285),Vector3(7.15,2.44,1.34),"ridge_stone",local.basis*slope)
	edge.append(frame*Vector3(.5,29.84,-2.86))
	for i in 8:
		var x := .5+7.15*i/7.
		edge.append(frame*Vector3(x,29.84+.4*i/7.,-1.52))
		piece(local*Vector3(lerpf(.585,7.565,i/7.),32.084,-1.88),Vector3(.035,.64,.035),"794c3c",local.basis)
	# 모서리에서 전신주 바깥을 감싸 돌아간다.
	edge.append(frame*(POLE+Vector3(.1,0,.09)))
	edge.append(frame*(POLE+Vector3(.1,0,-.09)))
	edge.append(frame*Vector3(7.65,30.22,-2.86))
	for h: float in [31.805,32.26]:
		piece(local*Vector3(4.075,h,-1.88),Vector3(7.18,.034,.034),"794c3c",local.basis)
	# 가는 철봉 한 쌍을 위에서 둥글게 잇는다.
	for i in 21:
		var x := .585+(i+.5)*6.98/21.
		for dx: float in [-.124,.124]:
			piece(local*Vector3(x+dx,32.045,-1.88),Vector3(.015,.55,.015),"794c3c",local.basis)
		var last := Vector3(x+.124,32.32,-1.88)
		for j in range(1,7):
			var angle := PI*j/6.
			var next := Vector3(x+.124*cos(angle),32.32+.124*sin(angle),-1.88)
			span(local*last,local*next,.015,.015,"794c3c")
			last = next
	# 담 너머 잎이 낮은 전망 틈으로 넘어가지 않게 한다.
	piece(local*Vector3(2.61,29.14,.65),Vector3(4.94,3.28,1.),"ridge_stone",local.basis)
	piece(local*Vector3(2.61,30.79,.65),Vector3(4.94,.04,1.),"493c31",local.basis)
	for i in 8:
		var p := frame*Vector3(.44+.58*i,30.72,1.05+.04*sin(i))
		beds.append(["shrub",p.x,p.y,p.z,.68+.07*cos(i*2.),i*1.61])
	for x: float in [.585,7.565]:
		for h: float in [31.805,32.26]:
			piece(local*Vector3(x,h,-2.355),Vector3(.034,.034,.98),"794c3c",local.basis)
		for i in 7:
			piece(local*Vector3(x,32.086,-1.99-.135*i),Vector3(.023,.652,.023),"794c3c",local.basis)
	service_pole(local,pipes)
	for x: float in [1.38,2.12,5.42,6.14]:
		var p := frame*Vector3(x,31.73,-2.02)
		beds.append(["fern",p.x,p.y,p.z,.47+.15*cos(x),x*4.])
	return edge

# 길 양옆의 콘크리트 띠와 석축 아래 쌓인 잎. 지면의 실제 높이를 따른다.
func brick_verge(local: Transform3D,frame: Transform3D,ground: Callable,length: float) -> void:
	for side in [Vector3(1.08,-.25,.39),Vector3(.5,-1.43,.22)]:
		var prev := Vector3.ZERO
		for i in 17:
			var end := length if side.y> -1. else 7.65
			var p := Vector3(lerpf(side.x,end,i/16.),0,side.y)
			var q := frame*p
			p.y = ground.call(Vector2(q.x,q.z))
			if i>0 and is_finite(prev.y) and is_finite(p.y):
				var sink := Vector3.DOWN*.031
				span(local*(prev+sink),local*(p+sink),side.z,.09,"817e74")
				if side.y< -1.:
					for j in 6:
						var k := i*6+j
						var leaf := prev.lerp(p,(j+.5+.38*cos(k))/6.)+Vector3(0,.014,.08*sin(k*4.7))
						verge_leaves.append(frame*leaf)
			prev = p

# 석축 끝 전신주에서 산 쪽 두 집 처마로 이어지는 인입선.
func service_pole(frame: Transform3D,pipes: Dictionary) -> void:
	tube(pipes,frame*(POLE+Vector3.UP*3.18),.126,6.62,"938e80")
	for h: float in [.71,1.62,3.52,4.4,5.59,6.12]:
		tube(pipes,frame*(POLE+Vector3.UP*h),.132,.042,IRON)
	for i in 9:
		var off := .186 if i%2 else -.186
		piece(frame*(POLE+Vector3(off,2.27+.34*i,0)),Vector3(.155,.024,.024),IRON,frame.basis)
	piece(frame*(POLE+Vector3(0,1.41,.127)),Vector3(.104,.206,.022),"ded7bd",frame.basis)
	for tip: Vector3 in [Vector3(3.37,34.55,-4.2),Vector3(10.42,34.77,-4.7)]:
		var start := POLE+Vector3.UP*(5.59 if tip.x<POLE.x else 6.12)
		var prev := frame*start
		for i in range(1,9):
			var t := i/8.
			var point := frame*(start.lerp(tip,t)-Vector3.UP*(1.1*t*(1.-t)))
			span(prev,point,.018,.018,"343737")
			prev = point

# 벽돌담이 끝나면 낡은 판자 울타리와 나무 그늘 뒤로 여덟 단이 드러난다.
func shade_frame() -> Transform3D:
	var west := Vector3(-5.93,0,1.38).normalized()
	return Transform3D(Basis(west,Vector3.UP,west.cross(Vector3.UP)),BRICK_START)

func shaded_turn(beds: Array,ground: Callable) -> Array[PackedVector3Array]:
	var frame := shade_frame()
	var local := global_transform.affine_inverse()*frame
	var fence := PackedVector3Array()
	var bank := PackedVector3Array()
	for i in 7:
		var x := i*1.013
		var y := -.33*x/6.08
		fence.append(frame*Vector3(x,y,.15 if i in [3,4,5] else 0.))
		piece(local*Vector3(x,y+.61,-.046),Vector3(.084,1.48,.087),"4c4036",local.basis)
		if i==6:
			break
		for h: float in [.16,1.17,1.34]:
			span(local*Vector3(x,y+h,0),local*Vector3(x+1.013,y+h-.055,0),.079,.059,"625140")
		for j in 8:
			var u := x+.063+j*.1266
			var high := 1.31-.054*u+.033*sin(u*12.)
			var tint: String = ["68503d","584436","795f49","554439"][(i+j*3)%4]
			piece(local*Vector3(u,high-.91,-.063),Vector3(.12,1.82,.044),tint,local.basis)
	piece(local*Vector3(3.04,-1.09,-.465),Vector3(6.08,2.14,.85),"ridge_stone",local.basis)
	piece(local*Vector3(3.04,-.03,-.48),Vector3(6.08,.05,.82),"493c31",local.basis)
	for i in 11:
		var p := frame*Vector3(.27+.54*i,-.1,-.75+.07*sin(i))
		beds.append(["shrub",p.x,p.y,p.z,.67+.1*sin(i*2.),i*.93])
	beds.append(["kusu",98.47,29.62,-70.52,.67,1.7])
	# 판자담 끝을 표시하는 청백색 고깔 두 개. 배수로 덮개 쪽은 비워 둔다.
	for x: float in [3.46,4.98]:
		var base := Vector3(x,-.054*x,.176)
		if ground.is_valid():
			var point := frame*base
			var floor_y: float = ground.call(Vector2(point.x,point.z))
			if is_finite(floor_y):
				base.y = floor_y-frame.origin.y
		piece(local*(base+Vector3.UP*.024),Vector3(.302,.052,.302),"2b3542",local.basis)
		cone(local,base)
	# 집 모서리까지 석축을 내밀고 마지막 1 m에서 계단 쪽을 연다.
	piece(local*Vector3(2.08,.31,2.175),Vector3(4.88,2.18,1.03),"ridge_stone",local.basis)
	piece(local*Vector3(2.08,1.425,2.175),Vector3(4.91,.065,1.08),"938e80",local.basis)
	bank.append(frame*Vector3(-.36,0,2.69))
	for i in 6:
		var x := -.36+.976*i
		bank.append(frame*Vector3(x,-.054*x,1.66))
	# N288에서 목조집 기단과 N291 석축 사이로 보이던 단면을 잇는다.
	var corner := frame*Vector3(4.52,-.27,1.66)
	var base := Vector3(95.32,29.52,-73.08)
	var axis := (corner-base).slide(Vector3.UP).normalized()
	var back := axis.cross(Vector3.UP)
	var mid := base.lerp(corner,.5)-back*.26
	var axes := Basis(axis,Vector3.UP,back)
	piece(to_local(mid+Vector3.UP*.48),Vector3(corner.distance_to(base)+.03,2.27,.52),"ridge_stone",global_basis.inverse()*axes)
	piece(to_local(mid+Vector3.UP*1.627),Vector3(corner.distance_to(base)+.04,.055,.56),"938e80",global_basis.inverse()*axes)
	bank.append(base)
	var pole := local*Vector3(1.78,0.,1.7)
	var pipes := {}
	tube(pipes,pole+Vector3.UP*3.18,.086,6.95,"938e80")
	for h: float in [.97,1.12,4.68,5.56,6.26]:
		tube(pipes,pole+Vector3.UP*h,.094,.046,"444d4c")
		if h>4.:
			piece(pole+Vector3.UP*h,Vector3(.056,.045,1.24),"625140",local.basis)
	finish_tubes(pipes)
	return [fence,bank]

func cone(frame: Transform3D,base: Vector3) -> void:
	var bands := [.048,.212,.28,.382,.45,.586]
	for i in range(1,bands.size()):
		var lo: float = bands[i-1]
		var hi: float = bands[i]
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 12
		mesh.rings = 1
		mesh.height = hi-lo
		mesh.bottom_radius = .146-.2*lo
		mesh.top_radius = .146-.2*hi
		mesh.cap_bottom = false
		mesh.cap_top = i==bands.size()-1
		mesh.material = part_material("275387" if i%2 else "dddcd3")
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.position = frame*(base+Vector3.UP*((lo+hi)*.5))
		add_child(node)

# 목조집 서쪽. F6 사진의 석축과 블록담 사이로 길이 좁아진다.
# 도로 중심의 표고를 따라가되 담의 윗선은 수평으로 단을 나눈다.
func stone_alley(beds: Array) -> Array[PackedVector3Array]:
	var ridge := PackedVector3Array()
	var garden := PackedVector3Array()
	var centers := PackedVector3Array([
		Vector3(77.4,31.26,-70.82),Vector3(78.39,31.24,-70.66),
		Vector3(79.39,31.21,-70.51),Vector3(80.38,31.18,-70.42),
		Vector3(81.39,31.15,-70.38),Vector3(82.39,31.12,-70.35),
		Vector3(83.39,31.08,-70.31),Vector3(84.4,31.03,-70.27),
		Vector3(85.39,30.97,-70.30),Vector3(86.39,30.88,-70.43),
		Vector3(87.38,30.76,-70.57),Vector3(88.38,30.61,-70.70),
		Vector3(89.37,30.42,-70.83),Vector3(90.37,30.21,-70.96),
		Vector3(91.36,30.,-71.10),Vector3(92.04,29.87,-71.19),
		Vector3(93.35,29.63,-71.36),Vector3(94.35,29.51,-71.49)])
	const SHEETS := 8
	for i in centers.size():
		var tangent := centers[mini(i+1,centers.size()-1)]-centers[maxi(i-1,0)]
		var sea := tangent.cross(Vector3.UP).normalized()
		var width := .94 if i==0 else (.71 if i in [5,6,7] else .76)
		if i<=SHEETS+6:
			ridge.append(centers[i]-sea*width)
		garden.append(centers[i]+sea*width)
	garden.append(shade_frame()*Vector3(6.078,-.33,0))
	# 충돌선과 식생은 지도 좌표, 담과 골판의 위치·방향은 BayLane 내부 좌표다.
	for i in range(1,ridge.size()):
		var a := to_local(ridge[i-1])
		var run := (to_local(ridge[i])-a).slide(Vector3.UP)
		var side := run.normalized().cross(Vector3.UP)
		var axes := Basis(run.normalized(),Vector3.UP,side)
		var base := a+run*.5
		var length := run.length()
		if i>SHEETS+4:
			var cap := .83 if i==SHEETS+5 else .27
			piece(base+Vector3.UP*(cap*.5-.3)-side*.165,Vector3(length+.015,cap+.6,.308),"ridge_stone",axes)
			continue
		var top := 32.49
		var height := top-a.y+.55
		# 석축 밑동이 길 쪽으로 나오고 흰 담은 안쪽으로 물러난다.
		var lean := Basis(axes.x,Vector3.UP-side*.16,side)
		piece(base+Vector3.UP*(height*.5-.55)-side*(.41+.08*height),
			Vector3(length+.13,height,.996),"ridge_stone",lean)
		var sill := base+Vector3.UP*(top-a.y)-side*.56
		piece(sill+Vector3.UP*.478,Vector3(length+.045,.96,.25),"b5b2a4",axes)
		piece(sill+Vector3.UP*.096,Vector3(length+.047,.19,.267),"938e80",axes)
		piece(sill+Vector3.UP*.989,Vector3(length+.055,.079,.39),"444d4c",axes)
		for j in 5:
			piece(sill+axes.x*length*(j-2)*.2+Vector3.UP*1.035,
				Vector3(.055,.054,.41),"64665f",axes)
		if i in [1,3,6,10,12,13,15]:
			var p := to_global(a+run*.44-side*(height*.16-.11)+Vector3.UP*(top-a.y-.04))
			beds.append(["fern",p.x,p.y,p.z,.29+.05*sin(i),i*2.1])
	for i in range(1,garden.size()):
		var a := to_local(garden[i-1])
		var run := (to_local(garden[i])-a).slide(Vector3.UP)
		var side := run.normalized().cross(Vector3.UP)
		var axes := Basis(run.normalized(),Vector3.UP,side)
		var length := run.length()
		if i<=SHEETS:
			tin_panel(a,run,axes,i)
			continue
		if i>=13:
			var count := ceili(length/.11)
			for j in count:
				var foot := a+run*((j+.5)/count)
				var h := 1.17+.043*sin(i*12.5+j*3.91)
				piece(foot+side*.085+Vector3.UP*(h*.5-.23),Vector3(length/count-.004,h+.46,.059),["554439","68503d","584436"][(i+j)%3],axes)
			if i in [16,17]:
				var metal := Basis(run.normalized(),Vector3.UP,side)
				for k in 24:
					var q := a+run*((k+.5)/24.)+side*(.027+.011*(k%2))
					piece(q+Vector3.UP*.62,Vector3(length/24.+.001,1.18+.04*sin(k),.025),"625140" if k%7==0 else "64665f",metal)
			for h: float in [.27,1.09]:
				span(a+Vector3.UP*h,a+run+Vector3.UP*h,.076,.086,"625140")
			continue
		var top := 32.13-.2*floori((i-SHEETS-1)*.8)
		var cap := a+run*.5+Vector3.UP*(top-a.y)
		piece(cap+side*.094-Vector3.UP*1.62,Vector3(length+.014,3.24,.144),"817e74",axes)
		for row in 8:
			var mid := cap+side*.079-Vector3.UP*(.1+row*.2)
			var count := 3 if row%2==0 else 4
			for j in count:
				var x0 := maxf(0.,j-.5*(row%2))/3.
				var x1 := minf(3.,j+1.-.5*(row%2))/3.
				piece(mid+run*((x0+x1)*.5-.5),Vector3(length*(x1-x0)-.008,.19,.158),"938e80",axes)
		if i<SHEETS+7:
			piece(cap+side*.293-Vector3.UP*.4,Vector3(length+.03,.68,.283),"493c31",axes)
			var p := to_global(a+run*.61+side*.31)
			beds.append(["shrub",p.x,top-.24,p.z,.39+.085*cos(i*1.6),i*1.4])
			beds.append(["fern",p.x,top-.025,p.z-.26,.35,i*.83])
	return [ridge,garden]

# 푸른 골판의 골과 못에서 흐른 녹. 패널마다 윗선이 조금씩 내려간다.
func tin_panel(start: Vector3,run: Vector3,axes: Basis,index: int) -> void:
	var side := axes.z
	var length := run.length()
	var height := 1.66+.026*sin(index*1.8)
	var center := start+run*.5
	piece(center+side*.18-Vector3.UP*1.86,Vector3(length+.046,3.68,.36),"ridge_stone",axes)
	piece(center+side*.082+Vector3.UP*.75,Vector3(.062,1.74,.11),"4c4036",axes)
	for h: float in [.28,1.41]:
		piece(center+side*.061+Vector3.UP*h,Vector3(length+.036,.062,.057),"4c4036",axes)
	var panel := center+Vector3.UP*(height*.5-.076)
	piece(panel+side*.018,Vector3(length+.018,height+.152,.026),"819398",axes)
	var ribs := roundi(length/.068)
	for j in ribs:
		var foot := start+run*((j+.5)/ribs)
		var seam := foot+Vector3.UP*(height*.5-.076)
		piece(seam,Vector3(.026,height+.152,.017),"74868b",axes)
		if (j+index)%4!=0:
			continue
		for h: float in [.28,1.41]:
			var pin := foot+Vector3.UP*h-side*.012
			piece(pin,Vector3(.023,.023,.014),"4c4036",axes)
			var drip := .035+.14*absf(sin(index+j*4.+h))
			piece(pin-Vector3.UP*(drip*.5),Vector3(.011,drip,.004),"865c47",axes)
	piece(center+side*.012+Vector3.UP*height,Vector3(length+.012,.012,.046),"865c47",axes)
