extends Node3D
## 타일 길 옆 골목의 소품. N138·N139·N132·N128 사진에서 자리를 재고 모양은 tools/mesh/street_back.py가 만든다.
## 두 집의 좌표는 AlleyRow.gd와 같다. x는 서쪽, z는 골목 쪽이다.
## 자전거 자리는 사진보다 얕아 두 대를 비스듬히 겹쳐 세웠고, 노란 차 뒤쪽은 추정이다.
const ROW_AT := Vector3(285.5,0,-165.6)
const ROW_X := Vector3(-.9581,0,.2864)
const WEST_AT := Vector3(253.7,0,-154.9)
const WEST_X := Vector3(-.9294,0,.3688)
var level_of: Callable
var gear: HareStreetProps
var marks: HareMarks
var feet: Array[Vector3] = []

func build(height: Callable) -> void:
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "AlleySideGear"
	add_child(gear)
	marks = HareMarks.new(139)
	marks.name = "AlleySideMarks"
	marks.ground = height
	add_child(marks)
	cream_house(facade(WEST_AT,WEST_X))
	bike_nook(facade(ROW_AT,ROW_X))
	school_edge()
	gear.finish()
	marks.finish()

func facade(at: Vector3,along: Vector3) -> Transform3D:
	var axis := along.normalized()
	return Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),at)

func hang(house: Transform3D,key: String,at: Vector3,yaw := 0.,tint := "ffffff") -> Transform3D:
	var place := house*Transform3D(Basis(Vector3.UP,yaw),at)
	gear.put(key,place,tint)
	return place

# 크림색 집과 그 옆 흰 벽 집(N139·N138)
func cream_house(house: Transform3D) -> void:
	var out := house.basis.z
	# 뒷바퀴 쪽 바닥이 11 cm 낮아 뒤로 기운다.
	var scooter := house*Transform3D(Basis(Vector3.UP,PI+.06)*Basis(Vector3.BACK,.098),Vector3(.96,15.69,.44))
	gear.put("school_moto_cover",scooter)
	for x: float in [-.6,0.,.55]:
		feet.append(scooter*Vector3(x,0,0))
	var pot := house*Transform3D(Basis(Vector3.UP,.4).scaled(Vector3.ONE*1.2),Vector3(-.16,15.985,.64))
	gear.put("school_palm_pot",pot)
	feet.append(pot.origin)
	hang(house,"school_wall_bills",Vector3(8.83,16.16,.212))
	hang(house,"school_drain_cream",Vector3(3.30,15.36,.13))
	hang(house,"school_outlet",Vector3(3.64,17.72,.13))
	hang(house,"school_gas_set",Vector3(6.50,15.56,.13))
	hang(house,"school_vent_elbow",Vector3(8.05,15.72,.03))
	hang(house,"school_chimney",Vector3(11.12,17.0,.30))
	marks.put("rust",house*Vector3(6.70,15.42,.13),out,Vector2(.16,.5),.8)
	marks.put("drip",house*Vector3(8.05,15.62,.03),out,Vector2(.3,.7),1.)
	marks.put("rust",house*Vector3(5.20,15.75,.13),out,Vector2(.14,.45),.6)
	lid("school_lid_square",house*Vector3(1.75,0,1.12),atan2(house.basis.z.x,house.basis.z.z))

# 바닥의 기울기에 맞춰 눕힌다.
func lid(key: String,at: Vector3,yaw: float) -> void:
	const R := .2
	var y := func(x: float,z: float) -> float:
		var h: float = level_of.call(Vector2(x,z))
		return h if is_finite(h) else at.y
	var east: float = y.call(at.x+R,at.z)
	var west: float = y.call(at.x-R,at.z)
	var south: float = y.call(at.x,at.z+R)
	var north: float = y.call(at.x,at.z-R)
	var up := Vector3(0,south-north,2*R).cross(Vector3(2*R,east-west,0)).normalized()
	var mid := maxf(y.call(at.x,at.z),maxf((east+west)*.5,(south+north)*.5))
	gear.put(key,Transform3D(Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,yaw),Vector3(at.x,mid+.004,at.z)))

# 갈색 집 동쪽의 비가림 밑(N132·N128). 지붕 앞쪽이 처지므로 y 19.3 아래에 둔다.
func bike_nook(house: Transform3D) -> void:
	const FLOOR := 17.52
	const DECK := FLOOR+.055
	hang(house,"school_slats",Vector3(27.88,FLOOR,-.23))
	var screen := hang(house,"school_tin_screen",Vector3(26.42,17.40,-.14),PI*.5)
	feet.append(screen.origin)
	hang(house,"school_tin_back",Vector3(26.72,FLOOR,-.655))
	hang(house,"school_rag_rope",Vector3(26.62,19.22,-.57))
	hang(house,"school_boards",Vector3(26.58,FLOOR,-.25),.12)
	# 짙은 골판은 뒤로도 옆으로도 기울었다.
	gear.put("school_tin_lean",house*Transform3D(Basis(Vector3.BACK,-.15)*Basis(Vector3.UP,.04)*Basis(Vector3.RIGHT,.075),Vector3(26.76,FLOOR,-.12)).scaled_local(Vector3(1,.86,1)))
	hang(house,"school_ride_toy",Vector3(26.99,FLOOR+.012,.08),.06)
	gear.put("school_umbrella",house*Transform3D(Basis(Vector3.BACK,.22)*Basis(Vector3.RIGHT,-.20),Vector3(26.62,FLOOR,-.02)))
	hang(house,"school_bike_tarp",Vector3(27.98,DECK,-.44),PI-.06,"c2920f")
	hang(house,"bike_city",Vector3(27.92,DECK,-.13),PI-.04,"7c1022")
	hang(house,"school_blue_sack",Vector3(28.10,DECK,-.27),.2)
	hang(house,"school_pail",Vector3(28.46,DECK,.11),.7)
	hang(house,"school_old_tools",Vector3(28.72,FLOOR,-.44),-.1)
	hang(house,"school_water_pipe",Vector3(28.10,18.25,-.66))

# 학교 담 위 철망 안쪽에 늘어놓은 화분(N128 h000)
func school_edge() -> void:
	gear.put("school_ledge_pots",Transform3D(Basis(Vector3.UP,.303),Vector3(259.62,19.617,-160.97)))
