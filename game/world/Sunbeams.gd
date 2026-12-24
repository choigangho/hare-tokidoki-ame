class_name HareSunbeams
extends Node3D
## 바깥에 드는 볕 줄기. 맑은 날에만, 볕이 새어 드는 티가 나는 숲길과 상점가 처마 틈에만 옅게 놓는다.
## 하늘(Sky.gd)이 바뀔 때마다 해가 있는 쪽으로 줄기를 돌리고, 해가 낮거나 구름이 덮으면 숨긴다.
# 숲길 줄기가 닿는 땅(x, z)과 폭(m). 흙길 TRAIL 에서 해 쪽이 트인 자리다.
const WOOD := [[243.,-214.6,3.2],[237.6,-222.5,3.6],[236.5,-229.6,3.],[230.4,-232.2,3.2]]
# 천창은 뿌연 유리라 줄기가 서지 않는다. 햇살이 바로 들어 바닥에 볕이 떨어지는 처마 틈에만 놓는다.
# 아케이드를 따라 잰 자리, 처마 틈의 높이, 남쪽으로 잰 자리와 길이, 폭(m). 담 너머 나무 사이로 든다.
const GAPS := [[33.4,4.7,2.8,6.2,1.7]]
# 줄기가 시작하는 나무갓 높이
const CROWN := 11.
var rows: Array[Dictionary] = []
var last := Vector3.ZERO

func build(grove: HareGrove,arcade: Node3D) -> void:
	if grove:
		for spot: Array in WOOD:
			var foot := Vector3(spot[0],ground(grove,spot[0],spot[1])-.2,spot[1])
			if is_finite(foot.y):
				plant(foot,Vector3(spot[2],0,0),Vector3(0,0,spot[2]),CROWN,true,{"dense":.80,"bright":30.,"dust":320,"haze":.10,"leaves":1.5})
	if arcade:
		for gap: Array in GAPS:
			arcade.turn_at(gap[0])
			var frame: Transform3D = arcade.wall
			plant(frame*Vector3(gap[0],gap[1],gap[2]),frame.basis.x*gap[3],frame.basis.z*gap[4],gap[1],false,
				{"dense":.34,"bright":22.,"dust":200,"haze":.10,"leaves":1.1})

# 숲의 땅 격자에는 이음새를 따라 빈 칸이 있어, 비었으면 둘레에서 가장 가까운 높이를 쓴다.
func ground(grove: HareGrove,x: float,z: float) -> float:
	for reach in 5:
		for k in 8:
			var y := grove.height(x+reach*.5*cos(k*TAU/8.),z+reach*.5*sin(k*TAU/8.))
			if is_finite(y):
				return y
	return NAN

# foot 이면 at 은 줄기가 닿는 가운데이고, 아니면 볕이 드는 네모의 모서리다.
func plant(at: Vector3,u: Vector3,v: Vector3,high: float,foot: bool,look: Dictionary) -> void:
	var beam := HareBeam.new()
	look.merge({"at":[at.x,at.y,at.z],"u":[u.x,u.y,u.z],"v":[v.x,v.y,v.z],"way":[0,-high,0]})
	beam.build(look)
	beam.name = "Sunbeam%d" % rows.size()
	add_child(beam)
	rows.append({"beam":beam,"at":at,"u":u,"v":v,"high":high,"foot":foot})

## s 는 지금 하늘의 모습, sun 은 해가 있는 쪽, strong 은 맑은 낮에 견준 볕의 세기
func follow(s: Dictionary,sun: Vector3,strong: float) -> void:
	var power: float = clampf((strong-.45)*1.8,0.,1.)*s.beams*(1.-s.overcast)*(1.-s.moon)*smoothstep(.34,.52,sun.y)
	var color := Vector3.ZERO
	if power>.01:
		var tint: Color = s.sun.srgb_to_linear()
		color = Vector3(tint.r,tint.g,tint.b)*power
	for row in rows:
		row.beam.shine(color)
	if power<=.01 or sun.dot(last)>.99985:
		return
	last = sun
	for row in rows:
		var way: Vector3 = -sun*(row.high/sun.y)
		var at: Vector3 = row.at
		if row.foot:
			at -= way+(row.u+row.v)*.5
		row.beam.aim(at,row.u,row.v,way)
