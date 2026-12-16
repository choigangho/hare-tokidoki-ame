extends "res://world/buildings/RooftopHome.gd"
## B2072. LN052의 높은 꽃밭과 LN148 내리막 사이에 걸친 집.
const BASE := Vector3(236.39,34.65,-270.02)
const PAD := .955
const RUN := .31
const RISE := .167
const TOP := .027
const LEFT := 3.266
const RIGHT := 4.65
const MID := (LEFT+RIGHT)*.5
const SLATE := "62696b"
const CAP := "aba18c"
var inverse := Transform3D.IDENTITY

func build(boards: Texture2D) -> void:
	timber = boards
	var along := Vector3(2.67,0,7.34).normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),BASE)
	inverse = transform.affine_inverse()
	stairs()
	banks()
	hood(3.734,2.327,2.063,.895)
	for x: float in [3.084,4.413]:
		piece(Vector3(x,1.067,.054),Vector3(.061,2.106,.118),DARK)
	piece(Vector3(3.754,2.082,.062),Vector3(1.407,.083,.128),ASH)
	for j in 6:
		piece(Vector3(3.268,.28+j*.285,.055),Vector3(.317,.023,.038),ASH)
	piece(Vector3(2.852,1.782,.073),Vector3(.179,.226,.153),SLATE)
	piece(Vector3(2.852,1.782,.164),Vector3(.138,.184,.088),"edd9b7")
	for j in 3:
		piece(Vector3(2.852,1.718+.064*j,.21),Vector3(.168,.012,.016),SLATE)
	finish_parts()
	finish_tubes(tubes)
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 56.
		child.visibility_range_end_margin = 5.

func stairs() -> void:
	piece(Vector3(3.923,-.372,.48),Vector3(1.934,.766,.955),SLATE)
	for i in 10:
		for j in 5:
			var shade: String = ["a89e90","958e81","a39885"][(i+2*j+i*j)%3]
			piece(Vector3(3.055+.193*i,.019,.098+.19*j),Vector3(.189,.016,.186),shade)
	for j in 2:
		var y := TOP-(j+1)*RISE
		var z := PAD+(j+.5)*RUN
		piece(Vector3(MID,y-.327,z),Vector3(1.373,.611,RUN+.002),"81796e")
		piece(Vector3(MID,y-.022,z),Vector3(1.371,.044,RUN+.018),CAP)
		for k in 3:
			piece(Vector3(MID,y,z+.137-.019*k),Vector3(1.208,.003,.008),SLATE)
	for x: float in [LEFT,RIGHT]:
		for j in 2:
			var z := PAD+(j+.5)*RUN
			var h := .091-j*RISE
			piece(Vector3(x,h-.43,z),Vector3(.127,.849,RUN),"7f786d")
			piece(Vector3(x,h,z),Vector3(.142,.038,RUN-.003),CAP)
	# 오른쪽 좁은 화단과 계단 사이 손잡이
	var high := Vector3(RIGHT,.839,1.038)
	var low := Vector3(RIGHT,.586,1.493)
	for tip: Vector3 in [high,low]:
		var foot := .11 if tip==high else .11-RISE
		tube(tubes,Vector3(tip.x,foot+.012,tip.z),.047,.026,FRAME)
		tube(tubes,Vector3(tip.x,(foot+tip.y)*.5,tip.z),.018,tip.y-foot,FRAME)
	tube(tubes,high.lerp(low,.5),.022,high.distance_to(low)+.046,ASH,0.,atan2(low.z-high.z,low.y-high.y))

func banks() -> void:
	# 떠 있던 흙띠 양옆을 경사에 맞춰 받치고 윗골목까지 갓돌을 잇는다.
	var slope := Basis(Vector3(1,-.19,-.061),Vector3.UP,Vector3.BACK)
	piece(Vector3(1.967,.024,1.485),Vector3(2.522,.851,.131),"82796b",slope)
	piece(Vector3(1.967,.477,1.485),Vector3(2.535,.063,.149),CAP,slope)
	var inside := Basis(Vector3(1,-.19,0),Vector3.UP,Vector3.BACK)
	piece(Vector3(1.967,.018,.992),Vector3(2.528,.86,.113),"877f70",inside)
	piece(Vector3(1.967,.475,.992),Vector3(2.535,.056,.143),CAP,inside)
	piece(Vector3(3.199,-.15,1.191),Vector3(.114,.749,.514),"82796b")
	piece(Vector3(3.199,.235,1.191),Vector3(.121,.042,.515),CAP)
	var soil := Basis(Vector3(1,-.19,-.03),Vector3.UP,Vector3.BACK)
	piece(Vector3(1.967,.285,1.235),Vector3(2.502,.312,.413),"65533f",soil)
	var herbs := HareBorder.new().build(false,false)
	for i in 8:
		var plant := MeshInstance3D.new()
		plant.mesh = herbs
		var dx := (i-3.5)*.307
		plant.position = Vector3(1.967+dx,.429-.19*dx,1.227-.03*dx)
		plant.rotation.y = i*2.45
		plant.scale = Vector3.ONE*(.55+.12*cos(i*3.))
		add_child(plant)
	# 집 아래 좁은 흙단은 계단 옆 화분을 두는 선반으로 쓴다.
	piece(Vector3(5.628,-.348,1.026),Vector3(1.846,.577,.566),"71665b")
	piece(Vector3(5.628,-.038,1.026),Vector3(1.858,.052,.588),CAP)
	var blooms := HareBorder.new().build(true)
	var leaves := HareBorder.new().build(false)
	for i in 3:
		var pot := MeshInstance3D.new()
		pot.mesh = leaves if i==1 else blooms
		pot.position = Vector3(5.062+i*.573,.012,.977)
		pot.rotation.y = 1.92*i
		add_child(pot)

func floor_at(at: Vector2,ground: float) -> float:
	var p := inverse*Vector3(at.x,0,at.y)
	if p.z<.32 or p.z>=PAD+2*RUN:
		return ground
	if p.x>2.986 and p.x<4.823 and p.z<PAD and (p.x>3.25 or p.z<.85):
		return BASE.y+TOP
	if p.x>LEFT+.14 and p.x<RIGHT-.14 and p.z>=PAD:
		return BASE.y+TOP-RISE*(1 if p.z<PAD+RUN else 2)
	if p.x>3.116 and p.x<4.824 and p.z>=PAD:
		return -INF
	if p.x>4.823 and p.x<6.558 and p.z>.516 and p.z<1.314:
		return -INF
	if p.x>.691 and p.x<3.116 and p.z>.864 and p.z<1.768-.061*p.x:
		return -INF
	return ground
