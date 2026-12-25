extends SceneTree
## 실행: Godot --path game --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/CheckShader.gd
## 셰이더를 파일 그대로, 그리고 공통 마감(Finish.gd)을 덧입혀서 모두 읽혀 본다. 검사 화면에 나오지 않는 스캔 식물의 오류도 걸린다.
## 화면 없이는 셰이더를 번역하지 않으므로 --headless 로 돌리지 않는다. 틀린 곳은 엔진이 SHADER ERROR 로 적는다.
const FOLDER := "res://shaders/"

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("[shader] 창이나 가상 화면이 필요함")
		quit(1)
		return
	var finish := HareFinish.new()
	var plain := 0
	var coated := 0
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension()!="gdshader":
			continue
		var paint := ShaderMaterial.new()
		paint.shader = load(FOLDER+file)
		if not paint.shader:
			push_error("[shader] 읽지 못함 "+file)
			continue
		plain += 1
		var before := paint.shader.code
		finish.coat(paint)
		if paint.shader.code!=before:
			coated += 1
	print("[shader] 파일 ",plain,"개, 마감을 입힌 것 ",coated,"개 확인")
	quit()
