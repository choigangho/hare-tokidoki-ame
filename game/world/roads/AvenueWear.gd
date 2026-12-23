class_name HareAvenueWear extends Node3D
## 큰길 차도의 손때. 수도관을 묻고 덧댄 자국, 때운 네모, 메운 금, 맨홀을 길 표면에 얇게 얹는다.
## 자리와 크기는 추정이다. 색은 꼭짓점에 넣고 한 번에 그린다. 가로 위치 d는 +가 선로 쪽이다.
const LIFT := .0135
var tool := SurfaceTool.new()
var road: Node3D
var rng := RandomNumberGenerator.new()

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
	var gear := HareStreetProps.new()
	gear.name = "AvenueLids"
	add_child(gear)
	for item: Array in [[6.0,-1.15,"manhole"],[15.4,-1.15,"manhole_plain"],[25.,-1.1,"manhole"],[33.5,-1.05,"manhole_plain"],[12.8,2.9,"manhole_plain"],[41.7,-2.6,"lid_hydrant"],[46.,2.35,"manhole_plain"],[58.,2.35,"manhole"]]:
		var at := spot(item[0],item[1])
		var way := spot(item[0]+.5,item[1])-spot(item[0]-.5,item[1])
		gear.put(item[2],Transform3D(Basis.looking_at(way,Vector3.UP),at+Vector3.UP*.004))
	gear.finish()

func spot(i: float,d: float) -> Vector3:
	var k := floori(i)
	return (road.point_at(k,d) as Vector3).lerp(road.point_at(k+1,d),i-k)+Vector3.UP*LIFT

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
