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
static var paint: ShaderMaterial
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

func shade(base: String,strength: float,tint: Color) -> Color:
	var color := (tint if tint.a>0. else Color(base)).srgb_to_linear()*rng.randf_range(.88,1.12)
	# 꼭짓점 색은 1을 넘지 못해 넷으로 나눠 담고 셰이더에서 되돌린다.
	color.a = minf(strength*.25,1.)
	return color

# near·far 는 띠에서 앞쪽 두 점과 뒤쪽 두 점의 색
func quad(at: Array,uv: Array,normal: Vector3,color: Color,pick: Vector2,near := color,far := color) -> void:
	var flip: bool = (at[1]-at[0]).cross(at[2]-at[0]).dot(normal)>0.
	for i: int in ([0,2,1,0,3,2] if flip else [0,1,2,0,2,3]):
		tool.set_color(near if i==0 or i==3 else far)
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
