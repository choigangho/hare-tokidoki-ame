extends "res://world/districts/west/LookoutStair.gd"
## 위쪽 굽이(N070·N080)에서 내려다보이는 바로 아래 두 집의 지붕. 사진에서 재서 지었다.
## 옛 지붕을 걷고 벽 머리를 낮추는 일은 tools/world/lookout_fork.py 가 굽는 때 한다.

const KAWARA := Color(.35,.375,.43)
const METAL := "64574f"
## 기와집(B2231). 마루의 한 점과 마루가 남쪽으로 가는 방향
const HOME: Array[Vector2] = [Vector2(144.09,178.99),Vector2(145.65,183.79),Vector2(149.17,188.86),Vector2(149.78,189.72),
	Vector2(154.38,185.84),Vector2(148.92,177.69),Vector2(147.8,178.53),Vector2(146.83,177.05)]
const RIDGE_AT := Vector2(150.8,185.8)
const RIDGE_WAY := Vector2(-.565,-.825)
const RIDGE_TOP := 45.60
const FALL := .42

func build_roofs(_hill: HareHill,village: Node3D,height: Callable) -> void:
	if DisplayServer.get_name()=="headless":
		return
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	rubble = village.finish("Masonry")
	level_of = height
	dice.seed = 71
	wall = Transform3D.IDENTITY
	tile_house()
	upper_window()
	close("LowerRoofs_")

func ground(p: Vector2,y: float) -> Vector3:
	return Vector3(p.x,y,-p.y)

func tile_house() -> void:
	var across := Vector2(-RIDGE_WAY.y,RIDGE_WAY.x)
	var local := PackedVector2Array()
	for p in HOME:
		local.append(Vector2((p-RIDGE_AT).dot(RIDGE_WAY),(p-RIDGE_AT).dot(across)))
	var outline: PackedVector2Array = Geometry2D.offset_polygon(local,.56,Geometry2D.JOIN_MITER)[0]
	var tiles := SurfaceTool.new()
	tiles.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plates := SurfaceTool.new()
	plates.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := Vector3(RIDGE_WAY.x,0,-RIDGE_WAY.y)
	var stretch := sqrt(1.+FALL*FALL)
	# [앞, 뒤, 마루가 높아지는 만큼, 골판인가]. 북쪽 끝은 갈색 골판이고 기와는 두 토막이다.
	for part: Array in [[-6.,0.,-.10,true],[0.,2.52,.10,false],[2.52,12.,0.,false]]:
		var top := RIDGE_TOP+float(part[2])
		var from := INF
		var to := -INF
		for q: float in [-1.,1.]:
			var strip := PackedVector2Array([Vector2(part[0],0),Vector2(part[1],0),Vector2(part[1],9.*q),Vector2(part[0],9.*q)])
			for shape: PackedVector2Array in Geometry2D.intersect_polygons(outline,strip):
				var at := func(v: Vector2,lift := 0.) -> Vector3: return ground(RIDGE_AT+RIDGE_WAY*v.x+across*v.y,top-FALL*absf(v.y)+lift)
				var a0 := INF
				var a1 := -INF
				var deep := 0.
				for v in shape:
					a0 = minf(a0,v.x)
					a1 = maxf(a1,v.x)
					deep = maxf(deep,absf(v.y))
				from = minf(from,a0)
				to = maxf(to,a1)
				var side := Vector3(across.x,0,-across.y)*q
				var down := (side-Vector3.UP*FALL).normalized()
				var faces := Geometry2D.triangulate_polygon(shape)
				var up := down.cross(along).normalized()
				up = up if up.y>0. else -up
				# 아랫면과, 골판이면 윗면도
				for lift: float in ([-.06,.0] if part[3] else [-.06]):
					var out := up if lift==0. else -up
					var tint := Color(METAL) if lift==0. else Color("4d4038")
					for k in range(0,faces.size(),3):
						var three := [at.call(shape[faces[k]],lift),at.call(shape[faces[k+1]],lift),at.call(shape[faces[k+2]],lift)]
						if ((three[1]-three[0]) as Vector3).cross(three[2]-three[0]).dot(out)>0.:
							three.reverse()
						for v: Vector3 in three:
							plates.set_color(tint)
							plates.set_normal(out)
							plates.add_vertex(v)
				if part[3]:
					var x := a0+.24
					while x<a1-.1:
						for bit: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x,.02*q),Vector2(x,9.*q)]),shape):
							span(at.call(bit[0],.015),at.call(bit[-1],.015),.030,.035,METAL)
						x += .43
				else:
					var keep := PackedVector2Array()
					for v in shape:
						keep.append(Vector2(v.x-a0,absf(v.y)*stretch))
					pantiles(tiles,at.call(Vector2(a0,0)),along,down,a1-a0,deep*stretch,4,keep,KAWARA,.45,.48)
				# 처마와 박공 널
				for k in shape.size():
					var a := shape[k]
					var b := shape[(k+1)%shape.size()]
					if (absf(a.y)<.01 and absf(b.y)<.01) or a.distance_to(b)<.05:
						continue
					if absf(a.x-b.x)<.01 and (absf(a.x-float(part[0]))<.01 or absf(a.x-float(part[1]))<.01):
						if not part[3]:
							span(at.call(a,.05),at.call(b,.05),.15,.13,"6f747a")
						continue
					span(at.call(a,-.06),at.call(b,-.06),.05,.13,"54443a")
					# 비스듬히 잘린 가장자리는 둥근 기와를 얹어 톱니를 가린다.
					if not part[3] and absf(a.x-b.x)>.05 and absf(a.y-b.y)>.05:
						span(at.call(a,.05),at.call(b,.05),.24,.12,"6f747a")
		var u := ground(RIDGE_AT+RIDGE_WAY*from,top)
		var v := ground(RIDGE_AT+RIDGE_WAY*to,top)
		if part[3]:
			span(u+Vector3.UP*.03,v+Vector3.UP*.03,.20,.07,"6b5d59")
		else:
			span(u+Vector3.UP*.10,v+Vector3.UP*.10,.24,.24,"585d63")
			span(u+Vector3.UP*.25,v+Vector3.UP*.25,.17,.09,"70757b")
	tiled(tiles,"LowerKawara",.62)
	tiled(plates,"LowerPlates",.55)

# 갈색 집(B1968) 위층의 비탈 쪽 벽에 난 창과 갈색 차양
func upper_window() -> void:
	var way := Vector3(2.84,0,3.36).normalized()
	var out := Vector3(-way.z,0,way.x)
	if out.x>0.:
		out = -out
	var axes := Basis(way,Vector3.UP,way.cross(Vector3.UP))
	var middle := Vector3(151.43,42.36,-192.25)+way*.35
	piece(middle+out*.10,Vector3(1.86,1.16,.22),"d9d9d2",axes)
	piece(middle+out*.215,Vector3(1.62,.92,.02),"46565c",axes)
	for x: float in [-.82,0.,.82]:
		piece(middle+out*.23+way*x,Vector3(.05,.98,.04),"8d9392",axes)
	for h: float in [-.47,.47]:
		piece(middle+out*.23+Vector3.UP*h,Vector3(1.68,.05,.05),"8d9392",axes)
	piece(middle+out*.30+Vector3.UP*.66,Vector3(2.15,.05,.66),METAL,axes)
