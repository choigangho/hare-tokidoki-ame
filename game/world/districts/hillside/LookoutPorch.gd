extends "res://world/buildings/RooftopHome.gd"
## B2336. 돌담을 파고 들어가는 네 단. 절개선은 roof_lane.porch_cut과 맞춘다.
const BASE := Vector3(130.44,40.5,-139.45)
const CENTER := .885
const TOP := .026
const RISE := .167
const RUN := .29
const PAD := .83
var inverse := Transform3D.IDENTITY

func build(boards: Texture2D) -> void:
	timber = boards
	var axis := Vector3(5.84,0,-7.18).normalized()
	transform = Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),BASE)
	inverse = transform.affine_inverse()
	piece(Vector3(CENTER,-.29,.415),Vector3(1.423,.604,.83),"726961")
	for j in 4:
		for i in 7:
			var shade: String = ["977462","946f5a","9f7e6a","896859"][(i+3*j+i*j)%4]
			piece(Vector3(.285+i*.2,.019,.121+j*.202),Vector3(.196,.014,.198),shade)
	for j in range(1,4):
		var y := TOP-j*RISE
		var z := PAD+j*RUN
		piece(Vector3(CENTER,y-.275,z-RUN*.5),Vector3(1.11,.5,RUN+.003),"847c71")
		piece(Vector3(CENTER,y-.022,z-RUN*.5),Vector3(1.11,.044,RUN+.018),"928e85")
		for k in 3:
			piece(Vector3(CENTER,y,z-.022-k*.019),Vector3(.923,.002,.008),"756c5f")
	# 두 옆턱은 비탈의 흙을 받치고 끝에서 길 높이로 낮아진다.
	for side: float in [-1.,1.]:
		var x := CENTER+side*.538
		for j in 3:
			var h := .074-j*.124
			var z := PAD+(j+.5)*RUN
			piece(Vector3(x,h-.43,z),Vector3(.124,.86,RUN),"766e64")
			piece(Vector3(x,h+.021,z),Vector3(.137,.042,RUN-.002),"999388")
	for x: float in [.188,.576,1.554]:
		piece(Vector3(x,1.048,.051),Vector3(.057,2.05,.104),DARK)
	piece(Vector3(.871,2.049,.053),Vector3(1.44,.078,.112),ASH)
	for i in 4:
		piece(Vector3(.38,.425+i*.417,.055),Vector3(.35,.019,.048),ASH)
	# 오후 볕을 가리는 발. 창을 반만 가려 아래쪽 유리와 창틀을 남긴다.
	hood(4.62,2.66,2.14,.61)
	for i in 39:
		var shade: String = ["bd975d","b08c59","a58254","b28e53"][i%4]
		piece(Vector3(4.573,2.538-.023*i,.412),Vector3(1.758,.019,.015),shade)
	for i in 6:
		piece(Vector3(3.807+i*.306,2.105,.42),Vector3(.014,.946,.012),DARK)
	for y: float in [2.564,1.638]:
		piece(Vector3(4.573,y,.412),Vector3(1.82,.043,.041),ASH)
	# 화분 쪽에만 짧은 손잡이를 두고 내려오는 쪽은 계단 끝에서 멈춘다.
	var high := Vector3(CENTER+.538,.812,.892)
	var low := Vector3(high.x,.402,1.607)
	for tip: Vector3 in [high,low]:
		var foot := .116 if tip==high else -.132
		tube(tubes,Vector3(tip.x,foot+.01,tip.z),.049,.026,FRAME)
		tube(tubes,Vector3(tip.x,(foot+tip.y)*.5,tip.z),.018,tip.y-foot,FRAME)
		tube(tubes,tip-Vector3.UP*.027,.024,.054,FRAME)
	tube(tubes,high.lerp(low,.5),.022,high.distance_to(low)+.042,DARK,0.,atan2(low.z-high.z,low.y-high.y))
	finish_tubes(tubes)
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 52.
		child.visibility_range_end_margin = 5.

func floor_at(at: Vector2,ground: float) -> float:
	var p := inverse*Vector3(at.x,0,at.y)
	if p.z<.32 or p.z>=PAD+3*RUN:
		return ground
	if absf(p.x-CENTER)<.45:
		return BASE.y+TOP-RISE*maxi(0,1+floori((p.z-PAD)/RUN))
	if absf(p.x-CENTER)<.624 and p.z>=PAD:
		return -INF
	return ground
