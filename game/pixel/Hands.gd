extends Node3D
## 일인칭의 내 손. 그림 네 장(벌림 → 쥠)을 팔꿈치에서 손끝으로 뻗은 판에 입혀, 손끝이 세상의 한 자리에 꼭 닿게 세운다.
## 그림은 tools/pixel/own/meal.py 의 hands(). 어느 장면에서든 하나 만들어 reach(이름, 닿을 자리, 쥔 정도) 를 장마다 부른다. 부르지 않은 손은 내려간다.
const WIDE := .36
const LONG := .70
# 그림마다 손끝의 자리(왼쪽 아래에서 m): 젓가락 끝, 그릇을 쥔 엄지와 검지 사이, 검지 끝, 집은 동전
const TIPS := {"me_stick":Vector2(-.030,.662),"me_grip":Vector2(-.060,.462),"me_hold":Vector2(.060,.462),"me_point":Vector2(-.034,.566),"me_coin":Vector2(-.050,.536)}
var town: Control
var layer := 8
var hands := {}        # 이름 → [판, 지금 자리, 올라온 정도, 부른 장인가, 쥔 정도, 팔꿈치가 옆과 앞으로 벌어진 만큼, 갈 자리, 빠르기]

func make(town_in: Control,layer_in: int) -> void:
	town = town_in
	layer = layer_in
	for title: String in TIPS:
		var tip: Vector2 = TIPS[title]
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in 2:      # 둘째 네모는 맨 아래 줄을 늘여 잇는 팔. 멀리 뻗어도 끊겨 보이지 않게
			for q: Vector2 in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				var x := lerpf(.008,.992,q.x)      # 옆 장의 그림이 새지 않게 한 점씩 들인다
				tool.set_normal(Vector3.BACK)
				tool.set_tangent(Plane(Vector3.RIGHT,1.))
				tool.set_uv2(Vector2(1500. if title in ["me_grip","me_hold","me_coin"] else 0.,0))      # 쥔 물건에 파묻히지 않게 눈 쪽으로 조금 당긴다(dot.gdshader 의 UV2)
				tool.set_uv(Vector2(x,.9985 if part else q.y*.9985))
				tool.add_vertex(Vector3((x-.5)*WIDE-tip.x,-tip.y-.6*q.y if part else (1.-q.y)*LONG-tip.y,0))
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		var mat: ShaderMaterial = town.skin(title)
		if not mat.has_meta("arm"):
			mat.set_meta("arm",true)
			mat.set_shader_parameter("dots",(mat.get_shader_parameter("dots") as Vector2)/Vector2(4,1))
			mat.set_shader_parameter("sheet",Vector2(4,1))
			mat.set_shader_parameter("bump",ImageTexture.create_from_image(town.picture(title+".norm")))
			mat.set_shader_parameter("bumpy",1.)
			mat.set_shader_parameter("mine",1.)
			mat.set_shader_parameter("tint",Vector3.ONE*.80)      # 등 바로 밑이라 밝게 뜬다
		node.material_override = mat
		node.layers = layer
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 1.
		node.visible = false
		add_child(node)
		hands[title] = [node,Vector3.INF,0.,false,0.,0.,Vector3.ZERO,18.]

# 손끝을 to(부모 기준)에 댄다. shut 은 쥔 정도, quick 은 따라붙는 빠르기(클수록 바로)
func reach(title: String,to: Vector3,shut: float,quick := 18.,wide := 0.) -> void:
	var h: Array = hands[title]
	h[3] = true
	h[4] = shut
	h[5] = lerpf(h[5],wide,.18)
	h[6] = to
	h[7] = quick

func where(title: String) -> Vector3: return hands[title][1]
func up(title: String) -> float: return hands[title][2]

# eye 는 부모 기준의 눈, side 는 몸의 오른쪽, ahead 는 몸의 앞쪽(둘 다 부모 기준)
func tick(delta: float,eye: Vector3,right: Vector3,ahead: Vector3) -> void:
	for title: String in hands:
		var h: Array = hands[title]
		var hand: float = -1. if title=="me_hold" else 1.
		var low := eye+right*.24*hand-Vector3.UP*.62+ahead*.06
		if h[3]:
			if h[1]==Vector3.INF or h[2]<.01: h[1] = low
			h[1] = h[1].lerp(h[6],1.-exp(-delta*h[7]))
			h[2] = move_toward(h[2],1.,delta*5.)
		elif h[2]>0.:
			h[1] = h[1].lerp(low,1.-exp(-delta*9.))
			h[2] = move_toward(h[2],0.,delta*2.6)
		h[3] = false
		var node: MeshInstance3D = h[0]
		node.visible = h[2]>.02
		if not node.visible: continue
		var to: Vector3 = h[1]
		var elbow: Vector3 = eye+right*(.27+h[5])*hand-Vector3.UP*(.43-h[5]*.5)+ahead*h[5]*1.1
		var y: Vector3 = (to-elbow).normalized()
		var x: Vector3 = y.cross((eye-to).normalized()).normalized()
		node.transform = Transform3D(Basis(x,y,x.cross(y)),to)
		node.set_instance_shader_parameter("cell_at",Vector2(clampi(int(h[4]*3.99),0,3),0))
