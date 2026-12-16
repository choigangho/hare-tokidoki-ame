class_name HareKite extends Node3D
## 전망대 아래쪽의 상승 기류. 한 마리마다 한 메시를 쓰고 손목과 어깨는 정점에서 회전한다.
const ROUTES := [
	[Vector3(136,74,-143),Vector2(23,16),.447,2.55],
	[Vector3(396,49,-207),Vector2(25,20),-.376,1.03],
	[Vector3(297,57,-254),Vector2(23,21),.402,1.87]]
const DARK := "362e2a"
const RUSSET := "77543d"
const PALE := "a58462"
var seconds := 0.
var birds: Array[MeshInstance3D] = []
var surface := SurfaceTool.new()

# 몸통은 -Z가 머리. UV는 각각 어깨, 손목의 가중치다.
func triangle(a: Vector3,b: Vector3,c: Vector3,tint: String,wing := false) -> void:
	var normal := (c-a).cross(b-a).normalized()
	if normal.y<0.:
		normal = -normal
	for p: Vector3 in [a,b,c]:
		surface.set_uv(Vector2(1.,smoothstep(.397,.52,absf(p.x))) if wing else Vector2.ZERO)
		surface.set_normal(normal)
		surface.set_color(Color(tint).srgb_to_linear())
		surface.add_vertex(p)

func panel(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: String,wing := false) -> void:
	triangle(a,b,c,tint,wing)
	triangle(a,c,d,tint,wing)

func torso() -> void:
	# 부리 끝부터 목, 가슴, 꼬리깃 뿌리까지의 단면.
	var rings: Array[PackedVector3Array] = []
	for section: Vector4 in [Vector4(-.274,0,.003,.004),Vector4(-.24,.017,.026,.023),
			Vector4(-.191,.021,.048,.05),Vector4(-.12,.004,.054,.059),
			Vector4(-.035,-.007,.078,.086),Vector4(.091,.002,.064,.062),Vector4(.164,.014,.036,.028)]:
		var ring := PackedVector3Array()
		for j in 10:
			var angle := TAU*j/10.
			ring.append(Vector3(section.z*cos(angle),section.y+section.w*sin(angle),section.x))
		rings.append(ring)
	for i in range(1,rings.size()):
		for j in 10:
			var k := (j+1)%10
			var tint := DARK if i==1 else (PALE if i<4 else RUSSET)
			panel(rings[i-1][j],rings[i][j],rings[i][k],rings[i-1][k],tint)
	# 오목하게 갈라지는 꼬리. 바깥 깃으로 갈수록 길어진다.
	for i in range(-5,6):
		var edge := Vector3(i*.019,.01,.337+.044*pow(absf(i)/5.,1.65))
		var root := Vector3(i*.008,0,.11)
		panel(root-Vector3.RIGHT*.005,root+Vector3.RIGHT*.005,edge+Vector3.RIGHT*.012,edge-Vector3.RIGHT*.012,DARK if i%2 else "534034")

func wing(side: float) -> void:
	# 앞전의 볼록한 부분에서 뒤쪽으로 갈수록 얇아지는 날개.
	var rows: Array[Vector4] = [
		Vector4(.034,-.124,.014,.145),Vector4(.205,-.117,.045,.199),
		Vector4(.405,-.162,.052,.157),Vector4(.52,-.149,.038,.132),
		Vector4(.628,-.091,.022,.083)]
	for i in range(1,rows.size()):
		var a := rows[i-1]
		var b := rows[i]
		var front_a := Vector3(a.x*side,a.z,a.y)
		var front_b := Vector3(b.x*side,b.z,b.y)
		var mid_a := front_a+Vector3(0,.021,.094)
		var mid_b := front_b+Vector3(0,.021,.094)
		panel(front_a,front_b,mid_b,mid_a,RUSSET,true)
		panel(mid_a,mid_b,Vector3(b.x*side,b.z-.015,b.w),Vector3(a.x*side,a.z-.015,a.w),PALE if i==3 else "5e4839",true)
	# 분리된 긴 깃. 뿌리는 겹치고 끝은 좁아진다.
	var tips := [Vector2(.72,-.139),Vector2(.811,-.086),Vector2(.857,-.021),
		Vector2(.848,.055),Vector2(.81,.12),Vector2(.734,.159),Vector2(.636,.168)]
	for i in tips.size():
		var tip: Vector2 = tips[i]
		var a := Vector3(.52*side,.038,-.126+i*.038)
		var end := Vector3(tip.x*side,.054-i*.005,tip.y)
		var mid := a.lerp(end,.61)-Vector3.UP*.015
		var width := Vector3.BACK*.033
		panel(a-width,a+width,mid+width,mid-width,DARK,true)
		var neck := mid.lerp(end,.82)
		var narrow := Vector3.BACK*.011
		panel(mid-width,mid+width,neck+narrow,neck-narrow,DARK,true)
		triangle(neck-narrow,neck+narrow,end,DARK,true)

func _ready() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	torso()
	wing(1.)
	wing(-1.)
	var mesh := surface.commit()
	surface.clear()
	for i in ROUTES.size():
		var bird := MeshInstance3D.new()
		var feathers := ShaderMaterial.new()
		feathers.shader = preload("res://shaders/Kite.gdshader")
		bird.mesh = mesh
		bird.material_override = feathers
		bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bird.extra_cull_margin = .55
		bird.visibility_range_end = 185.
		add_child(bird)
		birds.append(bird)
	sample_time(0.)

static func path(i: int,t: float) -> Vector3:
	var route: Array = ROUTES[i]
	var center: Vector3 = route[0]
	var radii: Vector2 = route[1]
	var a: float = t*route[2]+route[3]+.23*sin(.267*t+i)
	# 큰 원을 그리며 고도를 얻었다가 서서히 내려온다. 기류 중심도 천천히 흐른다.
	return center+Vector3(radii.x*cos(a)+3.2*sin(.104*t+i),2.1*sin(.192*t+i)+.84*cos(a),-radii.y*sin(a)+2.6*sin(.083*t-i))

func sample_time(t: float) -> void:
	for i in birds.size():
		var bird := birds[i]
		var center := path(i,t)
		var before := path(i,t-.12)
		var after := path(i,t+.12)
		var velocity := after-before
		var lift := Vector3.UP*9.81+(before-center+after-center)/(.12*.12)
		bird.transform = Transform3D(Basis.looking_at(velocity,lift),center)
		# 짧게 세 번 젓고 오래 활공한다.
		var phase := fposmod(t+3.71*i,12.67+i*1.24)
		var beat := smoothstep(0.,.24,phase)*(1.-smoothstep(1.,1.28,phase))
		var arm := .042*sin(2.63*t+i)+beat*.54*sin(phase*TAU*2.34)
		var wrist := -.084+beat*.39*sin(phase*TAU*2.34-1.12)
		bird.material_override.set_shader_parameter("flex",Vector2(arm,wrist))

func _process(delta: float) -> void:
	seconds += delta
	sample_time(seconds)
