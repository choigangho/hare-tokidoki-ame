extends "res://world/buildings/Shop.gd"
## 산책로를 내려오는 세 단 동쪽. 보도 바깥쪽에 작은 대합소를 두고 차도 쪽을 비운다.
const BASE := Vector3(177.54,2.97,-30.43)
const ALONG := Vector3(.6694,0,-.7429)
const FACE := Vector3(.7429,0,.6694)
const REST := BASE+Vector3.UP*1.21-FACE*.314
const VIEW := REST+FACE*5.-ALONG*13.+Vector3.UP*.48
const SIGN := Vector3(-2.85,0,.49)
const STEEL := "405f5a"
const CAP := "779189"
const BOARD := "976945"

# 색만 칠하던 부재에 줄 결(world/buildings/PartGrain.gd)
const GRAINS := {"painted":["405f5a","779189"],
	"cement":["a69e8e"]}

static func local(at: Vector2) -> Vector2:
	var d := Vector3(at.x,0,at.y)-BASE
	return Vector2(d.dot(ALONG),d.dot(FACE))

static func by_seat(eye: Vector3) -> bool:
	var d := local(Vector2(eye.x,eye.z))
	return absf(d.x)<.96 and d.y>.1 and d.y<1.11 and absf(eye.y-4.53)<.25

static func blocked(at: Vector2) -> bool:
	var d := local(at)
	if d.distance_squared_to(Vector2(SIGN.x,SIGN.z))<.36*.36:
		return true
	if absf(d.x)<2.17 and absf(d.y+.69)<.32:
		return true
	if absf(d.x)<1.08 and absf(d.y+.36)<.44:
		return true
	return absf(absf(d.x)-1.87)<.25 and absf(d.y+.16)<.81

func part_material(tint: String) -> Material:
	var grained := HarePartGrain.pick(GRAINS,tint)
	if grained:
		return grained
	if tint==BOARD:
		return joinery(BOARD)
	return super.part_material(tint)

func build(wood: Texture2D) -> void:
	timber = wood
	load_type()
	transform = Transform3D(Basis(ALONG,Vector3.UP,FACE).orthonormalized(),BASE)
	piece(Vector3(0,-.067,0),Vector3(4.15,.181,1.74),"a69e8e")
	for side: float in [-1.,1.]:
		for z: float in [-.695,.38]:
			piece(Vector3(side*1.87,1.177,z),Vector3(.079,2.34,.079),STEEL)
			piece(Vector3(side*1.87,.102,z),Vector3(.162,.168,.164),"878775")
		for j in 7:
			piece(Vector3(side*1.87,.27+j*.153,-.157),Vector3(.041,.132,1.07),BOARD)
		span(Vector3(side*1.87,1.75,.38),Vector3(side*1.87,2.26,.89),.049,.051,STEEL)
		piece(Vector3(0,2.273,side*.89),Vector3(4.43,.113,.093),STEEL)
	# 짧게 휜 아연판 지붕. 양끝 단면에도 같은 곡률로 테두리를 두른다.
	for j in 12:
		var a := (j-6)*.16
		var b := a+.16
		var y1 := 2.55-.246*a*a
		var y2 := 2.55-.246*b*b
		var frame := Basis(Vector3.RIGHT,atan2(y1-y2,b-a))
		piece(Vector3(0,(y1+y2)*.5,a+.08),Vector3(4.47,.058,Vector2(.16,y2-y1).length()+.012),CAP,frame)
		for x: float in [-2.22,-1.87,0.,1.87,2.22]:
			piece(Vector3(x,(y1+y2)*.5-.036,a+.08),Vector3(.044,.091,.173),STEEL,frame)
	for j in 7:
		piece(Vector3(0,.205+j*.161,-.697),Vector3(3.68,.146,.047),BOARD)
	for h: float in [1.29,2.18]:
		piece(Vector3(0,h,-.697),Vector3(3.71,.052,.051),STEEL)
	for i in 11:
		piece(Vector3((i-5)*.323,1.73,-.697),Vector3(.025,.88,.026),STEEL)
	var seat := preload("res://world/railway/TrainSeat.gd").new()
	add_child(seat)
	seat.build()
	seat.transform = Transform3D(Basis.IDENTITY,Vector3(0,.024,-.36))
	piece(Vector3(0,2.17,.916),Vector3(2.06,.289,.052),STEEL)
	letter("駅南口　　海岸通り",Vector3(0,2.17,.948),.168,PAPER,0.,38.)
	var marker := preload("res://world/roads/BusMarker.gd").new()
	add_child(marker)
	marker.build(SIGN,"駅南口","海岸線",typeface)
	finish_parts()
