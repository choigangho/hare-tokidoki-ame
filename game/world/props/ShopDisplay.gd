class_name HareShopDisplay extends MeshInstance3D
## 진열창과 매대의 작은 물건을 한 가게마다 한 덩어리로 묶는다. 색은 꼭짓점에 넣어 한 번에 그린다.
## 가까이에서만 보이고 그림자는 드리우지 않는다. 좌표는 가게 앞면 틀(z는 길 쪽)을 쓴다.
const REACH := 48.
static var paint: StandardMaterial3D
var tool := SurfaceTool.new()
var frame := Transform3D.IDENTITY

func _init(at := Transform3D.IDENTITY) -> void:
	frame = at
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func quad(p: Array,out: Vector3) -> void:
	tool.set_normal((frame.basis*out).normalized())
	# 앞면이 바깥을 보도록 감는 방향을 맞춘다.
	var turned := ((p[1]-p[0]) as Vector3).cross(p[2]-p[0]).dot(out)>0.
	for k: int in ([0,2,1,0,3,2] if turned else [0,1,2,0,2,3]):
		tool.add_vertex(frame*(p[k] as Vector3))

func box(at: Vector3,size: Vector3,tint: String,axes := Basis.IDENTITY) -> void:
	tool.set_color(Color(tint))
	var h := size*.5
	for k in 3:
		for s: float in [-1.,1.]:
			var n := Vector3.ZERO
			n[k] = s
			var u := Vector3.ZERO
			u[(k+1)%3] = h[(k+1)%3]
			var v := Vector3.ZERO
			v[(k+2)%3] = h[(k+2)%3]
			var mid := n*h[k]
			quad([at+axes*(mid-u-v),at+axes*(mid+u-v),at+axes*(mid+u+v),at+axes*(mid-u+v)],axes*n)

## 납작하거나 길쭉한 둥근 것. 공, 주전자, 모자에 쓴다.
func ball(at: Vector3,size: Vector3,tint: String,band := "") -> void:
	const N := 12
	const M := 7
	for i in M:
		var a := PI*i/M-PI*.5
		var c := PI*(i+1)/M-PI*.5
		tool.set_color(Color(band if band!="" and i==M/2 else tint))
		for j in N:
			var s := TAU*j/N
			var t := TAU*(j+1)/N
			var ring := [Vector3(cos(a)*cos(s),sin(a),cos(a)*sin(s)),Vector3(cos(a)*cos(t),sin(a),cos(a)*sin(t)),
				Vector3(cos(c)*cos(t),sin(c),cos(c)*sin(t)),Vector3(cos(c)*cos(s),sin(c),cos(c)*sin(s))]
			for k: int in [0,1,2,0,2,3]:
				tool.set_normal((frame.basis*(ring[k]/size)).normalized())
				tool.add_vertex(frame*(at+ring[k]*size))

## 두 끝 굵기가 다른 둥근 막대. 방망이, 병, 우산에 쓴다.
func rod(from: Vector3,to: Vector3,r0: float,r1: float,tint: String,sides := 8) -> void:
	tool.set_color(Color(tint))
	var way := from.direction_to(to)
	var side := way.cross(Vector3.FORWARD if absf(way.z)<.9 else Vector3.RIGHT).normalized()
	var up := way.cross(side)
	for i in sides:
		var d := [side*cos(TAU*i/sides)+up*sin(TAU*i/sides),side*cos(TAU*(i+1)/sides)+up*sin(TAU*(i+1)/sides)]
		quad([from+d[0]*r0,from+d[1]*r0,to+d[1]*r1,to+d[0]*r1],d[0]+d[1])
		tool.set_normal(frame.basis*way)
		var flip := (d[0] as Vector3).cross(d[1]).dot(way)>0.
		for p: Vector3 in ([to,to+d[1]*r1,to+d[0]*r1] if flip else [to,to+d[0]*r1,to+d[1]*r1]):
			tool.add_vertex(frame*p)

## 앞에서 본 옷 모양. 앞판을 채우고 가장자리를 뒤로 접는다. deep은 옷 두께, 세로 주름은 색으로 낸다.
func cloth(at: Vector3,size: Vector2,shape: Array,tint: String,deep := .05,turn := 0.) -> void:
	var axes := Basis(Vector3.UP,turn)
	var light := Color(tint)
	var points := PackedVector2Array(shape)
	var spots := PackedVector3Array()
	for p in points:
		spots.append(at+axes*Vector3(p.x*size.x,p.y*size.y,deep*(1.-absf(p.x))))
	var index := Geometry2D.triangulate_polygon(points)
	for i in range(0,index.size(),3):
		var tri := [index[i],index[i+1],index[i+2]]
		if (points[tri[1]]-points[tri[0]]).cross(points[tri[2]]-points[tri[0]])>0.:
			tri = [index[i],index[i+2],index[i+1]]
		for k: int in tri:
			tool.set_color(light.darkened(.16*absf(points[k].x)+(.10 if points[k].y<.05 else 0.)))
			tool.set_normal((frame.basis*axes*Vector3(points[k].x*1.3,0,1)).normalized())
			tool.add_vertex(frame*spots[k])
	tool.set_color(light.darkened(.30))
	for i in shape.size():
		var j := (i+1)%shape.size()
		var way := points[j]-points[i]
		quad([spots[i],spots[j],spots[j]-axes*Vector3(0,0,deep),spots[i]-axes*Vector3(0,0,deep)],axes*Vector3(-way.y,way.x,0))

const DRESS := [Vector2(-.07,1),Vector2(.07,1),Vector2(.22,.95),Vector2(.40,.72),Vector2(.27,.68),Vector2(.20,.78),Vector2(.17,.58),Vector2(.46,.02),Vector2(.2,0),Vector2(-.2,0),Vector2(-.46,.02),Vector2(-.17,.58),Vector2(-.20,.78),Vector2(-.27,.68),Vector2(-.40,.72),Vector2(-.22,.95)]
const SHIRT := [Vector2(-.12,1),Vector2(0,.94),Vector2(.12,1),Vector2(.30,.95),Vector2(.50,.70),Vector2(.36,.60),Vector2(.28,.70),Vector2(.29,0),Vector2(-.29,0),Vector2(-.28,.70),Vector2(-.36,.60),Vector2(-.50,.70),Vector2(-.30,.95)]

## 앞코가 둥근 신발 한 켤레. 앞코가 길 쪽을 본다.
func shoes(at: Vector3,tint: String,sole := "efece2") -> void:
	for s: float in [-.055,.055]:
		box(at+Vector3(s,.012,.0),Vector3(.085,.024,.25),sole)
		ball(at+Vector3(s,.045,.055),Vector3(.042,.040,.075),tint)
		box(at+Vector3(s,.065,-.055),Vector3(.075,.085,.12),tint)

## 책등이 보이게 꽂은 책 한 줄
func books(from: Vector3,wide: float,high: float,seed: int,deep := .16) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var x := 0.
	while x<wide-.02:
		var w := rng.randf_range(.016,.042)
		var h := high*rng.randf_range(.74,1.)
		var tint: String = ["8a3b2e","d8cdb0","3d5061","5f6b4a","c2a05a","e6dfcd","4a3b52","a8764a","2f4a45","b9b2a4"][rng.randi()%10]
		var at := from+Vector3(x+w*.5,h*.5,rng.randf_range(-.012,.004))
		box(at,Vector3(w-.002,h,deep),tint)
		if w>.024:
			box(at+Vector3(0,h*.22,deep*.5+.001),Vector3(w*.62,h*.24,.002),"efe6cc" if tint!="e6dfcd" else "7d3a30")
		x += w

## 종이 한 장과 글줄. 큰 글자는 부르는 쪽이 얹는다.
func paper(at: Vector3,size: Vector2,seed: int,tint := "efeadb",top := .35) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	box(at,Vector3(size.x,size.y,.004),tint)
	for s: float in [-1.,1.]:
		box(at+Vector3(s*size.x*.40,size.y*.46,.004),Vector3(size.x*.16,size.y*.09,.003),"d8d2a8")
	var y := .5-top
	while y>-.42:
		box(at+Vector3(-size.x*rng.randf_range(.0,.06),size.y*y,.003),Vector3(size.x*rng.randf_range(.52,.78),size.y*.028,.002),"6a665e")
		y -= .10

func done(label: String) -> void:
	if paint==null:
		paint = StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = .78
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	name = label
	mesh = tool.commit()
	material_override = paint
	visibility_range_end = REACH
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
