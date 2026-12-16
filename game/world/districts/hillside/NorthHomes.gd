extends "res://world/buildings/Structure.gd"
## 북쪽 비탈의 B2093, B2101과 B2105. 모두 보행 구역 바깥의 외관이다.
const WOOD := "745039"
const TRIM := "503e33"
const PIPE := "68675e"
const STONE := "98948b"
const BLOCK := "777772"
const DARK_BLOCK := "6c6b63"
const CAP := "b2ae9f"
const IVORY := "e1d4bb"
const TILE := "50525b"
const SHED := "897166"
const LOW := Vector3(320.52,38.62,-305.65)
const HIGH := Vector3(346.52,41.68,-309.64)
# 물빼기 관 두 곳의 가로 위치와 줄눈 사이 높이. 벽 재질과 공유한다.
const LOW_DRAINS := Vector3(1.9,4.94,-1.075)
const HIGH_DRAINS := Vector3(.38,4.18,-1.075)
var grain: Dictionary = {}
var pipes := {}
var roof := SurfaceTool.new()
var panes := SurfaceTool.new()

func build(village: Node) -> void:
	grain = {WOOD:village.surface_texture("Wood098"),IVORY:village.surface_texture("Plaster001"),
			STONE:village.surface_texture("Concrete048")}
	grain[CAP] = grain[STONE]
	grain[BLOCK] = grain[STONE]
	grain[DARK_BLOCK] = grain[STONE]
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 서쪽 집은 안채를 뒤로 물리고 길 쪽으로 낮은 툇마루를 낸다.
	house(LOW,.046,13.42,5.48,1)
	house(HIGH,.064,13.46,6.32,2)
	house(Vector3(354.69,33.94,-279.24),.226,2.86,2.54,0)
	roof.set_material(village.finish("Roof"))
	var top := MeshInstance3D.new()
	top.mesh = roof.commit()
	add_child(top)
	panes.set_material(village.finish("Window"))
	var glass := MeshInstance3D.new()
	glass.mesh = panes.commit()
	add_child(glass)
	finish_parts()
	finish_tubes(pipes)
	for node: Node3D in get_children():
		if node is GeometryInstance3D:
			if node.visibility_range_end==0.:
				node.visibility_range_end = 260.
			node.visibility_range_end_margin = 12.

func part_material(tint: String) -> Material:
	if not grain.has(tint):
		return super.part_material(tint)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/Patina.gdshader")
	mat.set_shader_parameter("grain",grain[tint])
	mat.set_shader_parameter("noise_tex",grain[STONE])
	mat.set_shader_parameter("paint",Color(tint))
	mat.set_shader_parameter("surface_type",2 if tint==WOOD else (1 if tint==IVORY else 0))
	mat.set_shader_parameter("site_a",LOW)
	mat.set_shader_parameter("site_b",HIGH)
	mat.set_shader_parameter("outlets_a",LOW_DRAINS)
	mat.set_shader_parameter("outlets_b",HIGH_DRAINS)
	return mat

var origin: Vector3
var frame: Basis

func at(x: float,y: float,z: float) -> Vector3:
	return origin+frame*Vector3(x,y,z)

func board(x: float,y: float,z: float,w: float,h: float,d: float,color: String,tilt:=0.) -> void:
	piece(at(x,y,z),Vector3(w,h,d),color,frame*Basis(Vector3.RIGHT,tilt))

func house(site: Vector3,angle: float,w: float,d: float,floors: int) -> void:
	origin = site
	frame = Basis(Vector3.UP,angle)
	var eave := 2.72*floors if floors else 2.21
	var side := d*.5
	var width := w*.5
	var pitch := .348 if floors else .25
	var peak := eave+side*pitch
	var wall := IVORY if floors else SHED
	board(0,-1.29,0,w+.12,2.61,d+.12,STONE)
	board(0,eave*.5,0,w,eave,d,wall)
	# 박공 삼각형을 채우고 두 지붕 면 아래에 파풍판을 붙인다.
	var gable := SurfaceTool.new()
	gable.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.,1.]:
		for end: float in [-s*side,s*side,0.]:
			gable.set_normal(frame.x*s)
			gable.add_vertex(at(s*width,peak if end==0. else eave,end))
		var lip := side+(.56 if floors else .27)
		var reach := width+(.45 if floors else .22)
		var tilt := s*atan(pitch)
		var low := peak-pitch*lip
		var length_m := lip*sqrt(1.+pitch*pitch)
		board(0,(peak+low)*.5,s*lip*.5,reach*2,.133,length_m,TRIM,tilt)
		for u: float in [-1.,1.]:
			board(u*reach,(peak+low)*.5,s*lip*.5,.082,.185,length_m+.04,WOOD,tilt)
		for p: Vector2 in [Vector2(-s,0),Vector2(s,0),Vector2(s,1),Vector2(-s,0),Vector2(s,1),Vector2(-s,1)]:
			roof.set_normal(frame*Vector3(0,1,s*pitch).normalized())
			roof.set_uv(Vector2(1 if floors else 2,0))
			roof.set_color(Color(TILE if floors else SHED).srgb_to_linear())
			roof.add_vertex(at(p.x*(reach+.07),lerpf(peak,low,p.y)+.105,s*lip*p.y))
		board(0,low-.06,s*(lip+.035),reach*2,.093,.12,PIPE)
		var x := s*(width-.18)
		tube(pipes,at(x,low*.5-.21,s*(side+.093)),.049,low+.55,PIPE)
		span(at(x,low-.06,s*lip),at(x,low-.46,s*(side+.093)),.098,.092,PIPE)
		for j in range(ceili(low/1.32)):
			board(x,.34+j*1.32,s*(side+.07),.124,.036,.164,TRIM)
		if floors:
			for i in range(4):
				board(s*(width+.018),eave+.27+i*.078,0,.05,.046,.72,TRIM)
			for level in range(floors):
				for z: float in [-1.35,1.35]:
					window(Vector3(s*width,1.43+level*2.72,z),s*PI*.5,1.49,1.13,true)
	var end_wall := MeshInstance3D.new()
	gable.set_material(part_material(wall))
	end_wall.mesh = gable.commit()
	add_child(end_wall)
	board(0,peak+.14,0,w+(.99 if floors else .54),.175,.24,TILE if floors else SHED)
	if not floors:
		for j in range(19):
			board(-1.35+j*.15,1.08,side,.039,2.15,.045,TRIM)
		window(Vector3(0,1.34,side),0,1.07,.68,true)
		return
	for level in range(floors):
		var base := level*2.72
		for s: float in [-1.,1.]:
			board(0,base+.08,s*side,w+.05,.14,.12,TRIM)
			for j in range(6):
				board(-6.45+j*2.58,base+1.36,s*side,.106,2.72,.12,WOOD)
			for j in range(5):
				var x := (j-2)*2.58
				if s<0 and floors==1 and j in [0,2,3]:
					continue
				if s>0 and level==0 and j==1:
					door(x,side)
					continue
				var tall := s>0 and j in [2,3]
				window(Vector3(x,base+(1.08 if tall else 1.46),side*s),0. if s>0 else PI,
						2.26 if tall else 1.68,1.91 if tall else 1.11,s<0 or j==0)
	front_yard(side,5.31 if floors==2 else 4.51)
	if floors==2:
		var balcony := preload("res://world/districts/school/GymBalcony.gd").new()
		add_child(balcony)
		balcony.build()
		balcony.position = at(1.32,2.84,side)
		balcony.basis = frame*Basis(Vector3.UP,PI)
		board(1.32,2.76,side+.46,3.72,.16,.94,STONE)
	else:
		back_room(side)
		for j in range(9):
			board(1.29,.058,side+.067+j*.122,5.24,.088,.114,WOOD)
		for j in range(5):
			board(-1.18+j*1.24,-.39,side+.89,.135,.86,.135,TRIM)
		board(1.29,2.29,side+.55,5.65,.093,1.29,TILE,.135)
		for x: float in [-1.24,3.82]:
			board(x,1.12,side+.95,.106,2.2,.106,WOOD)

# 두 짝의 유리 깊이는 달라도 속커튼은 한 장으로 이어진다.
func pane(center: Vector3,axes: Basis,w: float,h: float,frost: bool,side: float,variant: float) -> void:
	var span_m := w if side==0. else w*.5-.034
	for corner: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
		var u := (corner.x-.5)*span_m
		var uv := Vector2((u+side*w*.25)/w+.5,corner.y)
		if frost:
			uv.x += 4.
		panes.set_uv(uv)
		panes.set_color(Color(variant,w/6.,h/4.))
		panes.set_normal(axes.z)
		panes.add_vertex(center+axes.x*u+axes.y*(corner.y-.5)*h)

func window(center: Vector3,yaw: float,w: float,h: float,frost: bool) -> void:
	var axes := frame*Basis(Vector3.UP,yaw)
	var c := origin+frame*center
	var variant := fposmod(c.x*.373+c.y*.178+c.z*.076,1.)
	piece(c+axes.z*.04,Vector3(w+.12,h+.12,.098),TRIM,axes)
	for sign_x: float in [-1.,1.]:
		var sash := c+axes.x*sign_x*w*.25+axes.z*(.115+.012*sign_x)
		pane(sash+axes.z*.02,axes,w,h,frost,sign_x,variant)
		piece(sash+axes.x*sign_x*(w*.25-.012),Vector3(.043,h,.068),TRIM,axes)
		piece(sash-axes.x*sign_x*(w*.25-.012),Vector3(.04,h,.061),WOOD,axes)
		piece(sash+axes.z*.026,Vector3(w*.5,.046,.056),WOOD,axes)
		if frost:
			for j in range(3):
				piece(sash+axes.x*(j-1)*w*.123+axes.z*.04,Vector3(.025,h,.037),WOOD,axes)
	piece(c-axes.y*(h*.5+.063)+axes.z*.094,Vector3(w+.24,.068,.24),PIPE,axes)
	piece(c+axes.y*(h*.5+.158)+axes.z*.181,Vector3(w+.38,.057,.431),TILE,axes*Basis(Vector3.RIGHT,.125))

func door(x: float,z: float) -> void:
	board(x,1.08,z,1.9,2.16,.18,TRIM)
	pane(at(x,1.29,z+.134),frame,1.72,1.54,true,0.,.67)
	for j in range(17):
		board(x-.84+.105*j,1.05,z+.15,.038,2.05,.039,WOOD)
	board(x,.53,z+.15,1.78,.09,.055,TRIM)
	board(x,2.27,z+.43,2.49,.112,.97,TILE,.16)
	board(x,-.095,z+.36,2.14,.21,.75,STONE)
	board(x,-.37,z+.58,2.26,.36,1.15,STONE)
	board(x+1.09,1.16,z+.129,.286,.32,.22,"924e39")
	board(x+1.09,1.24,z+.24,.25,.039,.025,TRIM)

func front_yard(side: float,edge: float) -> void:
	var vines := preload("res://world/nature/BankPlants.gd").new()
	add_child(vines)
	vines.transform = Transform3D(frame,origin)
	vines.terrace(edge,origin==HIGH)
	# 부엌 아래 좁은 마당은 비탈에 박힌 블록 축대 위에 놓는다.
	board(0,-2.21,(side+edge)*.5,13.69,3.5,edge-side,DARK_BLOCK)
	board(0,-.47,edge-.075,13.86,.112,.24,CAP)
	for row in range(9):
		var start := -6.84
		for col in range(19):
			var stop := minf(6.84,-6.84+(col+1)*.76-(row%2)*.38)
			if start>=stop:
				break
			board((start+stop)*.5,-.637-row*.219,edge,(stop-start)-.012,.206,.073,
				DARK_BLOCK if (row*5+col*3)%7<2 else BLOCK)
			start = stop
	var drains := LOW_DRAINS if origin==LOW else HIGH_DRAINS
	for x: float in [drains.x,drains.y]:
		# 벽 밖으로 나온 테두리와 안쪽 어둠을 두 겹으로 둔다.
		tube(pipes,at(x,drains.z,edge+.041),.057,.078,PIPE,0.,PI*.5)
		tube(pipes,at(x,drains.z,edge+.081),.043,.004,"292723",0.,PI*.5)
	# 문 앞 낮은 울타리와 마당 끝의 장대.
	for x: float in [-6.65,-5.25,-3.85,-1.31,.01,1.33,2.65,3.97,5.29,6.61]:
		board(x,-.052,edge-.069,.066,.77,.066,TRIM)
	for y: float in [-.24,.27]:
		board(-5.25,y,edge-.069,2.84,.082,.061,WOOD)
		board(2.65,y,edge-.069,7.96,.082,.061,WOOD)
	for j in range(46):
		var x := -6.59+j*.29
		if absf(x+2.58)>1.27:
			board(x,.015,edge-.1,.069,.517,.032,WOOD)
	if edge<5.:
		for j in range(4):
			board(-2.58,-.982-.077*j,edge+.072+j*.144,1.76,1.12-.154*j,.147,STONE)
	else:
		# 윗집 참을 돌담과 평행하게 꺾어 흙비탈에 내려앉힌다.
		board(-2.91,-2.13,edge+.423,1.17,3.4,.865,BLOCK)
		board(-2.91,-.468,edge+.423,1.22,.094,.904,STONE)
		for j in range(7):
			board(-3.625-j*.26,-2.23-.084*j,edge+.423,.262,3.26-.168*j,.863,BLOCK)
			board(-3.625-j*.26,-.636-.168*j,edge+.423,.272,.087,.90,STONE)
		for row in range(12):
			var left := -3.475-.26*minf(7.,floorf(row*.219/.168))
			var count := ceili((-2.335-left)/.65)
			var w := (-2.335-left)/count
			for k in range(count):
				board(left+w*(k+.5),-.627-row*.219,edge+.863,w-.012,.208,.055,
						BLOCK if (row+k)%3 else DARK_BLOCK)
		for x: float in [-2.38,-3.49,-4.4,-5.21]:
			var drop := maxf(0.,-x-3.49)*.646
			board(x,-.026-drop,edge+.826,.048,.908,.052,PIPE)
		span(at(-2.38,.421,edge+.826),at(-3.49,.421,edge+.826),.062,.058,PIPE)
		span(at(-3.49,.421,edge+.826),at(-5.21,-.69,edge+.826),.062,.058,PIPE)
		span(at(-2.38,.421,edge+.826),at(-2.38,.421,edge),.062,.058,PIPE)
	var flowers := preload("res://world/buildings/Border.gd").new().build(true)
	for x: float in [-5.71,-5.17,-4.51,-1.07,4.51,5.03]:
		var pot := MeshInstance3D.new()
		pot.mesh = flowers
		pot.position = at(x,-.455,edge-.42)
		pot.scale = Vector3.ONE*(.84+.19*sin(x*8.))
		pot.rotation.y = x
		pot.visibility_range_end = 42.
		add_child(pot)
	# 대나무 발의 가는 가로살과 양쪽 실.
	for i in range(37):
		board(2.59,2.052-i*.037,side+.234,2.19,.032,.021,"b49a66" if i%3 else "98794b")
	for x: float in [1.64,2.39,3.53]:
		board(x,1.39,side+.244,.018,1.39,.017,TRIM)
	board(2.59,.683,side+.247,2.23,.059,.054,WOOD)

func back_room(side: float) -> void:
	# 낮은 부엌 지붕, 골판 이음새와 반투명 미닫이.
	var z := -side-1.92
	board(1.22,.65,-side-.96,4.83,3.06,1.92,WOOD)
	for j in range(16):
		board(1.22,-.24+.151*j,z,4.85,.145,.049,WOOD if j%4 else "674631")
	board(1.22,2.274,z+1.02,5.34,.097,2.65,"597375",-.185)
	for j in range(15):
		board(-1.33+j*.365,2.339,z+1.02,.026,.049,2.65,PIPE,-.185)
	board(1.22,2.,z-.28,5.36,.142,.099,PIPE)
	window(Vector3(1.66,1.16,z),PI,2.91,.84,true)
	# 온수기에서 내려온 배관과 뒤쪽 가스통.
	board(-4.94,1.25,-side-.161,.61,.934,.338,"bcb6a2")
	for i in range(6):
		board(-4.94,1.598-i*.048,-side-.338,.46,.021,.02,PIPE)
	for x: float in [-5.13,-4.97,-4.78]:
		tube(pipes,at(x,.413,-side-.2),.021,.83,PIPE)
	board(-4.88,-.32,-side-.49,1.56,.66,1.01,STONE)
	for x: float in [-5.15,-4.62]:
		tube(pipes,at(x,.497,-side-.71),.213,1.01,"a5a9a4")
		tube(pipes,at(x,1.058,-side-.71),.112,.119,PIPE)
		tube(pipes,at(x,.61,-side-.71),.22,.038,PIPE)
	for x: float in [-1.46,3.89]:
		tube(pipes,at(x,.81,z-.248),.046,2.41,PIPE)
	# 지붕의 작은 안테나는 바다를 향한다.
	var base := at(-3.54,3.7,0)
	tube(pipes,base+Vector3.UP*.98,.022,2.09,PIPE)
	span(base+frame.z*.81+Vector3.UP*1.91,base-frame.z*.81+Vector3.UP*1.91,.033,.03,PIPE)
	for i in range(7):
		board(-3.54,5.628,-.76+i*.245,1.19-i*.082,.022,.027,PIPE)
