extends "res://world/buildings/Shop.gd"
## 해바라기 골목 위, 학교 건너편 문구점.
const WOOD := "704935"
const EDGE := "ab7951"
const GREEN := "325957"
const RED := "b84b32"
const COVERS := ["558586","b84b32","dfb75f","687c98","a6ad84","cf896d"]

func build() -> void:
	var along := Vector3(4.79,0,10.51).normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),Vector3(285.14,0,-181.28))
	load_type()
	# 오래된 녹색 차양과 법랑 간판.
	piece(Vector3(5.77,22.4,.252),Vector3(11.55,.92,.09),GREEN)
	for y: float in [22.01,22.79]:
		piece(Vector3(5.77,y,.301),Vector3(11.54,.018,.012),PAPER)
	letter("風 待 文 具 店",Vector3(5.77,22.41,.309),.56,PAPER)
	letter("学 校 用 品",Vector3(1.65,22.4,.309),.205,PAPER)
	letter("画 材 ・ 印 刷",Vector3(9.9,22.4,.309),.205,PAPER)
	for i in range(28):
		var x := (i+.5)*.4125
		var tint := "547e74" if i%2 else "4d756b"
		piece(Vector3(x,21.76,.527),Vector3(.4125,.05,.975),tint,Basis(Vector3.RIGHT,.265))
		piece(Vector3(x,21.545,.992),Vector3(.411,.188,.026),tint)
		piece(Vector3(x,21.48,1.007),Vector3(.411,.018,.009),PAPER)
	for i in range(7):
		var x := .16+1.87*i
		span(Vector3(x,21.27,.04),Vector3(x,21.615,.96),.025,.025,INK)
	# 두 짝 미닫이문과 유리 너머로 보이는 낮은 진열장.
	for x: float in [.295,1.16,2.025,2.89,3.75,4.61,5.48,6.07,11.25]:
		piece(Vector3(x,20.37,.095),Vector3(.068,2.4,.09),WOOD)
	for y: float in [19.23,19.7,21.21,21.46]:
		piece(Vector3(2.89,y,.099),Vector3(5.21,.067,.08),WOOD)
	for x: float in [1.59,2.46]:
		piece(Vector3(x,19.45,.104),Vector3(.8,.41,.04),WOOD)
		for i in range(7):
			piece(Vector3(x-.33+i*.11,19.45,.13),Vector3(.014,.4,.025),EDGE)
		piece(Vector3(x+(.347 if x<2 else -.347),20.15,.175),Vector3(.027,.32,.05),EDGE)
		piece(Vector3(x,20.12,.116),Vector3(.79,.028,.04),WOOD)
	piece(Vector3(2.5,20.48,.145),Vector3(.355,.165,.025),PAPER)
	letter("営業中",Vector3(2.5,20.48,.163),.086,INK,0,16)
	piece(Vector3(2.03,19.18,.57),Vector3(1.66,.018,.52),GREEN)
	for x: float in [.72,3.32,4.18,5.04]:
		cabinet(x)
	for i in range(6):
		var x := 6.51+i*.86
		piece(Vector3(x,19.65,.14),Vector3(.85,.93,.17),WOOD)
		piece(Vector3(x,20.12,.18),Vector3(.85,.06,.32),EDGE)
		if i%2==0:
			poster(x,i/2)
	piece(Vector3(.215,20.39,.154),Vector3(.24,1.43,.072),RED)
	letter("文\n房\n具",Vector3(.215,20.4,.2),.17,PAPER,0,32)
	finish_parts()

func cabinet(x: float) -> void:
	piece(Vector3(x,19.92,.12),Vector3(.79,1.49,.05),INK)
	for y: float in [19.35,19.76,20.17,20.58]:
		piece(Vector3(x,y,.245),Vector3(.81,.044,.28),EDGE)
	for side: float in [-.39,.39]:
		piece(Vector3(x+side,19.887,.22),Vector3(.039,1.43,.255),WOOD)
	for row in range(3):
		for i in range(3):
			var p := Vector3(x+(i-1)*.237,19.52+.41*row,.288)
			var cover: String = COVERS[(int(x*5)+2*i+row)%6]
			piece(p,Vector3(.195,.283,.047),cover,Basis(Vector3.RIGHT,.14))
			piece(p+Vector3(0,.057,.026),Vector3(.129,.061,.018),PAPER,Basis(Vector3.RIGHT,.14))
			piece(p+Vector3(-.085,0,.025),Vector3(.013,.28,.006),INK,Basis(Vector3.RIGHT,.14))

func poster(x: float,i: int) -> void:
	# 학용품 광고, 색연필 그림.
	piece(Vector3(x,20.75,.096),Vector3(.582,.844,.022),PAPER)
	var title: String = ["夏の写生会","絵はがき","色えんぴつ"][i]
	letter(title,Vector3(x,21.02,.114),.09,INK,0,22)
	piece(Vector3(x,20.55,.114),Vector3(.51,.29,.008),"558586")
	if i<2:
		# 바다 위로 겹쳐 보이는 섬과 돛단배.
		for j in range(2):
			var turn := .28 if j==0 else -.31
			piece(Vector3(x-.11+j*.21,20.707,.129),Vector3(.23,.065,.009),GREEN,Basis(Vector3.BACK,turn))
		var boat := x-.09+i*.19
		piece(Vector3(boat,20.56,.147),Vector3(.16,.028,.009),INK)
		for j in range(9):
			piece(Vector3(boat-.005*j,20.58+.014*j,.151),Vector3(.104-.011*j,.015,.008),PAPER)
		piece(Vector3(x+.14-i*.29,20.838,.143),Vector3(.075,.075,.009),RED,Basis(Vector3.BACK,.785))
		return
	for j in range(5):
		var tint: String = COVERS[(j+i)%6]
		piece(Vector3(x+(j-2)*.088,20.65,.13+j*.008),Vector3(.053,.27+.055*sin(j*1.8),.01),tint,Basis(Vector3.BACK,-.26))
