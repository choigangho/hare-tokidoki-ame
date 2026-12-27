class_name HareStoryPipe extends Node3D
## 놀이방 구석에서 땅속까지 이어지는 둥근 관 한 벌. 놀이방과 지하 장면이 똑같은 것을 하나씩 세운다.
## 양 끝이 안 보이는 가운데(MIDDLE)에서 장면을 바꾸면 이어진 한 공간이 된다. 몸은 hold() 로 담고 put() 으로 놓는다.
## 원점은 지하 쪽 방바닥이다. 관 끝 테두리의 가운데는 END 이고 -Z 를 보고 나온다. 놀이방 어귀는 mouth() 다.
## 치수: 놀이터 통 안지름 78cm. 콘크리트 쪽은 흔한 하수관(ヒューム管) 호칭 800, 안지름 80cm, 두께 66mm, 하나의 길이 2.43m.
const SOFT := .39
const HARD := .40
const LONG := 2.43
const END := Vector3(0,.40,-.4)
## 플라스틱 통의 가운데 줄(어귀에서 잰 것). 길이가 멋대로 휘는 놀이터 통이다.
const SOFT_WAY := [Vector3.ZERO,Vector3(0,0,-.9),Vector3(.28,-.03,-1.9),Vector3(.95,-.16,-2.75),Vector3(1.72,-.42,-3.5)]
## 콘크리트관은 곧고 이음매에서만 조금씩 꺾인다. [왼오른 각도, 내려가는 각도]
const HARD_WAY := [[45.,13.],[38.,14.],[28.,13.],[17.,10.],[7.,6.],[0.,1.]]
const AROUND := 12
const BLUE := Color(.14,.38,.82)
const TEAL := Color(.16,.5,.52)
## 지하 장면에서는 켠다. 관 끝에 둥근 구멍이 난 벽을 함께 세운다.
var wall := false
var path := PackedVector3Array()
## 어귀에서 잰 길이
var far := PackedFloat32Array()
## 플라스틱이 끝나고 콘크리트가 시작되는 길이
var seam := 0.

static func line() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in SOFT_WAY.size()-1:
		var a: Vector3 = SOFT_WAY[i]
		var b: Vector3 = SOFT_WAY[i+1]
		var before: Vector3 = SOFT_WAY[i-1] if i>0 else a*2.-b
		var after: Vector3 = SOFT_WAY[i+2] if i+2<SOFT_WAY.size() else b*2.-a
		for n in 4:
			out.append(a.cubic_interpolate(b,before,after,n/4.))
	var at: Vector3 = SOFT_WAY[-1]
	out.append(at)
	for turn: Array in HARD_WAY:
		var way := Vector3.FORWARD.rotated(Vector3.RIGHT,-deg_to_rad(turn[1])).rotated(Vector3.UP,-deg_to_rad(turn[0]))
		at += way*LONG
		out.append(at)
	var move := END-at
	for i in out.size():
		out[i] += move
	return out

## 놀이방 어귀의 가운데(이 관의 좌표)
static func mouth() -> Vector3:
	return line()[0]

func _init() -> void:
	path = line()
	var gone := 0.
	for i in path.size():
		if i>0:
			gone += path[i].distance_to(path[i-1])
		far.append(gone)
	seam = far[path.size()-1-HARD_WAY.size()]

func _ready() -> void:
	build()
	if wall:
		end_wall()

## 어귀에서 이만큼 들어온 자리다. 관 밖이면 가장 가까운 자리를 준다.
func along(p: Vector3) -> float:
	p = to_local(p)
	var best := INF
	var out := 0.
	for i in path.size()-1:
		var near := Geometry3D.get_closest_point_to_segment(p,path[i],path[i+1])
		var d := near.distance_squared_to(p)
		if d<best:
			best = d
			out = far[i]+near.distance_to(path[i])
	return out

## 장면을 바꾸는 길이. 어느 끝도 보이지 않는다.
func middle() -> float:
	return seam+LONG*2.5

func inside(p: Vector3) -> bool:
	p = to_local(p)
	for i in path.size()-1:
		if Geometry3D.get_closest_point_to_segment(p,path[i],path[i+1]).distance_to(p)<HARD+.05:
			return true
	return false

## 다른 장면으로 넘길 몸의 상태
func hold(body: HareBody) -> Dictionary:
	return {"at":to_local(body.global_position),"look":body.look,"facing":body.facing,"pose":body.pose,"velocity":body.velocity,"stride":body.stride}

func put(body: HareBody,carry: Dictionary) -> void:
	body.place(to_global(carry.at),carry.look.x)
	body.set_pose(carry.pose)
	if carry.pose==HareBody.Pose.LIE:
		body.lay_out(Vector3(sin(carry.facing),0,cos(carry.facing)))
	body.look = carry.look
	body.facing = carry.facing
	body.velocity = carry.velocity
	body.stride = carry.stride

# --- 짓기 ---

## 한 자리의 둘레. 휘는 데서도 테두리가 관에 직각이다.
func ring(i: int,s: float,r: float) -> Array:
	var on := (path[i+1]-path[i]).normalized()
	var at := path[i]+on*s
	var way := on
	if s<.001 and i>0:
		way = (on+(path[i]-path[i-1]).normalized()).normalized()
	elif s>path[i].distance_to(path[i+1])-.001 and i+2<path.size():
		way = (on+(path[i+2]-path[i+1]).normalized()).normalized()
	var x := way.cross(Vector3.UP).normalized()
	var y := x.cross(way)
	var out := PackedVector3Array()
	for k in AROUND+1:
		var a := (k%AROUND+.5)*TAU/AROUND
		out.append(at+(x*cos(a)+y*sin(a))*r/cos(PI/AROUND))
	return [out,at,far[i]+s]

func build() -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := {"plastic":PackedVector3Array(),"concrete":PackedVector3Array()}
	var hard_from := path.size()-1-HARD_WAY.size()
	for i in path.size()-1:
		var long := path[i].distance_to(path[i+1])
		if i<hard_from:
			var tint := BLUE.lerp(TEAL,smoothstep(1.2,seam,far[i]))
			strip(made,ring(i,0.,SOFT),ring(i,long,SOFT),tint,0.,faces.plastic)
			continue
		# 이음매: 앞 관의 끝이 소켓 속에 물린 자리. 한 손가락쯤 벌어져 있다.
		var first := i==hard_from
		var gap := .1 if first else .03
		var deep := .05 if first else .025
		var a := ring(i,0.,SOFT if first else HARD)
		strip(made,a,ring(i,.001,HARD+deep),Color(.05,.05,.05),1.,[])
		strip(made,ring(i,.001,HARD+deep),ring(i,gap,HARD+deep),Color(.3,.29,.27),1.,[])
		strip(made,ring(i,gap,HARD+deep),ring(i,gap+.001,HARD),Color(.8,.78,.72),1.,[])
		# 관 하나를 셋으로 나눠, 이음매 곁은 물때로 어둡고 가운데는 말끔하다.
		var stops := [gap+.001,.45,LONG-.35,long]
		for n in 3:
			strip(made,ring(i,stops[n],HARD),ring(i,stops[n+1],HARD),Color.WHITE if n==1 else Color(.78,.77,.74),1.,[])
		strip(null,a,ring(i,long,HARD),Color.WHITE,1.,faces.concrete)
	var shown := MeshInstance3D.new()
	shown.mesh = made.commit()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://story/resort/tube.gdshader")
	paint.set_shader_parameter("glow",.12)
	shown.material_override = paint
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)
	for kind: String in faces:
		solid(kind,faces[kind])
	flanges(hard_from)

func strip(made: SurfaceTool,a: Array,b: Array,tint: Color,hard: float,face: Variant) -> void:
	for k in AROUND:
		var four := [a[0][k],a[0][k+1],b[0][k+1],b[0][k]]
		if face is PackedVector3Array:
			face.append_array(PackedVector3Array([four[0],four[1],four[2],four[0],four[2],four[3]]))
		if not made:
			continue
		# 바닥 두 칸은 물이 흐른 자리라 더 어둡다.
		var low := hard>0. and k==8
		for c: int in [0,2,1,0,3,2]:
			var from: Array = a if c<2 else b
			made.set_normal((from[1]-four[c]).normalized())
			made.set_color((tint*(.62 if low else 1.)).srgb_to_linear())
			made.set_uv(Vector2(from[2],(k+int(c in [1,2]))*TAU/AROUND*HARD))
			made.set_uv2(Vector2(0,hard))
			made.add_vertex(four[c])

func solid(kind: String,points: PackedVector3Array) -> void:
	var stay := StaticBody3D.new()
	stay.set_meta("surface",kind)
	var form := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(points)
	form.shape = shape
	stay.add_child(form)
	add_child(stay)

# 플라스틱 토막을 잇는 테두리. 안에서는 볼트 머리가 조금 비어져 나온다.
func flanges(until: int) -> void:
	for i in range(4,until+1,4):
		var on := (path[mini(i+1,path.size()-1)]-path[i-1]).normalized()
		var x := on.cross(Vector3.UP).normalized()
		var band := TorusMesh.new()
		band.inner_radius = SOFT-.006
		band.outer_radius = SOFT+.05
		band.rings = AROUND
		band.ring_segments = 4
		var one := MeshInstance3D.new()
		one.mesh = band
		one.material_override = HareResortKit.paint(Color(.95,.7,.12) if i==until else TEAL*.7)
		one.transform = Transform3D(Basis(x,on,x.cross(on)).rotated(on,PI/AROUND),path[i])
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(one)

# 지하 쪽 벽. 관이 한 뼘 비어져 나오고 둘레는 거칠게 깨 낸 자리다.
func end_wall() -> void:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := PackedVector3Array()
	var z := END.z
	var last := path.size()-2
	var lip := ring(last,LONG,HARD)
	var rim: PackedVector3Array = lip[0]
	var outer: PackedVector3Array = ring(last,LONG,HARD+.066)[0]
	var step := Vector3(0,0,.12)
	for k in AROUND:
		quad(made,face,[rim[k],rim[k+1],outer[k+1],outer[k]],Color(.9,.88,.82))
		quad(made,face,[outer[k],outer[k+1],outer[k+1]+step,outer[k]+step],Color(.6,.58,.54))
		# 벽
		var far_ := []
		for p: Vector3 in [outer[k],outer[k+1]]:
			var way := Vector2(p.x-END.x,p.y-END.y).normalized()
			var rough := 1.08+.12*fposmod(sin((k+int(p==outer[k+1]))%AROUND*12.9898)*43758.5,1.)
			far_.append([Vector3(END.x+way.x*(HARD+.066)*rough,maxf(END.y+way.y*(HARD+.066)*rough,-.02),z+.12),edge(way,z+.05)])
		quad(made,face,[outer[k]+step,outer[k+1]+step,far_[1][0],far_[0][0]],Color(.2,.18,.16))
		quad(made,face,[far_[0][0],far_[1][0],far_[1][1],far_[0][1]],Color(.85,.83,.78))
	var shown := MeshInstance3D.new()
	made.generate_normals()
	shown.mesh = made.commit()
	shown.material_override = HareResortKit.paint(Color(.62,.6,.56),0.,1,.14,Color(.42,.4,.36))
	add_child(shown)
	solid("concrete",face)

func edge(way: Vector2,z: float) -> Vector3:
	var best := INF
	for one: Vector2 in [Vector2(1.2,way.x),Vector2(-1.2,way.x),Vector2(2.4-END.y,way.y),Vector2(-END.y-.02,way.y)]:
		if one.x*one.y>.00001:
			best = minf(best,one.x/one.y)
	return Vector3(END.x+way.x*best,END.y+way.y*best,z)

func quad(made: SurfaceTool,face: PackedVector3Array,p: Array,tint: Color) -> void:
	for c: int in [0,2,1,0,3,2]:
		made.set_color(tint)
		made.add_vertex(p[c])
		face.append(p[c])
