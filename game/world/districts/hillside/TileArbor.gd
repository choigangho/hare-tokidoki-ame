extends "res://world/nature/Glory.gd"
## 마름모 석축 위의 붉은 타일집(B2353). 길 쪽 앞벽과 돌계단 쪽 옆벽을 구운 집 앞에 덧댄다(N284 H000 H045, N271 H270 H315).
## 흰 띠 아래는 콘크리트, 위는 가로로 긴 붉은 타일, 창턱 위부터는 흰 뿜칠 벽이다.
const CORNER := Vector3(113.51,31.05,-81.46)
const FRONT := Vector3(6.49,0,-3.99)
const SIDE := Vector3(-4.50,0,-5.97)
const BAND := 2.10
const TILE_TOP := 4.06
const WALL_TOP := 5.72
const LONG := 7.61
const DEEP := 3.26
const RED := "8a322d"
const STEEL := "8b9096"
const FRAME_WHITE := "c3c8ca"
const GRAINS_HERE := {"painted_wood":[RED],"painted":[STEEL,FRAME_WHITE,"d6d6d0"],"cement":["8f8d87"],"spray":["c6c5bf"],"pane":["77848c"]}

func plant() -> void:
	var tile := preload("res://world/districts/hillside/BayLane.gd").brick_finish("rose_tile")
	var axis := FRONT.normalized()
	transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),CORNER)
	var front := Face.new()
	add_child(front)
	front.dress(-LONG,.14,tile)
	front.window(-3.92,-.93,3.50,5.34)
	front.vent(-3.30,-2.82,2.30)
	front.meters(-4.45)
	front.finish_parts()
	front.finish_tubes(front.pipes,8)
	var side := Face.new()
	add_child(side)
	axis = SIDE.normalized()
	side.transform = transform.affine_inverse()*Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),CORNER)
	side.dress(-.14,DEEP,tile)
	side.window(.92,2.86,3.50,4.95)
	side.bay(DEEP,DEEP+1.75)
	side.finish_parts()
	side.finish_tubes(side.pipes,8)
	for item: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		item.visibility_range_end = 60.
		item.visibility_range_end_margin = 5.

class Face extends "res://world/buildings/Structure.gd":
	var pipes := {}

	func part_material(tint: String) -> Material:
		var grained := HarePartGrain.pick(GRAINS_HERE,tint)
		return grained if grained else super.part_material(tint)

	func block(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,tint: String) -> void:
		piece(Vector3(x0+x1,y0+y1,z0+z1)*.5,Vector3(x1-x0,y1-y0,z1-z0),tint)

	func dress(x0: float,x1: float,tile: Material) -> void:
		block(x0,x1,.3,BAND,.0,.10,"8f8d87")
		block(x0-.02,x1+.03,BAND,BAND+.13,.0,.20,"d6d6d0")
		var skin := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(x1-x0,TILE_TOP-BAND-.13,.14)
		box.material = tile
		skin.mesh = box
		skin.position = Vector3((x0+x1)*.5,(TILE_TOP+BAND+.13)*.5,.07)
		add_child(skin)
		block(x0,x1-.01,TILE_TOP,WALL_TOP,.0,.125,"c6c5bf")

	## 붉은 틀에 흰 알루미늄 미닫이 두 짝. 앞에는 아래가 배처럼 부른 쇠 난간을 단다.
	func window(x0: float,x1: float,low: float,high: float) -> void:
		block(x0,x1,low,high,.05,.13,"77848c")
		for y: float in [low,high-.07]:
			block(x0-.06,x1+.06,y,y+.07,.10,.21,RED)
		for x: float in [x0-.06,x1-.02]:
			block(x,x+.08,low,high,.10,.21,RED)
		var mid := (x0+x1)*.5
		for i in 2:
			var a := lerpf(x0+.02,x1-.02,i*.5)
			var b := lerpf(x0+.02,x1-.02,.5+i*.5)
			var z := .135+.02*i
			for x: float in [a,b-.05]:
				block(x,x+.05,low+.07,high-.07,z,z+.03,FRAME_WHITE)
			for y: float in [low+.07,high-.12]:
				block(a,b,y,y+.05,z,z+.03,FRAME_WHITE)
		var top := low+.86
		for y: float in [top,low+.10]:
			span(Vector3(x0-.05,y,.44 if y<top else .40),Vector3(x1+.05,y,.44 if y<top else .40),.028,.028,STEEL)
		for x: float in [x0-.05,mid,x1+.05]:
			span(Vector3(x,top,.12),Vector3(x,top,.41),.026,.026,STEEL)
			span(Vector3(x,low-.04,.12),Vector3(x,low+.10,.44),.026,.026,STEEL)
		var count := roundi((x1-x0)/.17)
		for i in count+1:
			var x := lerpf(x0,x1,float(i)/count)
			var last := Vector3(x,top,.40)
			for q: Vector2 in [Vector2(.46,.42),Vector2(.24,.49),Vector2(.10,.47),Vector2(.0,.38),Vector2(-.04,.24)]:
				var next := Vector3(x,low+q.x,q.y)
				span(last,next,.014,.014,STEEL)
				last = next

	func vent(x0: float,x1: float,low: float) -> void:
		block(x0,x1,low,low+.30,.10,.165,RED)
		for i in 4:
			var x := lerpf(x0+.05,x1-.05,(i+.5)/4.)
			block(x-.036,x+.036,low+.05,low+.25,.16,.168,"241f1e")

	## 벽에 붙은 계량기 함과 가스관
	func meters(x: float) -> void:
		block(x-.22,x+.22,2.75,3.30,.13,.33,"d6d6d0")
		block(x+.36,x+.58,2.45,2.85,.13,.27,STEEL)
		tube(pipes,Vector3(x+.47,3.45,.18),.018,1.2,STEEL)
		tube(pipes,Vector3(x,2.45,.20),.018,.62,STEEL)

	## 타일 벽 옆으로 내민 흰 칸. 위 절반은 창이다(N271 H315).
	func bay(x0: float,x1: float) -> void:
		block(x0,x1,1.95,3.42,.0,.46,"c6c5bf")
		block(x0,x1,3.42,4.72,.0,.40,"77848c")
		block(x0-.02,x1+.02,4.72,4.86,.0,.56,"d6d6d0")
		for x: float in [x0,(x0+x1)*.5-.03,x1-.06]:
			block(x,x+.06,3.42,4.72,.38,.45,FRAME_WHITE)
		for y: float in [3.42,4.66]:
			block(x0,x1,y,y+.06,.38,.46,FRAME_WHITE)
		tube(pipes,Vector3(x1-.12,1.55,.30),.045,.9,STEEL)
