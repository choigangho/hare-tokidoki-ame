extends "res://SailRow12.gd"
## 국토지리원 윤곽 안에서 경사면과 나무를 피해 몸채를 나눈다. 좌표는 각 건물의 중심이다.

var plaster: Texture2D
var finishes := {}

func part_material(tint: String) -> Material:
	if plaster and finishes.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint).lightened(.13)
		mat.albedo_texture = plaster
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE*.31
		mat.roughness = .84
		return mat
	return super.part_material(tint)

func hillside() -> void:
	finishes = {STONE:true,"79766d":true}
	# B2193·2194. 윗집은 낮은 부엌채와 마루 높이를 달리한다.
	home(357.62,245.35,22.36,.152,9.1,6.74,5.31,"cec4a9",2)
	home(365.20,246.60,21.91,.152,5.53,5.57,3.08,"816356",0)
	home(366.30,237.78,21.86,.037,8.52,4.96,5.46,"a9aca5",1)
	# B2195 서쪽 녹나무와 레몬나무 옆은 뜰로 남긴다.
	home(363.34,228.39,20.16,.043,7.72,5.46,3.21,"c4b8a5",0)
	# B2197·2198. 굽이 안쪽 대지의 긴 변이 골목을 향한다.
	home(381.14,217.54,17.69,-1.44,8.71,5.36,5.34,"bb9c79",2)
	home(383.57,201.18,15.16,-1.46,11.68,8.96,5.77,"dbd6c5",1)
	# B2591·2592 철길 쪽 뒷벽과 골목 면. 현관이 북쪽을 향한다.
	home(368.42,176.52,10.34,PI+.416,7.22,6.39,5.32,"acb6ab",2)
	home(375.05,177.49,10.85,PI+.416,5.24,5.31,3.17,"b69070",0)
	home(384.67,181.04,10.32,PI+.472,9.18,2.28,3.05,"928877",1)
	# 바깥 지도와 맞닿은 세 채. 남쪽 긴 집은 철길보다 한 단 높다.
	home(397.99,188.05,9.18,.439,10.76,3.87,5.17,"af947d",2)
	home(395.82,208.08,13.88,.157,8.35,7.86,5.34,"989d98",0)
	home(402.39,201.00,11.74,-1.14,7.22,3.89,3.18,"c5b78f",1)
	# LN083을 마주한 B2184와 B2186, 뒤쪽 B2185의 본채와 별채.
	home(370.58,265.18,28.03,.277,3.26,1.89,2.58,"8c7860",1)
	home(376.98,268.49,28.51,.16,6.43,10.04,5.65,"cec3ac",2)
	home(383.39,278.31,30.94,.25,9.43,8.61,5.51,"b1a797",0)
	home(392.11,280.75,31.09,.25,6.83,8.43,3.23,"9a7a68",1)
	orchard()
	glazing()
	finish_parts()
	finish_tubes(pipes)

func home(x: float,north: float,level: float,angle: float,w: float,d: float,h: float,paint: String,style: int) -> void:
	finishes[paint] = true
	var pose := Transform3D(Basis(Vector3.UP,angle),Vector3(x,level,-north))
	var model := preload("res://SailRow12.gd").new()
	model.house(-w*.5,w*.5,d*.5,-d*.5,0,h,paint,style)
	# 철길 쪽에서 기초 아래가 보이지 않도록 돌축대를 원경 지면 아래까지 내린다.
	model.piece(Vector3(0,-4.18,0),Vector3(w+.026,5.78,d+.026),"79766d")
	model.piece(Vector3(0,-.23,-d*.5-.026),Vector3(w+.08,.16,.11),"979287")
	for i in range(maxi(1,floori(w/2.7))):
		var p := Vector3((i-(maxi(1,floori(w/2.7))-1)*.5)*2.5,1.23,-d*.5)
		model.window(p,Vector3.FORWARD,1.33,.89,true)
		if h>4.:
			model.window(p+Vector3.UP*2.12,Vector3.FORWARD,1.72,1.24,false)
	merge_parts(model.pieces,pieces,pose)
	merge_parts(model.pipes,pipes,pose)
	model.free()

func merge_parts(source: Dictionary,target: Dictionary,pose: Transform3D) -> void:
	for tint: String in source:
		if not target.has(tint):
			target[tint] = []
		for part: Transform3D in source[tint]:
			target[tint].append(pose*part)

# 비탈 배수 방향을 따라 밭을 세 단으로 나누고 좁은 흙길을 두 군데 남긴다.
func orchard() -> void:
	for i in range(3):
		var a := Vector3(366.94-i*.53,13.75+i*.18,-193.13-i*4.72)
		var b := a+Vector3(8.98,.50,-1.23)
		for j in range(17):
			if (j in [4,5] and i!=1) or (j in [12,13] and i==1):
				continue
			var p := a.lerp(b,j/17.)
			var q := a.lerp(b,(j+1)/17.)
			span(p-Vector3.UP*.39,q-Vector3.UP*.39,.32,1.03,["787369","817967","757267"][j%3])
			span(p+Vector3.UP*.14,q+Vector3.UP*.14,.36,.076,"a09b8a")
	# 낡은 농기구 창고 자리 B2590
	var c := Vector3(372.61,13.76,-188.61)
	var frame := Basis(Vector3.UP,-.039)
	piece(c+Vector3.UP*.85,Vector3(2.31,2.29,1.51),"797b70",frame)
	for i in range(23):
		piece(c+frame*Vector3(-1.1+i*.1,1.,.759),Vector3(.026,1.94,.022),"909181",frame)
	piece(c+Vector3.UP*2.04,Vector3(2.66,.104,1.94),"554f48",frame*Basis(Vector3.RIGHT,.11))
	for i in range(2):
		var p := c+frame*Vector3(i*.61-.31,.89,.791+i*.046)
		piece(p,Vector3(.62,1.78,.061),"5f6158",frame)
		piece(p+frame*Vector3(0,.48,.04),Vector3(.52,.52,.038),"9eaca1",frame)
		piece(p+frame*Vector3((1-2*i)*.24,-.07,.062),Vector3(.027,.21,.032),"292c2a",frame)

# 창틀 안쪽의 유리만 한 메시로 묶어 집마다 커튼의 길이와 비치는 하늘을 달리한다.
func glazing() -> void:
	var panes := SurfaceTool.new()
	panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := 0
	for tint: String in [GLASS,FROST]:
		for frame: Transform3D in pieces[tint]:
			var axes := frame.basis
			var seed := ((index*43)%97+.5)/97.
			var kind := 4 if tint==FROST else (2 if index%9==0 else 0)
			for uv: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
				panes.set_color(Color(seed,axes.x.length()/6.,axes.y.length()/4.))
				panes.set_normal(axes.z.normalized())
				panes.set_uv(uv+Vector2(kind,0))
				panes.add_vertex(frame*Vector3(uv.x-.5,uv.y-.5,.5))
			index += 1
		pieces.erase(tint)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://Window12.gdshader")
	panes.set_material(glass)
	var windows := MeshInstance3D.new()
	windows.mesh = panes.commit()
	add_child(windows)
