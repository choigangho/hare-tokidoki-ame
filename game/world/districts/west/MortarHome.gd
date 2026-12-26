extends "res://world/districts/west/CornerHome.gd"
## 염색집(B2356)의 동쪽 끝. 철탑 뒤로 보이는 누런 회벽 이층집의 겹친 박공 둘이다(N228 N231 N236).
## 구운 나무 벽은 SlopeHome.strip 이 이 면만 걷어 낸다. 지붕과 길 쪽 뒷벽은 그대로다.
const MORTAR_WARM := "smooth_9f9686"
const FACE_A := Vector2(138.73,-100.25)
const FACE_B := Vector2(142.96,-95.63)
const WOOD := "4a3c33"

func build(concrete: Texture2D) -> void:
	grain = concrete
	name = "MortarHome"
	var out := Vector3(.738,0,-.675)
	var mid := (FACE_A+FACE_B)*.5
	yard = Transform3D(Basis(out,Vector3.UP,out.cross(Vector3.UP)),Vector3(mid.x,0,mid.y))
	# 구운 벽이 있던 면을 먼저 막는다.
	stand(FACE_B,FACE_A)
	block(-.02,FACE_A.distance_to(FACE_B)+.10,20.4,28.85,-.35,.0,MORTAR_WARM)
	for ends: Array in [[Vector2(140.52,-93.40),FACE_B],[Vector2(141.27,-92.67),Vector2(140.52,-93.40)]]:
		stand(ends[0],ends[1])
		block(-.02,ends[0].distance_to(ends[1])+.02,20.4,28.85,-.3,.0,MORTAR_WARM)
	shell(-2.6,.40,2.75,-2.75,20.4,28.05,29.55,MORTAR_WARM)
	shell(-.5,1.45,2.45,-1.95,20.2,24.75,25.95,MORTAR_WARM)
	# 위층 창. 나무 난간과 작은 기와 눈썹지붕
	stand(local(.40,2.75),local(.40,-2.75))
	block(1.95,3.55,26.05,27.05,.0,.02,"pane_39434a")
	for x: float in [1.95,2.75,3.55]:
		block(x-.025,x+.025,26.05,27.05,.0,.06,WOOD)
	for y: float in [26.05,27.05]:
		block(1.9,3.6,y-.03,y+.03,.0,.07,WOOD)
	railing(1.75,3.75,26.02,26.58,WOOD)
	piece(home*Vector3(2.75,27.30,.34),Vector3(2.4,.06,.78),"tile_4a4d53",home.basis*Basis(Vector3.RIGHT,.36))
	for i in 10:
		piece(home*Vector3(1.60+.255*i,27.34,.34),Vector3(.08,.05,.78),"tile_4a4d53",home.basis*Basis(Vector3.RIGHT,.36))
	for x: float in [1.75,3.75]:
		span(home*Vector3(x,26.85,.02),home*Vector3(x,27.12,.62),.05,.06,WOOD)
	# 아래층 창
	stand(local(1.45,2.45),local(1.45,-1.95))
	block(1.55,2.95,22.95,23.85,.0,.02,"pane_39434a")
	for x: float in [1.55,2.25,2.95]:
		block(x-.02,x+.02,22.95,23.85,.0,.05,"3b3c3e")
	for y: float in [22.95,23.85]:
		block(1.52,2.98,y-.02,y+.02,.0,.06,"3b3c3e")
	finish_parts()
	finish_tubes(pipes,12)
