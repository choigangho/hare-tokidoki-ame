class_name HareStoryStain extends MeshInstance3D
## 바닥이나 벽의 핏자국 한 장. 앞(+Y)이 보이는 쪽이다. 네모 점으로 찍혀 레트로 화면에 맞는다.
##     add_child(HareStoryStain.pool(1.1))            고인 피. grow 0~1 로 번지게 할 수 있다
##     add_child(HareStoryStain.drag(a,b))            끌고 간 자국
##     add_child(HareStoryStain.drops(1.4))           튄 방울
##     add_child(HareStoryStain.palm())               손자국
const SHADER := preload("res://story/shared/Stain.gdshader")
var mat := ShaderMaterial.new()
var grow := 1.:
	set(value):
		grow = value
		mat.set_shader_parameter("grow",value)
## 1 방금, 0 마른 피
var fresh := 1.:
	set(value):
		fresh = value
		mat.set_shader_parameter("fresh",value)

static func sheet(kind: int,size: Vector2,seed_: float) -> HareStoryStain:
	var one := HareStoryStain.new()
	var plane := PlaneMesh.new()
	plane.size = size
	one.mesh = plane
	one.mat.shader = SHADER
	one.mat.set_shader_parameter("kind",kind)
	one.mat.set_shader_parameter("size",size)
	one.mat.set_shader_parameter("seed",seed_)
	one.material_override = one.mat
	one.position.y = .004
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one

static func pool(wide := 1.,seed_ := 1.) -> HareStoryStain:
	return sheet(0,Vector2(wide,wide),seed_)

static func drops(wide := 1.2,seed_ := 1.) -> HareStoryStain:
	return sheet(1,Vector2(wide,wide),seed_)

static func drag(a: Vector3,b: Vector3,wide := .42,seed_ := 1.) -> HareStoryStain:
	var one := sheet(2,Vector2(wide,a.distance_to(b)),seed_)
	one.transform = Transform3D(Basis.looking_at(b-a),(a+b)*.5+Vector3(0,.004,0))
	return one

static func palm(seed_ := 1.) -> HareStoryStain:
	return sheet(3,Vector2(.24,.24),seed_)
