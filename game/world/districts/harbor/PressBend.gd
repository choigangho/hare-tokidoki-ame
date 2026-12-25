extends "res://world/buildings/Structure.gd"
## LN011 아래 열세 단. N276과 N281의 돌담과 기와, 판자 울타리를 지도 굽이에 맞췄다.
const ENTRY := Vector3(69.23,0,-78.56)
const CORNER := Vector3(66.09,0,-82.18)
var timber: Texture2D
var finish: Callable
var pipes := {}
var screen_edge := PackedVector3Array()

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"painted":["859396","747e80","7d898b"],
	"glazed":["6c6f6e","767977","6f7270"]}

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint=="press_plaster":
		var cement := finish.call("938e80") as ShaderMaterial
		if not cement:
			return finish.call("b5b2a4")
		var plaster := ShaderMaterial.new()
		plaster.shader = preload("res://shaders/PressSteps.gdshader")
		plaster.set_shader_parameter("grain",cement.get_shader_parameter("grain"))
		plaster.set_shader_parameter("plaster",true)
		return plaster
	if tint=="press_stone":
		var rock := finish.call("ridge_stone") as ShaderMaterial
		if not rock:
			return finish.call("ridge_stone")
		var stone := rock.duplicate() as ShaderMaterial
		stone.set_shader_parameter("garden_bank",true)
		stone.set_shader_parameter("bend_bank",true)
		return stone
	if timber and tint in ["665548","736252","51483f","774938"]:
		var board := super.part_material(tint) as StandardMaterial3D
		board.albedo_texture = timber
		board.uv1_triplanar = true
		board.uv1_world_triplanar = true
		board.albedo_color *= Color(1.48,1.48,1.48)
		return board
	return finish.call(tint)

func build(material_for: Callable,beds: Array,wood: Texture2D) -> PackedVector3Array:
	timber = wood
	finish = material_for
	west_screen()
	flank_stones()
	lower_screen(beds)
	# 기와 너머 비탈의 나무는 담 바깥으로 가는 가지만 내민다.
	for i in 5:
		var root := ENTRY.lerp(CORNER,(i+.36)/5.)+Vector3(.86,31.88,-.71)
		var fork := root+Vector3(.09*sin(i),1.55+.21*cos(i),.19)
		span(root-Vector3.UP*.48,fork,.103,.111,"51483f")
		for j in 4:
			var tip := fork+Vector3(.59*sin(j*2.4+i)-.34,.53+.28*j,.42*cos(j*2.4)+.25)
			span(fork,tip,.042,.035,"665548")
			beds.append(["shrub",tip.x,tip.y-.12,tip.z,.61+.11*sin(i+j),i*.73+j])
	# 길을 따라 꺾인 담이 계단 옆에서 높아진다.
	tiled_wall(ENTRY,CORNER,32.65,33.64,.31)
	# N281과 N299 양쪽에 이어지는 기와 담. 사진 사이 구간은 기존 측구 곡선으로 추정.
	var ridge := PackedVector3Array([Vector3(77.49,0,-72.18),Vector3(75.21,0,-73.06),
		Vector3(73.16,0,-74.29),Vector3(71.52,0,-75.99),ENTRY])
	for i in range(1,ridge.size()):
		tiled_wall(ridge[i-1],ridge[i],32.31+.085*i,33.36+.07*i)
	tiled_wall(Vector3(66.09,0,-81.60),Vector3(66.09,0,-83.56),33.01,34.11)
	tiled_wall(Vector3(66.104,0,-83.54),Vector3(66.104,0,-85.57),33.94,34.94)
	# 보행 영역 밖이라 구운 지면에서 뿌리마다 높이를 읽어 두었다.
	const SOIL := [31.97,31.96,31.97,32.07,32.24,32.47,32.61]
	for i in SOIL.size():
		var p := ENTRY.lerp(CORNER,i/6.)
		beds.append(["shrub",p.x+1.09,SOIL[i]-.055,p.z-.45,.65+.095*sin(i*2.),i*1.7])
	for p: Vector3 in [Vector3(67.34,33.37,-83.93),Vector3(67.43,33.82,-84.92),
			Vector3(63.26,33.35,-82.94),Vector3(63.29,33.76,-84.14)]:
		beds.append(["shrub",p.x,p.y,p.z,.63,p.z*1.3])
	finish_tubes(pipes,24)
	finish_parts()
	var front := ENTRY.direction_to(CORNER).cross(Vector3.UP)*.235
	var edge := PackedVector3Array()
	for i in range(1,ridge.size()):
		var offset := ridge[i-1].direction_to(ridge[i]).cross(Vector3.UP)*.235
		for j in 3:
			edge.append(ridge[i-1].lerp(ridge[i],j/3.)-offset+Vector3.UP*(31.27-.07*i))
	var segments := ceili(ENTRY.distance_to(CORNER)/1.4)
	for i in segments+1:
		var t := float(i)/segments
		edge.append(ENTRY.lerp(CORNER,t)-front+Vector3.UP*lerpf(31.22,31.48,t))
	return edge

func tiled_wall(a: Vector3,b: Vector3,sill: float,top: float,trim_end := 0.) -> void:
	var run := b-a
	var length := run.length()
	var axis := run.normalized()
	var out := axis.cross(Vector3.UP)
	var frame := Transform3D(Basis(axis,Vector3.UP,out),a.lerp(b,.5))
	piece(frame*Vector3(0,sill-1.82,0),Vector3(length+.09,3.64,.47),"press_stone",frame.basis)
	piece(frame*Vector3(0,(sill+top)*.5,0),Vector3(length+.036,top-sill,.231),"press_plaster",frame.basis)
	piece(frame*Vector3(0,sill+.052,0),Vector3(length+.04,.106,.253),"938e80",frame.basis)
	# 두 담이 만나는 안쪽에서는 낮은 쪽 기와만 모서리 앞에서 끝낸다.
	frame.origin -= axis*trim_end*.5
	length -= trim_end
	piece(frame*Vector3(0,top+.013,0),Vector3(length+.06,.052,.4),"6c6f6e",frame.basis)
	# 기와 한 장의 양 끝은 살짝 들어 올리고 이음 위로 둥근 마루가 이어진다.
	var count := ceili(length/.236)
	var pitch := length/count
	for i in count:
		var x := (i+.5)*pitch-length*.5
		var tip := frame*Vector3(x,top+.103,-.24)
		for j in 5:
			var angle := (j-2)*.36
			var joint := frame.basis*Basis(Vector3.BACK,angle)
			var pos := tip+axis*(sin(angle)*.133)+Vector3.UP*(.09-cos(angle)*.133)
			piece(pos,Vector3(.055,.026,.057),"383c39" if i%3 else "454746",joint)
		for side: float in [-1.,1.]:
			var tile := frame.basis*Basis(Vector3.BACK,side*.24)
			piece(frame*Vector3(x+side*pitch*.25,top+.072,0),Vector3(pitch*.533,.045,.493),"767977" if i%4 else "6f7270",tile)
		piece(frame*Vector3(x,top+.153,0),Vector3(pitch-.004,.084,.153),"6c6f6e",frame.basis)

func west_screen() -> void:
	piece(Vector3(63.828,31.97,-83.97),Vector3(.387,3.27,3.12),"press_stone")
	piece(Vector3(63.427,31.97,-82.57),Vector3(.82,3.27,.35),"press_stone")
	for i in 4:
		var y := 33.702+.181*i
		var tint := "665548" if i%2 else "736252"
		piece(Vector3(63.84,y,-83.97),Vector3(.054,.174,3.12),tint)
		piece(Vector3(63.46,y,-82.48),Vector3(.812,.174,.062),tint)
	for z: float in [-82.48,-83.92,-85.43]:
		piece(Vector3(63.9,33.983,z),Vector3(.072,.782,.086),"51483f")
		for y: float in [33.713,34.231]:
			piece(Vector3(63.94,y,z),Vector3(.013,.02,.02),"6c6f6e")
	piece(Vector3(63.85,34.355,-83.97),Vector3(.157,.055,3.17),"51483f")
	# 표기가 닳은 원판과 아래로 번진 녹 자국.
	tube(pipes,Vector3(63.76,33.34,-82.362),.187,.045,"764139",0.,PI*.5)
	tube(pipes,Vector3(63.76,33.34,-82.335),.169,.014,"a46060",0.,PI*.5)
	piece(Vector3(63.76,34.55,-82.37),Vector3(.072,2.10,.069),"76695a")
	for dx: float in [-.068,.068]:
		span(Vector3(63.76,33.61,-82.341),Vector3(63.76+dx,33.50,-82.329),.008,.008,"51483f")
		tube(pipes,Vector3(63.76+dx,33.49,-82.324),.012,.015,"51483f",0.,PI*.5)
	for i in 5:
		var h := .25+.086*sin(i*4.)+.12*i
		piece(Vector3(63.735+i*.012,33.17-h*.5,-82.389),Vector3(.01,h,.008),"774938")

# N276에서 원판 맞은편으로 이어지는 골판. 아래쪽 집과 길 사이 비탈 끝을 따른다.
func lower_screen(beds: Array) -> void:
	screen_edge = PackedVector3Array([
		Vector3(61.45,31.38,-80.97),Vector3(62.,31.36,-80.71),
		Vector3(63.,31.33,-80.22),Vector3(64.,31.29,-79.78),
		Vector3(65.,31.24,-79.12),Vector3(66.,31.18,-78.41),
		Vector3(66.36,31.14,-78.01)])
	for i in range(1,screen_edge.size()):
		var a := screen_edge[i-1]
		var b := screen_edge[i]
		var axis := (b-a).slide(Vector3.UP).normalized()
		var back := axis.cross(Vector3.UP)
		var frame := Basis(axis,Vector3.UP,back)
		var length := (b-a).dot(axis)
		var mid := (a+b)*.5
		var high := 1.61+.12*sin(i*1.43)
		var tint := "859396" if i%3 else "747e80"
		piece(mid+back*.04-Vector3.UP*1.32,Vector3(length+.06,2.95,.18),"ridge_stone",frame)
		piece(mid+Vector3.UP*(high*.5-.06),Vector3(length+.022,high+.12,.028),tint,frame)
		var n := roundi(length/.058)
		for j in n:
			var p := mid+axis*length*((j+.5)/n-.5)-back*.014
			piece(p+Vector3.UP*(high*.5-.06),Vector3(.023,high+.12,.012),"7d898b",frame)
			if (j+7*i)%6==0:
				var stain := .062+.16*absf(sin(j+i))
				piece(p+Vector3.UP*(high-.17-stain*.5)-back*.008,Vector3(.009,stain,.005),"774938",frame)
		piece(a-back*.026+Vector3.UP*.68,Vector3(.057,1.84,.064),"774938",frame)
		if i<3:
			for y: float in [.38,1.18]:
				span(a-back*.057+Vector3.UP*y,b-back*.057+Vector3.UP*y,.032,.042,"774938")
		for j in 3:
			var root := a.lerp(b,(j+.5)/3.)+back*(.55+.11*cos(i+j))
			var top := root+Vector3.UP*(1.33+.24*sin(i*2.+j))
			piece((root+top-Vector3.UP*.85)*.5,Vector3(.065,top.y-root.y+.85,.057),"51483f",frame)
			beds.append(["shrub",top.x,top.y-.22,top.z,.62+.15*cos(i+j),i+j*.82])

# N276 사진에서 추정한 각 단의 오른쪽·왼쪽 끝 깊이, 중앙의 휨, 높이.
# 아랫단은 왼쪽 돌담을 감싸며 벌어지고 중간부터 윗길 쪽으로 방향을 바꾼다.
const COURSES := [
	Vector4(81.54,82.34,-.058,31.494), Vector4(81.81,82.50,-.022,31.688),
	Vector4(82.12,82.64,.042,31.851), Vector4(82.53,82.81,.017,32.044),
	Vector4(82.84,83.04,.062,32.213), Vector4(83.16,83.22,.037,32.392),
	Vector4(83.48,83.40,-.017,32.568), Vector4(83.77,83.58,-.062,32.751),
	Vector4(84.03,83.88,-.031,32.924), Vector4(84.29,84.21,.045,33.112),
	Vector4(84.57,84.60,.053,33.276), Vector4(84.92,84.98,.019,33.462),
	Vector4(85.26,85.30,-.018,33.628)]
const FOOTPRINT := Rect2(64.07,-85.6,1.70,4.15)

static func edge_depth(i: int,t: float) -> float:
	if i==COURSES.size():
		return 85.61
	var c: Vector4 = COURSES[i]
	return lerpf(c.x,c.y,t)+4.*t*(1.-t)*(c.z+.012*sin(t*TAU+i))

static func step_floor(at: Vector2,ground: float) -> float:
	var t := (65.77-at.x)/FOOTPRINT.size.x
	for i in range(COURSES.size()-1,-1,-1):
		if -at.y>=edge_depth(i,t):
			return COURSES[i].w
	return ground

func worn_steps(grain: Texture2D) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/PressSteps.gdshader")
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("pale",2.1)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 276135
	for i in COURSES.size():
		var level: float = COURSES[i].w
		var rise: float = level-COURSES[i-1].w if i>0 else .245
		var prev := PackedVector3Array()
		var colors := PackedColorArray()
		var base := Color("afbac1").srgb_to_linear()*rng.randf_range(.96,1.23)
		for j in 31:
			var t := j/30.
			var start := edge_depth(i,t)
			var depth := edge_depth(i+1,t)-start
			var p := Vector3(65.77-FOOTPRINT.size.x*t,level,-start)
			var wear := sin(t*PI)
			var chip := rng.randf_range(.003,.022)+.014*pow(absf(sin(j*.42+i*2.3)),5.)
			var band := PackedVector3Array([
				p+Vector3(0,-rise-.018,.004),
				p+Vector3(0,-.017-chip*.54,chip),
				p+Vector3(0,-.003-chip*.59,chip*.49),
				p+Vector3(0,.003-chip*.14,-.025-chip*.58),
				p+Vector3(0,-.003*wear,-depth*.58),
				p+Vector3(0,0.,-depth-.007)])
			var tint := base*rng.randf_range(.86,1.06)*(.68+.32*wear)
			# 챌면의 그늘은 조명에 맡긴다.
			var shades := PackedColorArray([tint*.66,tint*.74,tint*.82,tint,tint*.95,tint*.80])
			if j>0:
				for k in 5:
					for idx: int in [k,k+6,k+7,k,k+7,k+1]:
						var q := prev[idx] if idx<6 else band[idx-6]
						var color := colors[idx] if idx<6 else shades[idx-6]
						color.a = 1.
						surface.set_smooth_group(-1 if k<3 else 3)
						surface.set_color(color)
						surface.set_uv(Vector2(q.x,q.z-q.y))
						surface.add_vertex(q)
			prev = band
			colors = shades
	surface.generate_normals()
	var stone := MeshInstance3D.new()
	stone.mesh = surface.commit()
	add_child(stone)

# 양쪽 측구 안쪽에 기울여 쌓은 막돌. 윗단으로 가며 옹벽과 만나게 한다.
func flank_stones() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 276
	for side: float in [-1.,1.]:
		var left := side<0.
		var x := 64. if left else 65.84
		var start := 82.445 if left else 81.515
		var length := 85.58-start
		for i in 8:
			var z := start+length*(i+.5)/8.
			var toe := 31.35+2.11*i/8.
			var top := 33.575 if left else (33.01 if z<83.56 else 33.94)
			var height := top-toe
			if height<.1:
				continue
			var a := flank_offset(i/8.,side)
			var b := flank_offset((i+1)/8.,side)
			var slope := (a-b)*8./length
			var lean := Basis(Vector3.RIGHT,Vector3.UP+Vector3.RIGHT*side*.094,Vector3.BACK+Vector3.RIGHT*slope)
			var inset := (a+b)*.5+rng.randf_range(-.006,.006)
			var center := Vector3(x+inset+side*.047*height,toe+height*.5,-z)
			piece(center,Vector3(.307,height,length/8.+.041),"press_stone",lean)

func flank_offset(t: float,side: float) -> float:
	# 아랫단에서는 오른쪽이 먼저 좁아지고 중간 참 위로 두 벽이 함께 휜다.
	var pinch := .118*sin(PI*t)
	var drift := -.061*sin(t*TAU)+.014*cos(3.*PI*t)
	return drift-side*pinch
