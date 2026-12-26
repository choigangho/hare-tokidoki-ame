class_name HareWalkTar
## 큰길 선로 쪽 보도의 아스팔트 재질. 서쪽 보도(WestRoad.gd), 육교 동쪽(BridgeGoods.gd), 건널목 둘레(RailWalk.gd)가 함께 쓴다.
## 건널목 오르막은 look에 CrossingRamp.gdshader를 넘긴다. 메가스캔이 없으면 grain 그림의 알갱이로 대신한다.
## metre는 UV 1이 몇 m인지, band는 울타리 밑 콘크리트 판 띠의 폭이다.
static func skin(grain: Texture2D,metre := 1.,band := 0.,look: Shader = preload("res://shaders/WalkTar.gdshader")) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = look
	mat.set_shader_parameter("grain",grain)
	mat.set_shader_parameter("metre",metre)
	mat.set_shader_parameter("band",band)
	if HareScans.ready(["asphalt","concrete_floor"]):
		mat.set_shader_parameter("skin",HareScans.picture("asphalt","Color"))
		mat.set_shader_parameter("dents",HareScans.picture("asphalt","NormalGL"))
		mat.set_shader_parameter("slab_dents",HareScans.picture("concrete_floor","NormalGL"))
		mat.set_shader_parameter("scanned",1.)
	return mat
