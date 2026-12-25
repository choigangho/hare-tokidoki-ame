class_name HareMarks extends Node3D
## 벽과 바닥에 덧붙이는 자국(데칼)과 옆으로 이어지는 띠(트림). 쓰는 법은 docs/world/MARKS.md.
## 한 묶음을 메시 하나로 그리므로 구역마다 하나씩 만들고 finish() 를 한 번 부른다. 그림은 마을 전체가 한 장을 나눠 쓴다.
const SHEET := "res://assets/textures/gen/surface_marks.png"
# 한 묶음의 한도. 겹쳐 칠하는 면이 많으면 느려진다.
const LIMIT := 400
# 벽에서 띄우는 거리(m)
const LIFT := .01
# 채널, 그림에서 첫 칸의 자리(가로, 세로), 한 칸(픽셀), 가짓수, 빛깔, 짙기, 거칠기, 위쪽 끝에 매다는지
const KINDS := {
	"rust": [0,0,0,256,4,"6b3a1c",1.3,.95,true],
	"drip": [0,0,256,256,4,"26251f",1.1,.95,true],
	"stain": [0,0,512,256,4,"2e2b24",.8,.95,false],
	"patch": [0,0,768,256,2,"8d8a82",1.8,.92,false],
	"tarmac": [0,512,768,256,2,"383a3c",1.35,.92,false],
	"crack": [1,0,0,512,4,"1d1b18",1.6,1.,false],
	"leaves": [2,0,0,256,4,"5f4526",1.9,.85,false],
	"peel": [2,0,256,256,4,"837a6c",1.3,.95,false],
	"lichen": [2,0,512,256,4,"8f917d",1.1,1.,false],
	"paper": [2,0,768,256,4,"b9b09c",1.5,.9,false],
}
# 그림의 윗줄, 빛깔, 짙기, 위에서 아래로 내려오는지
const BANDS := {
	"cap": [0,"1f1e19",1.2,true],
	"foot": [256,"4a4133",1.1,false],
	"moss": [512,"2f3a1d",1.5,false],
	"dust": [768,"6d6250",1.,false],
}
# 밑동에 두르는 때의 빛깔
const GRIME := Color("1f1b16")
static var paint: ShaderMaterial
static var feet := {}
var tool := SurfaceTool.new()
var rng := RandomNumberGenerator.new()
var count := 0
## 바닥 높이를 알려 주는 함수(walker.height_at). 주면 바닥 자국이 기운 길을 따라 눕는다.
var ground: Callable

func _init(seed_value := 1) -> void:
	rng.seed = seed_value
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)

## 자국 하나. at 은 가운데이고, 흘러내리는 rust·drip 은 시작하는 위쪽 끝이다. normal 은 벽이 바라보는 쪽.
## size 는 폭과 높이(m), turn 은 벽 위에서 돌린 각도, strength 는 짙기 배수, tint 는 빛깔을 바꿀 때만.
func put(kind: String,at: Vector3,normal: Vector3,size: Vector2,strength := 1.,turn := 0.,tint := Color.TRANSPARENT) -> void:
	var k: Array = KINDS[kind]
	normal = normal.normalized()
	var up := Vector3.UP-normal*normal.y
	# 바닥은 조금 기울어도 북쪽을 위로 삼아 방향이 뒤바뀌지 않는다.
	up = (Vector3.FORWARD-normal*normal.dot(Vector3.FORWARD) if absf(normal.y)>.8 else up).normalized()
	up = up.rotated(normal,turn)
	var side := up.cross(normal)
	var x := side*size.x*.5
	var y := up*size.y
	var top := at+normal*LIFT+(Vector3.ZERO if k[8] else y*.5)
	var cell := float(k[3])/1024.
	var n := rng.randi()%int(k[4])
	var per_row := roundi(1./cell)
	var from := Vector2(n%per_row,n/per_row)*cell+Vector2(k[1],k[2])/1024.
	var u := Vector2(from.x+cell,from.x) if rng.randf()<.5 else Vector2(from.x,from.x+cell)
	var color := shade(k[5],k[6]*strength,tint)
	count += 1
	if ground.is_valid() and normal.y>.8:
		drape(top-x,x*2.,-y,from,u,cell,color,Vector2(k[0],k[7]))
		return
	quad([top-x,top+x,top+x-y,top-x-y],[Vector2(u.x,from.y),Vector2(u.y,from.y),Vector2(u.y,from.y+cell),Vector2(u.x,from.y+cell)],normal,color,Vector2(k[0],k[7]))

# 바닥 자국을 30cm 칸으로 나눠 땅 높이에 맞춘다. 높이를 모르는 곳(담 속)은 가운데 높이를 쓴다.
func drape(corner: Vector3,x: Vector3,y: Vector3,from: Vector2,u: Vector2,cell: float,color: Color,pick: Vector2) -> void:
	var nx := maxi(1,ceili(x.length()/.3))
	var ny := maxi(1,ceili(y.length()/.3))
	var middle := corner+(x+y)*.5
	var level: float = ground.call(Vector2(middle.x,middle.z))
	if not is_finite(level):
		level = middle.y-LIFT
	var at: Array[Vector3] = []
	var uv: Array[Vector2] = []
	for r in ny+1:
		for c in nx+1:
			var s := Vector2(float(c)/nx,float(r)/ny)
			var p := corner+x*s.x+y*s.y
			var h: float = ground.call(Vector2(p.x,p.z))
			p.y = (h if is_finite(h) else level)+LIFT
			at.append(p)
			uv.append(Vector2(lerpf(u.x,u.y,s.x),from.y+cell*s.y))
	for r in ny:
		for c in nx:
			var i := r*(nx+1)+c
			var j := i+nx+1
			var normal := (at[i+1]-at[i]).cross(at[j]-at[i]).normalized()
			if normal.y<0.:
				normal = -normal
			quad([at[i],at[i+1],at[j+1],at[j]],[uv[i],uv[i+1],uv[j+1],uv[j]],normal,color,pick)

## 띠. points 를 차례로 잇는다. cap 은 담 윗선을 따라 아래로, foot·moss·dust 는 벽과 바닥이 만나는 선을 따라 위로 선다.
## out 은 벽이 바라보는 쪽(뒤로 기운 벽이면 기운 그대로), wide 는 띠의 높이(m).
## 바닥에 눕힐 때는 out 을 Vector3.UP 으로, rise 를 띠가 옅어지며 벽에서 멀어지는 쪽으로 준다.
func strip(kind: String,points: PackedVector3Array,out: Vector3,wide: float,strength := 1.,rise := Vector3.UP,tint := Color.TRANSPARENT) -> void:
	var k: Array = BANDS[kind]
	var color := shade(k[1],k[2]*strength,tint)
	var v := Vector2(k[0]+2.,k[0]+254.)/1024.
	# 그림의 폭은 높이의 네 배다. 벽마다 다른 데서 시작한다.
	var u := rng.randf()
	# 두 끝은 잘린 자리가 보이지 않게 옅어진다.
	var line := points.duplicate()
	var last := line.size()-1
	count += last
	line.insert(last,line[last].move_toward(line[last-1],minf(.25,.4*line[last].distance_to(line[last-1]))))
	line.insert(1,line[0].move_toward(line[1],minf(.25,.4*line[0].distance_to(line[1]))))
	var clear := Color(color,0.)
	last = line.size()-1
	for i in last:
		var a := line[i]
		var b := line[i+1]
		var along := b-a
		var normal := along.cross(rise).normalized()
		if normal.dot(out)<0.:
			normal = -normal
		var next := u+along.length()/(wide*4.)
		# 기운 벽에서는 띠도 벽을 따라 눕는다.
		if rise==Vector3.UP and absf(out.y)>.001:
			normal = (normal*sqrt(1.-out.y*out.y)+Vector3.UP*out.normalized().y).normalized()
		var y := (rise-normal*rise.dot(normal)).normalized()*wide
		a += normal*LIFT
		b += normal*LIFT
		if not k[3]:
			a += y
			b += y
		quad([a,b,b-y,a-y],[Vector2(u,v.x),Vector2(next,v.x),Vector2(next,v.y),Vector2(u,v.y)],normal,color,Vector2(3,.96),clear if i==0 else color,clear if i==last-1 else color)
		u = next

## 물건이 바닥에 닿는 자리의 때. 밑동 윤곽을 찾아 둘레에 띠를 눕힌다. 바닥에서 뜬 물건은 건너뛴다.
## what 이 HareStreetProps 면 그때까지 put 한 물건 모두(gear.finish() 앞에서 부른다), 그 밖에는 노드 하나와 그 아래의 모형이다.
## wide 는 때가 번진 폭(m). kind 는 foot(흙때)·dust(먼지)·moss(이끼). skip 은 두르지 않을 소품 이름.
func rest(what: Node3D,wide := .18,strength := 1.5,kind := "foot",tint := GRIME,skip := []) -> void:
	if what is HareStreetProps:
		for id: Array in what.placed:
			if id[0] in skip:
				continue
			for spot: Array in what.placed[id]:
				rest_mesh(HareStreetProps.mesh(id[0]),what.transform*spot[0],wide,strength,kind,tint)
		return
	var parts: Array[Node] = what.find_children("*","MeshInstance3D",true,false)
	if what is MeshInstance3D:
		parts.append(what)
	for part: MeshInstance3D in parts:
		if part.mesh:
			rest_mesh(part.mesh,part.global_transform,wide,strength,kind,tint)

func rest_mesh(mesh: Mesh,at: Transform3D,wide := .18,strength := 1.5,kind := "foot",tint := GRIME) -> void:
	for foot: PackedVector3Array in feet_of(mesh):
		var base := PackedVector2Array()
		var low := INF
		for p in foot:
			var q := at*p
			low = minf(low,q.y)
			base.append(Vector2(q.x,q.z))
		# 벽에 걸린 물건은 밑에 바닥이 없거나 한참 아래에 있다.
		var touching := not ground.is_valid()
		for p in base:
			touching = touching or absf(ground.call(p)-low)<.08
		if touching:
			ring(kind,base,low,wide,strength,tint)

# 모형에서 바닥에 닿는 덩어리들. 배가 부른 자루처럼 위로 벌어진 것도 있어 12cm 높이까지 본다. 다리가 넷이면 넷으로 나뉜다. 같은 모형은 한 번만 찾는다.
static func feet_of(mesh: Mesh) -> Array:
	if feet.has(mesh):
		return feet[mesh]
	# 빗물 뚜껑처럼 바닥에 납작하게 깔린 것은 두르지 않는다.
	if mesh.get_aabb().size.y<.06:
		feet[mesh] = []
		return []
	var faces := mesh.get_faces()
	var low := mesh.get_aabb().position.y
	feet[mesh] = HareVault.value([HareMarks],[faces,low],grouped.bind(faces,low))
	return feet[mesh]

static func grouped(faces: PackedVector3Array,low: float) -> Array:
	var linked := {}
	var spots := {}
	for i in range(0,faces.size(),3):
		var first: Variant = null
		for p: Vector3 in [faces[i],faces[i+1],faces[i+2]]:
			if p.y>low+.12:
				continue
			var key := Vector2i(roundi(p.x*100.),roundi(p.z*100.))
			if not linked.has(key):
				linked[key] = key
				spots[key] = p
			if first!=null:
				linked[root_of(linked,key)] = root_of(linked,first)
			first = key
	var groups := {}
	for key: Vector2i in linked:
		var top := root_of(linked,key)
		if not groups.has(top):
			groups[top] = PackedVector3Array()
		groups[top].append(spots[key])
	# 살과 널처럼 12cm 안에 붙어 선 것은 한 덩어리로 본다.
	var found: Array = []
	for points: PackedVector3Array in groups.values():
		var box := AABB(points[0],Vector3.ZERO)
		for p in points:
			box = box.expand(p)
		var i := 0
		while i<found.size():
			if box.grow(.06).intersects(found[i][0].grow(.06)):
				box = box.merge(found[i][0])
				points.append_array(found[i][1])
				found.remove_at(i)
				i = 0
			else:
				i += 1
		found.append([box,points])
	return found.map(func(item: Array) -> PackedVector3Array: return item[1])

static func root_of(linked: Dictionary,key: Vector2i) -> Vector2i:
	while linked[key]!=key:
		key = linked[key]
	return key

## 밑동의 점(x, z)을 알 때 바로 두르는 때. 점의 순서는 상관없고 바깥 윤곽만 쓴다. low 는 닿는 높이.
func ring(kind: String,base: PackedVector2Array,low: float,wide := .18,strength := 1.5,tint := GRIME) -> void:
	var hull := Geometry2D.convex_hull(base)
	if hull.size()<4:
		return
	# 한 바퀴를 도는 점과 바깥쪽. 긴 변은 30cm 로 나누고 모서리는 둥글게 돈다.
	var at := PackedVector2Array()
	var out := PackedVector2Array()
	var turn := -1. if Geometry2D.is_polygon_clockwise(hull.slice(1)) else 1.
	for i in hull.size()-1:
		var a := hull[i]
		var b := hull[i+1]
		var side := (b-a).normalized().orthogonal()*turn
		var after := (hull[(i+2)%hull.size()]-b if i+2<hull.size() else hull[1]-b).normalized().orthogonal()*turn
		var cuts := maxi(1,ceili(a.distance_to(b)/.3))
		for c in cuts+1:
			at.append(a.lerp(b,float(c)/cuts))
			out.append(side)
		var bend := side.angle_to(after)
		for c in range(1,ceili(absf(bend)/.5)):
			at.append(b)
			out.append(side.rotated(bend*c/ceili(absf(bend)/.5)))
	var k: Array = BANDS[kind]
	var color := shade(k[1],k[2]*strength,tint)
	var v := Vector2(k[0]+2.,k[0]+254.)/1024.
	var n := at.size()
	# 보이는 바닥은 걷는 바닥보다 조금 높을 수 있다. 물건이 놓인 높이만큼 함께 올린다.
	var middle := Vector2.ZERO
	for p in at:
		middle += p/n
	var lift := clampf(low-floor_at(middle,low),0.,.03)+LIFT*.5
	var inner := PackedVector3Array()
	var outer := PackedVector3Array()
	var tone := PackedColorArray()
	var u := PackedFloat32Array([0.])
	for i in n:
		# 띠가 물건 밑으로 조금 들어가야 틈이 보이지 않는다. 폭과 짙기는 자리마다 다르다.
		var far := at[i]+out[i]*wide*rng.randf_range(.85,1.15)
		var near := at[i]-out[i]*.02
		var tall := floor_at(far,low)
		inner.append(Vector3(near.x,floor_at(near,low)+lift,near.y))
		outer.append(Vector3(far.x,(tall if absf(tall-low)<.12 else low)+lift,far.y))
		# 턱이나 계단 밖으로 나간 자리는 허공에 뜨므로 지운다.
		tone.append(Color(color,color.a*rng.randf_range(.6,1.) if absf(tall-low)<.12 else 0.))
		u.append(u[i]+(at[i]+out[i]*wide*.5).distance_to(at[(i+1)%n]+out[(i+1)%n]*wide*.5)/(wide*4.))
	# 한 바퀴 돌아 만나는 자리의 무늬가 이어지게 한다.
	var around := maxf(1.,roundf(u[n]*1.6))/maxf(u[n],.001)
	var start := rng.randf()
	count += 1
	for i in n:
		var j := (i+1)%n
		var from := start+u[i]*around
		var to := start+u[i+1]*around
		quad([outer[i],outer[j],inner[j],inner[i]],[Vector2(from,v.x),Vector2(to,v.x),Vector2(to,v.y),Vector2(from,v.y)],Vector3.UP,color,Vector2(3,.96),tone[i],tone[j])

func floor_at(p: Vector2,low: float) -> float:
	var h: float = ground.call(p) if ground.is_valid() else low
	return h if is_finite(h) else low

func shade(base: String,strength: float,tint: Color) -> Color:
	var color := (tint if tint.a>0. else Color(base)).srgb_to_linear()*rng.randf_range(.88,1.12)
	# 꼭짓점 색은 1을 넘지 못해 넷으로 나눠 담고 셰이더에서 되돌린다.
	color.a = minf(strength*.25,1.)
	return color

# near·far 는 띠에서 앞쪽 두 점과 뒤쪽 두 점의 색
func quad(at: Array,uv: Array,normal: Vector3,color: Color,pick: Vector2,near := color,far := color) -> void:
	var flip: bool = (at[1]-at[0]).cross(at[2]-at[0]).dot(normal)>0.
	for i: int in ([0,2,1,0,3,2] if flip else [0,1,2,0,2,3]):
		# 꼭짓점 색은 256단계뿐이라 어두운 색이 풀빛이나 붉은빛으로 틀어진다. 제곱근으로 담고 셰이더에서 되돌린다.
		var c := near if i==0 or i==3 else far
		tool.set_color(Color(sqrt(c.r),sqrt(c.g),sqrt(c.b),c.a))
		tool.set_normal(normal)
		tool.set_uv(uv[i])
		tool.set_uv2(pick)
		tool.add_vertex(at[i])

## 모은 자국을 메시 하나로 만든다. 마지막에 한 번만 부른다.
func finish() -> void:
	if count==0:
		return
	if count>LIMIT:
		push_warning("[marks] %s 에 자국이 %d개다. 한도는 %d개" % [name,count,LIMIT])
	if not paint:
		paint = ShaderMaterial.new()
		paint.shader = preload("res://shaders/SurfaceMark.gdshader")
		# 구석 그늘(-120)보다 먼저 그려야 구석의 자국도 함께 어두워진다.
		paint.render_priority = -125
		paint.set_shader_parameter("sheet",HarePictures.file(ProjectSettings.globalize_path(SHEET)))
	var node := MeshInstance3D.new()
	node.name = "Marks"
	node.mesh = tool.commit()
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
