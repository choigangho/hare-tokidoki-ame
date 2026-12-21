extends "res://world/buildings/Structure.gd"
## N288에서 목조집 계단 왼쪽으로 갈라지는 산쪽 계단.
## 상단 연결은 미확인. 지형에 맞춰 단수와 참의 높이를 추정했다.
const FOOT := Vector3(92.81,29.735,-72.14)
const RIGHT := Vector3(.9805807,0,-.1961161)
const UPHILL := Vector3(-.1961161,0,-.9805807)
const COUNT := 14
const RISE := .19
const RUN := .24
const LENGTH := COUNT*RUN
const TOP := COUNT*RISE
const AREA := Rect2(91.,-76.7,2.65,4.85)
const WHITE := "d7d6cb"
var finish: Callable

static func floor_at(at: Vector2) -> float:
	var d := Vector3(at.x,0,at.y)-FOOT
	var along := d.dot(UPHILL)
	if absf(d.dot(RIGHT))>.405 or along<0. or along>LENGTH+.78:
		return -INF
	return FOOT.y+RISE*mini(floori(along/RUN)+1,COUNT)

static func blocked(at: Vector2) -> bool:
	var d := Vector3(at.x,0,at.y)-FOOT
	var across := d.dot(RIGHT)
	var along := d.dot(UPHILL)
	if along<-.07 or along>LENGTH+1.:
		return false
	return (across>.405 and across<.90) or (across<-.405 and across>-.79) or (along>LENGTH+.78 and absf(across)<=.405)

func part_material(tint: String) -> Material:
	return finish.call(tint)

func build(material_for: Callable) -> void:
	finish = material_for
	transform = Transform3D(Basis(RIGHT,Vector3.UP,-UPHILL),FOOT)
	var tubes := {}
	for i in COUNT:
		var h := RISE*(i+1)
		var z := -RUN*(i+.5)
		piece(Vector3(0,h-.48,z),Vector3(1.08,.96,RUN+.002),"817e74")
		piece(Vector3(0,h-.026,z+.117),Vector3(1.07,.05,.018),"9d9586")
	piece(Vector3(0,TOP-.4,-LENGTH-.48),Vector3(1.29,.8,.96),"817e74")
	# 서쪽 낮은 턱과 동쪽 석축 사이의 흰 손잡이.
	var slope := Basis(Vector3.RIGHT,Vector3.UP,Vector3(0,-RISE/RUN,1))
	piece(Vector3(-.585,TOP*.5-.38,-LENGTH*.5),Vector3(.15,1.22,LENGTH),"938e80",slope)
	piece(Vector3(-.585,TOP+.066,-LENGTH-.48),Vector3(.15,.31,.96),"938e80")
	piece(Vector3(.697,1.155,-2.27),Vector3(.32,3.24,4.42),"ridge_stone")
	piece(Vector3(.715,3.275,-2.27),Vector3(.29,1.,4.42),"b5b2a4")
	piece(Vector3(.715,3.81,-2.27),Vector3(.395,.079,4.49),"444d4c")
	# 윗참의 담은 대문 높이까지 한 단 더 올린다.
	piece(Vector3(.715,4.108,-3.52),Vector3(.29,.676,1.92),"b5b2a4")
	piece(Vector3(.715,4.48,-3.52),Vector3(.395,.079,1.98),"444d4c")
	# 나무문 뒤로 이어지는 흰 담과 돌축대.
	piece(Vector3(-.939,1.27,-1.99),Vector3(.32,2.98,2.74),"ridge_stone")
	piece(Vector3(-.939,3.12,-1.99),Vector3(.18,.76,2.74),"b5b2a4")
	piece(Vector3(-.939,3.54,-1.99),Vector3(.256,.08,2.79),"444d4c")
	piece(Vector3(-.77,TOP+.79,-3.36),Vector3(.4,1.74,.09),"58483d")
	for t: float in [.16,1.6,3.04]:
		var h := .9+t*RISE/RUN
		tube(tubes,Vector3(.46,h-.47,-t),.018,.94,WHITE)
		tube(tubes,Vector3(.46,h-.68,-t),.035,.08,"817e74")
	tube(tubes,Vector3(.46,.90+TOP*.5,-LENGTH*.5),.023,Vector2(TOP,LENGTH).length(),WHITE,0.,-atan2(LENGTH,TOP))
	tube(tubes,Vector3(.46,.90+TOP,-LENGTH-.36),.023,.73,WHITE,0.,PI*.5)
	tube(tubes,Vector3(.46,.45+TOP,-LENGTH-.69),.018,.9,WHITE)
	# 석축 모서리의 빗물관과 고정 띠.
	tube(tubes,Vector3(.768,1.79,-.004),.034,3.58,"b4a595")
	for h: float in [.28,1.46,2.69,3.51]:
		tube(tubes,Vector3(.768,h,-.004),.04,.028,"66584c")
	# 참을 둘러싼 담과 안쪽 나무문.
	piece(Vector3(0,TOP+.78,-4.42),Vector3(1.72,1.96,.18),"b5b2a4")
	piece(Vector3(0,TOP+1.78,-4.42),Vector3(1.78,.08,.29),"444d4c")
	for i in 8:
		piece(Vector3(-.62,TOP+.82,-3.405-.122*i),Vector3(.066,1.62,.118),"685447" if i%3 else "58483d")
	for h: float in [.19,1.42]:
		piece(Vector3(-.57,TOP+h,-3.84),Vector3(.047,.082,.97),"493c31")
	piece(Vector3(-.526,TOP+.87,-4.14),Vector3(.04,.19,.038),"444d4c")
	finish_tubes(tubes)
	finish_parts()
