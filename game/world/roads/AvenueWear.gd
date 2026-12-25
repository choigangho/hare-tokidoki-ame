class_name HareAvenueWear extends Node3D
## 큰길 차도의 손때. 수도관을 묻고 덧댄 자국, 때운 네모, 메운 금, 맨홀을 길 표면에 얇게 얹는다.
## 자리와 크기는 추정이다. 색은 꼭짓점에 넣고 한 번에 그린다. 가로 위치 d는 +가 선로 쪽이다.
const Walk := preload("res://player/Walk.gd")
const LIFT := .0135
# 선로 맞은편 가게 앞의 소화전 뚜껑(N303 H135)
const HYDRANT := Vector2(29.40,-4.31)
var tool := SurfaceTool.new()
var road: Node3D
var rng := RandomNumberGenerator.new()
var lift := LIFT
# 있으면 길 높이를 걷는 바닥에서 읽는다.
var walker: Walk

func build(avenue: Node3D,grain: Texture2D) -> void:
	name = "AvenueWear"
	road = avenue
	rng.seed = 773
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 긴 관로 자국: 남쪽 차로 가운데에서 맨홀끼리 잇는다. 이음매마다 색이 조금 다르다.
	for item: Array in [[6.,15.4,-1.15,.92,.70],[15.4,25.,-1.15,.92,.76],[25.,33.5,-1.05,.98,.66],[46.,58.,2.35,.86,.72]]:
		patch(item[0],item[1],item[2],item[3],item[4])
	# 길을 가로지른 자국과 네모난 땜질
	for item: Array in [[11.2,12.3,1.7,4.2,.63],[28.6,29.7,1.1,5.0,.74],[38.6,40.2,2.6,1.5,.80],[43.0,44.5,.2,1.3,.60],[52.1,53.5,-1.7,1.9,.68],[20.3,21.5,3.1,1.1,.62],[35.0,36.2,2.9,1.4,.84]]:
		patch(item[0],item[1],item[2],item[3],item[4])
	# 타르로 메운 금
	for item: Array in [[7.6,3.3,10.2,2.0],[16.8,.3,19.4,2.6],[22.6,-2.2,24.4,-3.3],[31.4,2.8,34.6,3.9],[40.0,1.9,45.5,2.6],[47.4,-.5,49.0,-3.0],[55.2,-2.6,59.0,-1.9]]:
		seam(item[0],item[1],item[2],item[3])
	close(grain)
	lids([[6.0,-1.15,"manhole"],[15.4,-1.15,"manhole_plain"],[25.,-1.1,"manhole"],[33.5,-1.05,"manhole_plain"],[12.8,2.9,"manhole_plain"],[41.7,-2.6,"lid_hydrant"],[46.,2.35,"manhole_plain"],[58.,2.35,"manhole"]])

## 육교 서쪽 큰길에서 역 앞 가게를 마주한 갓길
func build_shops(avenue: Node3D,grain: Texture2D,walk: Walk) -> void:
	name = "ShopRoadWear"
	road = avenue
	walker = walk
	rng.seed = 303
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	shop_side()
	close(grain)
	lids([[HYDRANT.x,HYDRANT.y,"lid_hydrant",.66]])
	worn_yellow()

func close(grain: Texture2D) -> void:
	var node := MeshInstance3D.new()
	node.name = "AvenueRepairs"
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 120.
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/RoadPatch.gdshader")
	mat.set_shader_parameter("grain",grain)
	node.material_override = mat
	add_child(node)

func lids(items: Array) -> void:
	var gear := HareStreetProps.new()
	gear.name = "AvenueLids"
	add_child(gear)
	for item: Array in items:
		var at := spot(item[0],item[1])
		var way := spot(item[0]+.5,item[1])-spot(item[0]-.5,item[1])
		gear.put(item[2],Transform3D(Basis.looking_at(way,Vector3.UP)*(item[3] if item.size()>3 else 1.),at+Vector3.UP*(.004-(.006 if walker else 0.))))
	gear.finish()

# 소화전 둘레의 노란 칠은 바퀴에 반쯤 지워지고 흙먼지가 앉았다(N303 H180).
func worn_yellow() -> void:
	var marks := HareMarks.new(3031)
	marks.name = "HydrantWear"
	add_child(marks)
	var way := (spot(HYDRANT.x+.5,HYDRANT.y)-spot(HYDRANT.x-.5,HYDRANT.y)).normalized()
	var side := way.cross(Vector3.UP)
	var core := spot(HYDRANT.x,HYDRANT.y)
	for item: Array in [[-.24,.10,.34],[.23,-.12,.30],[.05,.21,.30],[-.12,-.21,.26],[.25,.17,.24],[.0,.0,.50]]:
		marks.put("tarmac",core+way*item[0]+side*item[1]+Vector3.UP*.012,Vector3.UP,Vector2.ONE*float(item[2]),.9,item[0]*9.,Color("4c4a46"))
	marks.finish()

func spot(i: float,d: float) -> Vector3:
	var k := floori(i)
	var p := (road.point_at(k,d) as Vector3).lerp(road.point_at(k+1,d),i-k)
	if walker:
		var y := walker.height_at(Vector2(p.x,p.z))
		if is_finite(y):
			p.y = maxf(p.y,y)
	return p+Vector3.UP*lift

func corner(p: Vector3,tint: Color) -> void:
	tool.set_color(tint)
	tool.set_normal(Vector3.UP)
	tool.set_uv(Vector2(p.x,p.z)*.42)
	tool.add_vertex(p)

func face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	var flip := (b-a).cross(c-a).y>0.
	for p: Vector3 in ([a,c,b,a,d,c] if flip else [a,b,c,a,c,d]):
		corner(p,tint)

## d는 가운데, wide는 폭, dark는 둘레보다 어두운 정도다. 가장자리에는 메운 줄을 두른다.
func patch(i0: float,i1: float,d: float,wide: float,dark: float) -> void:
	var steps := maxi(1,ceili(i1-i0))
	dark -= .37
	var tone := Color(dark*.40,dark*.435,dark*.47)
	var tar := Color(.13,.13,.14)
	var h := wide*.5
	for k in steps:
		var a := lerpf(i0,i1,float(k)/steps)
		var c := lerpf(i0,i1,float(k+1)/steps)
		face(spot(a,d-h),spot(a,d+h),spot(c,d+h),spot(c,d-h),tone)
		for s: float in [-1.,1.]:
			var wobble := rng.randf_range(.022,.042)
			face(spot(a,d+s*h)+Vector3.UP*.001,spot(a,d+s*(h+wobble))+Vector3.UP*.001,spot(c,d+s*(h+wobble))+Vector3.UP*.001,spot(c,d+s*h)+Vector3.UP*.001,tar)
	var size := spot(i0,d).distance_to(spot(i0+1.,d))
	for i: float in [i0,i1]:
		var w := .034/size
		face(spot(i-w*.5,d-h)+Vector3.UP*.001,spot(i-w*.5,d+h)+Vector3.UP*.001,spot(i+w*.5,d+h)+Vector3.UP*.001,spot(i+w*.5,d-h)+Vector3.UP*.001,tar)

## 구불거리는 금을 따라 부은 검은 줄
func seam(i0: float,d0: float,i1: float,d1: float) -> void:
	var n := maxi(14,ceili(absf(i1-i0)*3.))
	var last := spot(i0,d0)
	var drift := 0.
	for k in range(1,n+1):
		var t := float(k)/n
		drift = clampf(drift+rng.randf_range(-.16,.16),-.35,.35)
		var next := spot(lerpf(i0,i1,t),lerpf(d0,d1,t)+drift*sin(PI*t))
		var side := (next-last).cross(Vector3.UP).normalized()*rng.randf_range(.018,.034)
		face(last-side,last+side,next+side,next-side,Color(.12,.12,.13))
		last = next

## 가게 앞 갓길. 소화전 뚜껑에서 사방으로 번진 금과 움푹 꺼진 자리(N303 H135·H180).
func shop_side() -> void:
	lift = .030
	for run: Array in [
			[.024,29.82,-3.95,29.87,-4.28,29.78,-4.61,29.51,-4.75,29.15,-4.70,29.05,-4.52,29.07,-4.21,29.21,-4.03,29.44,-3.98,29.82,-3.95],
			[.018,30.14,-5.51,29.79,-5.20,29.55,-4.97,29.45,-4.75],[.016,28.83,-5.42,29.02,-5.10,29.04,-4.82,29.15,-4.70],
			[.017,29.82,-3.95,29.94,-3.80,30.03,-3.64],[.016,29.05,-4.68,28.86,-4.55,28.58,-4.62],
			[.015,28.04,-5.99,28.19,-5.30,28.30,-4.91,28.52,-4.64],[.013,27.98,-5.56,27.56,-5.45,27.10,-5.36,26.29,-5.38],
			[.013,31.3,-5.7,30.7,-5.62,30.14,-5.51],[.012,27.51,-4.63,27.0,-4.45,26.5,-4.52,25.8,-4.30],
			# 푸른 칠 밑에서 거미줄처럼 번진 잔금(N303 H180)
			[.013,28.30,-4.91,28.05,-4.70,27.81,-4.73],[.013,28.83,-5.42,28.45,-5.30,28.19,-5.30],[.012,28.45,-5.30,28.52,-4.95,28.30,-4.91],
			[.013,27.56,-5.45,27.62,-5.08,27.81,-4.73],[.012,27.10,-5.36,27.02,-4.95,27.0,-4.45],[.012,27.02,-4.95,27.35,-4.98,27.62,-5.08],
			[.013,29.55,-4.97,29.30,-5.12,29.02,-5.10],[.012,29.79,-5.20,29.62,-5.48,29.68,-5.85],[.012,26.29,-5.38,26.35,-4.95,26.5,-4.52],
			[.012,28.04,-4.16,27.80,-3.95,27.42,-3.90,27.05,-3.70],[.012,28.58,-4.62,28.62,-4.30,28.42,-4.02,28.48,-3.70],[.011,27.42,-3.90,27.36,-4.25,27.51,-4.63]]:
		var points: Array[Vector2] = []
		for i in range(1,run.size(),2):
			points.append(Vector2(run[i],run[i+1]))
		crack(points,run[0])
	hollow([Vector2(28.58,-4.63),Vector2(28.39,-4.54),Vector2(28.20,-4.46),Vector2(28.03,-4.36),Vector2(27.97,-4.25),Vector2(28.04,-4.16),Vector2(28.21,-4.19),Vector2(28.33,-4.30),Vector2(28.47,-4.47)])
	hollow([Vector2(27.81,-4.73),Vector2(27.68,-4.82),Vector2(27.56,-4.75),Vector2(27.51,-4.63),Vector2(27.61,-4.58),Vector2(27.72,-4.65)])
	# 볼라드 줄 끝에 튄 흰 칠
	for blot: Array in [[Vector2(32.25,-4.17),.16,.07],[Vector2(31.80,-3.78),.20,.11],[Vector2(31.68,-3.68),.09,.06]]:
		var core: Vector2 = blot[0]
		for k in 9:
			var t := TAU*k/9
			var u := TAU*(k+1)/9
			var a := spot(core.x+cos(t)*float(blot[1])/1.9,core.y+sin(t)*float(blot[2])*(1.+.3*sin(k*2.3)))
			var c := spot(core.x+cos(u)*float(blot[1])/1.9,core.y+sin(u)*float(blot[2])*(1.+.3*sin((k+1)%9*2.3)))
			face(spot(core.x,core.y),a,c,c,Color(.38,.385,.38))

## 메우지 않은 금. 꺾이는 점마다 폭이 달라지고 가장자리가 들쭉날쭉하다.
func crack(points: Array[Vector2],wide: float) -> void:
	var fine: Array[Vector3] = []
	for i in points.size()-1:
		var a := spot(points[i].x,points[i].y)
		var c := spot(points[i+1].x,points[i+1].y)
		var side := (c-a).cross(Vector3.UP).normalized()
		var n := maxi(2,ceili(a.distance_to(c)/.07))
		for k in n:
			fine.append(a.lerp(c,float(k)/n)+side*(rng.randf_range(-.022,.022) if k else 0.))
	fine.append(spot(points[-1].x,points[-1].y))
	var before := Vector3.ZERO
	var half := wide*.5
	for i in fine.size()-1:
		var side := (fine[i+1]-fine[i]).cross(Vector3.UP).normalized()
		if i==0:
			before = side*half
		var next := side*half*rng.randf_range(.45,1.5)
		face(fine[i]-before,fine[i]+before,fine[i+1]+next,fine[i+1]-next,Color(.016,.016,.017))
		before = next

## 겉이 벗겨져 자갈이 드러난 자리. 둘레 한쪽에 짙은 턱이 남는다.
func hollow(ring: Array[Vector2]) -> void:
	var mid := Vector2.ZERO
	for p in ring:
		mid += p/ring.size()
	var center := spot(mid.x,mid.y)+Vector3.UP*.001
	for i in ring.size():
		var a := spot(ring[i].x,ring[i].y)+Vector3.UP*.001
		var c := spot(ring[(i+1)%ring.size()].x,ring[(i+1)%ring.size()].y)+Vector3.UP*.001
		face(center,a,c,c,Color(.125,.118,.105))
		for k in 3:
			var p := a.lerp(c,k/3.)
			var q := a.lerp(c,(k+1)/3.)
			var w := rng.randf_range(.012,.034)
			face(p,q,q.lerp(center,w/maxf(.05,q.distance_to(center))),p.lerp(center,w/maxf(.05,p.distance_to(center))),Color(.020,.019,.018))
