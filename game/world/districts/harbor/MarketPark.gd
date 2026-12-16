extends HareStructure
## 시장에서 올려다보이는 나무 사이 공터. 미끄럼틀 아래에서 수로가 보인다.
const AREA := Rect2(225.,-16.,8.,11.)
const FRAME := Transform3D(Basis(Vector3.UP,.62),Vector3(228.21,2.55,-11.92))
const BLUE := "347286"
const RED := "be4e32"
const CREAM := "e3d3a6"
const STEEL := "abbab9"
const BASE := "817f73"
const TOP := 1.61
const TREAD := .175
# 땅에 반쯤 묻은 타이어. 줄의 굽이와 각 타이어의 중심을 충돌 판정에도 쓴다.
const TIRES := [Vector2(226.94,-9.65),Vector2(227.25,-8.84),Vector2(227.67,-8.03),
	Vector2(228.22,-7.28),Vector2(228.9,-6.66)]

const STEP_EDGE := -.363
const RUN := .18
const FOOT := STEP_EDGE-8.*RUN
const START := .33
const LENGTH := 3.39
const EXIT := START+LENGTH
const LAND := EXIT+.91
const LOWER := .158
const SIT := .68
const SEATED := .91
var pipes := {}
var riding := false
var elapsed := 0.
var start_eye := Vector3.ZERO
var slide_z := START
var speed := 0.
var ground := 0.

static func blocked(at: Vector2) -> bool:
	for i in range(1,TIRES.size()):
		var near := Geometry2D.get_closest_point_to_segment(at,TIRES[i-1],TIRES[i])
		if at.distance_squared_to(near)<.36*.36:
			return true
	if at.distance_to(TIRES[0])<.52 or at.distance_to(TIRES[-1])<.52:
		return true
	var p := FRAME.affine_inverse()*Vector3(at.x,0,at.y)
	if p.z<FOOT-.16 or p.z>EXIT+.24:
		return false
	if p.z<=.18:
		return absf(p.x)>.22 and absf(p.x)<.66
	return absf(p.x)<.61

static func floor_at(at: Vector2) -> float:
	var p := FRAME.affine_inverse()*Vector3(at.x,0,at.y)
	if absf(p.x)>.22 or p.z<FOOT or p.z>.18:
		return -INF
	return FRAME.origin.y+TOP-TREAD*clampi(ceili((STEP_EDGE-p.z)/RUN),0,8)

static func on_deck(eye: Vector3) -> bool:
	var p := FRAME.affine_inverse()*eye
	return absf(p.x)<=.22 and p.z>=STEP_EDGE and p.z<=.18 and p.y>TOP+1.32

static func profile(z: float) -> float:
	return lerpf(TOP,LOWER,smoothstep(START,EXIT,z))

func sit(eye: Vector3) -> void:
	if riding or not on_deck(eye):
		return
	start_eye = FRAME.affine_inverse()*eye
	elapsed = 0.
	slide_z = START
	speed = 1.04
	riding = true

# 몸을 낮추고 미끄럼판의 접선 방향으로 중력을 투영한다. 끝에서 발을 딛고 일어선다.
func ride(dt: float,eye_height: float) -> Vector3:
	elapsed += dt
	if slide_z>=EXIT:
		var t := minf(elapsed*speed/(2.*(LAND-EXIT)),1.)
		var z := lerpf(EXIT,LAND,t*(2.-t))
		var y := lerpf(LOWER,ground,smoothstep(0.,.38,elapsed))
		var stand := smoothstep(.13,.82,elapsed)
		riding = stand<1.
		return FRAME*Vector3(0,y+lerpf(SEATED,eye_height,stand),z)
	if elapsed<SIT:
		var t := smoothstep(0.,SIT,elapsed)
		return FRAME*start_eye.lerp(Vector3(0,TOP+SEATED,START),t)
	var slope := (profile(slide_z+.01)-profile(slide_z-.01))/.02
	var norm := sqrt(1.+slope*slope)
	speed += 9.81*(-slope-.094)*dt/norm
	slide_z += speed*dt/norm
	if slide_z>=EXIT:
		elapsed = 0.
		slide_z = EXIT
	return FRAME*Vector3(0,profile(slide_z)+SEATED,slide_z)

func part_material(tint: String) -> Material:
	var mat := super.part_material(tint) as StandardMaterial3D
	if tint==STEEL:
		mat.metallic = .54
		mat.roughness = .31
	elif tint in [RED,BLUE,CREAM]:
		mat.roughness = .44
	return mat

func rod(a: Vector3,b: Vector3,r: float,tint: String) -> void:
	var axis := a.direction_to(b)
	var axes := Basis(Quaternion(Vector3.UP,axis))*Basis.from_scale(Vector3(r,a.distance_to(b)+.006,r))
	if not pipes.has(tint):
		pipes[tint] = []
	pipes[tint].append(Transform3D(axes,(a+b)*.5))

func build(paths: Array[PackedVector2Array],soil: ShaderMaterial,height_at: Callable) -> Array:
	transform = FRAME
	var end := FRAME*Vector3(0,0,LAND)
	ground = height_at.call(Vector2(end.x,end.z))-position.y
	soil.set_shader_parameter("park_rise",paths[0])
	soil.set_shader_parameter("park_spur",paths[1])
	var d := FRAME.basis.z
	soil.set_shader_parameter("slide_axis",Vector4(position.x,position.z,d.x,d.z))
	piece(Vector3(0,TOP-.042,-.015),Vector3(.884,.084,.696),BLUE)
	for side: float in [-1.,1.]:
		var x := side*.409
		for z: float in [-.31,.266]:
			tube(pipes,Vector3(x,.704,z),.043,1.98,BLUE)
			tube(pipes,Vector3(x,0,z),.104,.292,BASE)
			rod(Vector3(x,TOP,z),Vector3(x,TOP+.719,z),.032,RED)
		for j in 2:
			rod(Vector3(x,TOP+.262+j*.22,-.31),Vector3(x,TOP+.262+j*.22,.266),.017,CREAM)
		rod(Vector3(.409*side,TOP+.719,-.31),Vector3(.409*side,TOP+.719,.266),.033,RED)
		rod(Vector3(.409*side,TOP+.719,.266),Vector3(.352*side,TOP+.144,.62),.03,RED)
	tires(height_at)
	steps()
	chute()
	finish_parts()
	finish_tubes(pipes)
	for child: GeometryInstance3D in get_children():
		child.visibility_range_end = 62.
		child.visibility_range_end_margin = 5.
	return margins(paths,height_at)

func steps() -> void:
	for i in 8:
		var h := TOP-(i+1)*TREAD
		var z := STEP_EDGE-RUN*(i+.5)
		piece(Vector3(0,h-.019,z),Vector3(.742,.038,.183),CREAM)
		for k in 3:
			piece(Vector3(0,h+.002,z-.061+.025*k),Vector3(.706,.005,.008),BLUE)
	for side: float in [-1.,1.]:
		var x := side*.381
		span(Vector3(x,TOP-.087,-.312),Vector3(x,-.017,-1.887),.057,.158,BLUE)
		rod(Vector3(x,.11,-1.686),Vector3(x,.933,-1.686),.028,RED)
		rod(Vector3(x,.933,-1.686),Vector3(.409*side,TOP+.719,-.31),.031,RED)
		tube(pipes,Vector3(x,0,-1.74),.106,.214,BASE)

# 입구와 출구의 기울기가 모두 수평인 곡선을 따라 바닥과 양옆 턱을 같은 단면으로 잇는다.
func chute() -> void:
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	sheet.set_material(part_material(STEEL))
	var prev := Vector3(0,TOP,START)
	for i in range(1,29):
		var t := i/28.
		var z := START+LENGTH*t
		var p := Vector3(0,profile(z),z)
		var frame := Basis(Vector3.RIGHT,-atan2(p.y-prev.y,p.z-prev.z))
		var mid := (p+prev)*.5
		var length_m := prev.distance_to(p)+.005
		for side: float in [1.,-1.]:
			var width := Vector3.RIGHT*.341*side
			for v: Vector3 in [prev-width,prev+width,p+width,prev-width,p+width,p-width]:
				var slope := (profile(v.z+.01)-profile(v.z-.01))/.02
				sheet.set_normal(Vector3(0,1,-slope).normalized()*side)
				sheet.add_vertex(v-Vector3.UP*(.027*(1.-side)))
		for s: float in [-1.,1.]:
			piece(mid+frame*Vector3(.35*s,.044,0),Vector3(.042,.197,length_m+.013),RED,frame)
			rod(prev+Vector3(.35*s,.143,0),p+Vector3(.35*s,.143,0),.028,CREAM)
		if i in [12,25]:
			for side: float in [-1.,1.]:
				var foot := Vector3(.276*side,-.34,p.z)
				rod(foot,p+Vector3(.276*side,-.041,0),.034,BLUE)
		prev = p
	piece(prev-Vector3.UP*.027,Vector3(.682,.054,.014),STEEL)
	var slide := MeshInstance3D.new()
	slide.mesh = sheet.commit()
	add_child(slide)

func margins(paths: Array[PackedVector2Array],height_at: Callable) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2561130
	var plants := []
	for path in paths:
		for i in range(1,path.size()):
			var a := path[i-1]
			var b := path[i]
			var normal := a.direction_to(b).rotated(PI*.5)
			for j in 17:
				var p := a.lerp(b,rng.randf())+normal*rng.randf_range(.91,1.64)*(1. if j%2 else -1.)
				if p.y> -5.2 or p.distance_to(paths[1][-1])<2. or p.x<225. or sin(p.x*2.17+p.y)<-.35:
					continue
				var local := FRAME.affine_inverse()*Vector3(p.x,0,p.y)
				if (absf(local.x)<1. and local.z>FOOT-.52 and local.z<LAND+.36) or blocked(p):
					continue
				var h: float = height_at.call(p)
				if is_finite(h):
					plants.append([["sedge","meadow","foxtail"][j%3],p.x,h-.039,p.y,rng.randf_range(.36,.87),i+j])
	return plants

func tires(height_at: Callable) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = .84
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.set_material(paint)
	var section := [Vector2(.188,-.057),Vector2(.214,-.091),Vector2(.282,-.102),Vector2(.312,-.084),
		Vector2(.318,-.042),Vector2(.309,-.033),Vector2(.32,-.026),Vector2(.32,.026),Vector2(.309,.033),
		Vector2(.318,.042),Vector2(.312,.084),Vector2(.282,.102),Vector2(.214,.091),Vector2(.188,.057)]
	for i in TIRES.size():
		var at: Vector2 = TIRES[i]
		var h: float = height_at.call(at)
		var center := to_local(Vector3(at.x,h+.028,at.y))
		var dir: Vector2 = TIRES[maxi(i-1,0)].direction_to(TIRES[mini(i+1,TIRES.size()-1)])
		var axis := Vector3(dir.x,0,dir.y)*basis
		var side := axis.cross(Vector3.UP)
		var tint := Color([RED,"ceb361",BLUE,"789679",RED][i]).srgb_to_linear()
		var last := PackedVector3Array()
		for j in 25:
			var angle := lerpf(-.48,PI+.48,j/24.)
			var outward := axis*cos(angle)+Vector3.UP*sin(angle)
			var row := PackedVector3Array()
			for uv: Vector2 in section:
				row.append(center+outward*uv.x+side*uv.y)
			if j:
				for k in row.size():
					var n := (k+1)%row.size()
					var normal := (row[k]-last[k]).cross(row[n]-row[k]).normalized()
					var radial: Vector3 = outward*(section[k].x-.25)+side*section[k].y
					if normal.dot(radial)<0:
						normal = -normal
					mesh.set_normal(normal)
					var fade := .35 if k in [4,5,7,8,13] else .95+.05*sin(i+j*4.)
					mesh.set_color(tint*fade)
					for v: Vector3 in [last[k],row[k],row[n],last[k],row[n],last[n]]:
						mesh.add_vertex(v)
			last = row
	var row_mesh := MeshInstance3D.new()
	row_mesh.mesh = mesh.commit()
	add_child(row_mesh)
