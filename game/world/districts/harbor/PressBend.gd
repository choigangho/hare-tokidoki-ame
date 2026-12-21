extends "res://world/buildings/Structure.gd"
## LN011 아래 열세 단. N276과 N281의 돌담과 기와, 판자 울타리를 지도 굽이에 맞췄다.
const ENTRY := Vector3(69.23,0,-78.56)
const CORNER := Vector3(66.09,0,-82.18)
var timber: Texture2D
var finish: Callable
var pipes := {}

func part_material(tint: String) -> Material:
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
	# 길을 따라 꺾인 담이 계단 옆에서 높아진다.
	tiled_wall(ENTRY,CORNER,32.65,33.64,.31)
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
	piece(frame*Vector3(0,sill-1.82,0),Vector3(length+.09,3.64,.47),"ridge_stone",frame.basis)
	piece(frame*Vector3(0,(sill+top)*.5,0),Vector3(length+.036,top-sill,.231),"b5b2a4",frame.basis)
	piece(frame*Vector3(0,sill+.052,0),Vector3(length+.04,.106,.253),"938e80",frame.basis)
	# 두 담이 만나는 안쪽에서는 낮은 쪽 기와만 모서리 앞에서 끝낸다.
	frame.origin -= axis*trim_end*.5
	length -= trim_end
	piece(frame*Vector3(0,top+.013,0),Vector3(length+.06,.052,.4),"444d4c",frame.basis)
	# 기와 한 장의 양 끝은 살짝 들어 올리고 이음 위로 둥근 마루가 이어진다.
	var count := ceili(length/.236)
	var pitch := length/count
	for i in count:
		var x := (i+.5)*pitch-length*.5
		for side: float in [-1.,1.]:
			var tile := frame.basis*Basis(Vector3.BACK,side*.24)
			piece(frame*Vector3(x+side*pitch*.25,top+.072,0),Vector3(pitch*.533,.045,.493),"505654" if i%4 else "474c4a",tile)
		piece(frame*Vector3(x,top+.153,0),Vector3(pitch-.004,.084,.153),"444d4c",frame.basis)

func west_screen() -> void:
	piece(Vector3(63.828,31.97,-83.97),Vector3(.387,3.27,3.12),"ridge_stone")
	piece(Vector3(63.427,31.97,-82.57),Vector3(.82,3.27,.35),"ridge_stone")
	for i in 4:
		var y := 33.702+.181*i
		var tint := "665548" if i%2 else "736252"
		piece(Vector3(63.84,y,-83.97),Vector3(.054,.174,3.12),tint)
		piece(Vector3(63.46,y,-82.48),Vector3(.812,.174,.062),tint)
	for z: float in [-82.48,-83.92,-85.43]:
		piece(Vector3(63.9,33.983,z),Vector3(.072,.782,.086),"51483f")
		for y: float in [33.713,34.231]:
			piece(Vector3(63.94,y,z),Vector3(.013,.02,.02),"444d4c")
	piece(Vector3(63.85,34.355,-83.97),Vector3(.157,.055,3.17),"51483f")
	# 표기가 닳은 원판과 아래로 번진 녹 자국.
	tube(pipes,Vector3(63.68,33.34,-82.362),.187,.045,"764139",0.,PI*.5)
	tube(pipes,Vector3(63.68,33.34,-82.335),.169,.014,"864f4c",0.,PI*.5)
	piece(Vector3(63.68,33.91,-82.37),Vector3(.047,.803,.037),"76695a")
	for dx: float in [-.068,.068]:
		span(Vector3(63.68,33.61,-82.341),Vector3(63.68+dx,33.50,-82.329),.008,.008,"51483f")
		tube(pipes,Vector3(63.68+dx,33.49,-82.324),.012,.015,"51483f",0.,PI*.5)
	for i in 5:
		var h := .25+.086*sin(i*4.)+.12*i
		piece(Vector3(63.655+i*.012,33.17-h*.5,-82.393),Vector3(.01,h,.008),"774938")
