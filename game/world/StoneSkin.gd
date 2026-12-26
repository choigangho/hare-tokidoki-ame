class_name HareStoneSkin
## 돌벽이 함께 쓰는 겉면. 통로 석축과 같은 바위 스캔, 알갱이, 정 자국, 벗겨진 자리, 물때, 틈의 그늘이 들어 있다.
## 돌의 모양과 빛깔은 벽마다 다르게 두고 이 재질만 같이 쓴다.
# p_stone_grain 의 평균색. 그 그림에 맞춰 고른 돌빛이 그대로 남게 곱한다.
const GRAIN_MEAN := Vector3(.572,.546,.490)

## tint 돌빛(점 색)에 곱할 선형 값, old 닳고 때 탄 정도, pits 정 자국의 깊이
static func laid(tint := GRAIN_MEAN,old := .55,pits := .8) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/LaidStone.gdshader")
	rock(mat)
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("old",old)
	mat.set_shader_parameter("pits",pits)
	return mat

## 바위 스캔. 없으면 자갈 그림으로 대신한다.
static func rock(mat: ShaderMaterial) -> void:
	var scanned := HareScans.ready(["bare_rock"])
	mat.set_shader_parameter("rock",HareScans.picture("bare_rock","Color") if scanned else HarePictures.gen("gravel","Color"))
	mat.set_shader_parameter("dent",HareScans.picture("bare_rock","NormalGL") if scanned else HarePictures.gen("gravel","NormalGL"))
	if scanned:
		mat.set_shader_parameter("even",.094)
		mat.set_shader_parameter("metres",.8)
