extends RefCounted
## 육교 북쪽 광장의 돌 포장. 작은 화강석을 하나씩 놓는다. 돌마다 높이와 기울기가 조금 다르고 모서리가 닳았다(N198).
## 나눔은 Ground.gdshader 의 광장 무늬와 같아 돌 틈으로 비치는 바닥도 어둡다. 윤곽은 tools/world/plaza.py 의 PAVED 와 같다.
## 좌표는 (길을 가로질러 동쪽 o, 길을 따라 북서쪽 s) 순서다.
const PAVED := [Vector2(-1.32,-.85),Vector2(2.2,-.85),Vector2(3.35,-1.35),Vector2(6.2,1.3),Vector2(6.32,1.9),Vector2(6.32,13.),Vector2(3.4,13.3),
	Vector2(2.62,13.9),Vector2(2.62,16.2),Vector2(2.,17.5),Vector2(1.2,19.9),Vector2(-3.,20.1),Vector2(-3.,6.3),Vector2(-2.35,6.3),Vector2(-2.95,2.2)]
const BAND := Rect2(-.10,2.45,1.76,18.)
const MAT := Rect2(-.16,.12,1.86,1.86)
const SETT := Vector2(.236,.121)
# 돌 윗면이 구운 바닥보다 높은 만큼(m)
const LIFT := .016
const GREY := ["95989c","8a8d91","a0a2a4","808386"]
const PINK := ["a1968c","998d83","aa9f94","90867d"]
const PALE := ["a3a49d","9b9c96","abaca4"]
var tool := SurfaceTool.new()
var dice := RandomNumberGenerator.new()
var place: Callable

static func quad(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position,r.position+Vector2(r.size.x,0),r.end,r.position+Vector2(0,r.size.y)])

## at 은 (o, s, 바닥에서 뜬 높이)를 받아 자리를 돌려준다.
func build(at: Callable) -> ArrayMesh:
	place = at
	dice.seed = 198
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := PackedVector2Array(PAVED)
	for row in range(-12,168):
		var slide := SETT.x*(.5*posmod(row,2)+.10*sin(row*2.4))
		for k in range(-15,29):
			var r := Rect2(k*SETT.x-slide,row*SETT.y,SETT.x,SETT.y)
			if BAND.encloses(r) or MAT.encloses(r):
				continue
			var left: Array = Geometry2D.intersect_polygons(quad(r),edge)
			for hole: Rect2 in [BAND,MAT]:
				if not hole.intersects(r):
					continue
				var rest := []
				for part: PackedVector2Array in left:
					rest.append_array(Geometry2D.clip_polygons(part,quad(hole)))
				left = rest
			var family := GREY if dice.randf()<.56 else PINK
			for part: PackedVector2Array in left:
				stone(part,.0040+dice.randf()*.0020,.010,Color(family[dice.randi()%4] as String).lerp(Color("88817a"),.52),.004,.026)
	for i in 5:
		for j in range(-1,46):
			slab(Rect2(BAND.position+Vector2(i*.352,j*.40-.2*(i%2)),Vector2(.352,.40)),BAND,edge)
	for i in 4:
		for j in 4:
			slab(Rect2(MAT.position+Vector2(i,j)*.465,Vector2(.465,.465)),MAT,edge)
	return tool.commit()

func slab(r: Rect2,inside: Rect2,edge: PackedVector2Array) -> void:
	for part: PackedVector2Array in Geometry2D.intersect_polygons(quad(r),quad(inside)):
		for cut: PackedVector2Array in Geometry2D.intersect_polygons(part,edge):
			stone(cut,.0035,.005,Color(PALE[dice.randi()%3] as String),.002,.004)

# 돌 하나. gap 은 틈의 반, worn 은 닳은 모서리의 폭, uneven 은 높이 차, lean 은 기우는 정도다.
func stone(part: PackedVector2Array,gap: float,worn: float,tone: Color,uneven: float,lean: float) -> void:
	var outer: Array = Geometry2D.offset_polygon(part,-gap,Geometry2D.JOIN_MITER)
	if outer.is_empty():
		return
	var rim: PackedVector2Array = outer[0]
	var inner: Array = Geometry2D.offset_polygon(rim,-worn,Geometry2D.JOIN_MITER)
	if inner.is_empty() or (inner[0] as PackedVector2Array).size()!=rim.size():
		return
	var face: PackedVector2Array = inner[0]
	# 줄인 꼭짓점의 차례가 밀릴 수 있어 첫 점에 가까운 것부터 맞춘다.
	var shift := 0
	for i in face.size():
		if face[i].distance_squared_to(rim[0])<face[shift].distance_squared_to(rim[0]):
			shift = i
	tone = tone*dice.randf_range(.92,1.05)
	var mid := Vector2.ZERO
	for p in rim:
		mid += p/rim.size()
	var up := LIFT+dice.randf_range(-uneven,uneven)*.7
	var tilt := Vector2(dice.randf_range(-lean,lean),dice.randf_range(-lean,lean))
	var turn := Vector2(dice.randf(),dice.randf())*3.
	var top := []
	var low := []
	for i in rim.size():
		var a := face[(i+shift)%face.size()]
		top.append([place.call(a.x,a.y,up+(a-mid).dot(tilt)),a+turn])
		low.append([place.call(rim[i].x,rim[i].y,-.004),rim[i]+turn])
	for i in range(1,rim.size()-1):
		corner([top[0],top[i],top[i+1]],tone)
	for i in rim.size():
		var j := (i+1)%rim.size()
		corner([low[i],low[j],top[j]],tone*.72)
		corner([low[i],top[j],top[i]],tone*.72)

func corner(points: Array,tone: Color) -> void:
	var normal: Vector3 = ((points[1][0] as Vector3)-(points[0][0] as Vector3)).cross((points[2][0] as Vector3)-(points[0][0] as Vector3)).normalized()
	# 광장의 돌은 모두 위쪽이나 비스듬히 위를 본다. 엔진은 시계 방향을 앞면으로 그린다.
	if normal.y>0.:
		points.reverse()
	else:
		normal = -normal
	for p: Array in points:
		tool.set_color(tone)
		tool.set_normal(normal)
		tool.set_uv(p[1])
		tool.add_vertex(p[0])
