extends "res://world/buildings/Shop.gd"
## B2515. 계단을 내려가며 보는 면이 +X, 가게 바깥이 +Z.
const BASE := Vector3(351.93,10.6309375,-172.87)
static var RIGHT := Vector3(2.8,0,8.69).normalized()
static var OUT := RIGHT.cross(Vector3.UP)
const GREEN := "305956"
const ENAMEL := "e7dfc4"
const RUST := "885538"
const METAL := "696a60"
var tubes := {}

static func location(u: float,d: float) -> Vector3:
	return BASE-RIGHT*u+OUT*d

func build() -> void:
	transform = Transform3D(Basis(RIGHT,Vector3.UP,OUT),BASE)
	load_type()
	# 오래된 가로 간판과 돌출시계의 벽 고정대.
	piece(Vector3(-2.62,3.45,.082),Vector3(3.51,.876,.103),GREEN)
	for h: float in [3.064,3.837]:
		piece(Vector3(-2.62,h,.136),Vector3(3.39,.018,.009),ENAMEL)
	for x: float in [-4.31,-.93]:
		piece(Vector3(x,3.45,.136),Vector3(.018,.79,.009),ENAMEL)
		for h: float in [3.12,3.78]:
			piece(Vector3(x,h,.145),Vector3(.034,.034,.016),METAL)
	letter("汐 見 時 計 店",Vector3(-2.62,3.538,.149),.389,ENAMEL,0,51.)
	letter("腕時計　修理・電池交換",Vector3(-2.62,3.195,.15),.099,ENAMEL,0,23.)
	var center := Vector3(-.456,3.43,.77)
	piece(Vector3(-.456,3.43,.096),Vector3(.218,1.136,.099),METAL)
	for h: float in [3.005,3.855]:
		piece(Vector3(-.456,h,.475),Vector3(.078,.065,.748),GREEN)
		span(Vector3(-.456,h-.16,.118),Vector3(-.456,h,.385),.038,.039,METAL)
	tube(tubes,center,.414,.204,GREEN,PI/2)
	for side: float in [-1.,1.]:
		dial(center,side)
	# 기둥 옆 유리문 위 작은 차양과 등, 우편 투입구.
	piece(Vector3(-.55,2.27,.314),Vector3(1.07,.063,.641),GREEN,Basis(Vector3.RIGHT,.154))
	piece(Vector3(-.55,2.185,.63),Vector3(1.09,.078,.058),METAL)
	for x: float in [-1.,-.099]:
		span(Vector3(x,2.,.059),Vector3(x,2.21,.495),.022,.029,METAL)
	piece(Vector3(-.55,2.16,.15),Vector3(.36,.095,.156),METAL)
	piece(Vector3(-.55,2.127,.195),Vector3(.298,.064,.11),ENAMEL)
	piece(Vector3(-.56,.12,.102),Vector3(.775,.036,.134),METAL)
	piece(Vector3(-.548,1.16,.085),Vector3(.365,.164,.032),RUST)
	letter("本日休業",Vector3(-.548,1.16,.107),.068,PAPER,0,9.)
	for s: float in [-1.,1.]:
		span(Vector3(-.55,1.381,.083),Vector3(-.55+s*.145,1.228,.083),.007,.007,INK)
	# 셔터 왼쪽에 놓아 쪽문과 계단 입구는 비운다.
	var flowers := preload("res://world/nature/Glory.gd").new()
	add_child(flowers)
	flowers.leaves.rng.seed = 2515
	for i in range(2):
		var pot := Vector3(-2.47,0,.294+.348*i)
		var h := .298-.082*i
		tube(tubes,pot+Vector3.UP*h*.5,.145,h,RUST if i==0 else ENAMEL)
		tube(tubes,pot+Vector3.UP*h,.161,.054,RUST if i==0 else ENAMEL)
		tube(tubes,pot+Vector3.UP*(h+.03),.136,.008,INK)
		var stem := pot+Vector3.UP*(h+.03)
		var length_m := 1.36-i*.67
		flowers.piece(stem+Vector3.UP*length_m*.5,Vector3(.012,length_m,.012),METAL)
		flowers.climb(stem,length_m,.012,i+3)
		flowers.bloom(stem+Vector3(.08,length_m*.72,.09),Vector3(.35,.15,1).normalized(),i+3)
	flowers.finish_vines()
	flowers.finish_parts()
	finish_tubes(tubes,40)
	finish_parts()

func dial(center: Vector3,side: float) -> void:
	# 학교 시계와 같은 오후 3시 42분. 양면 모두 보는 쪽에서 시계방향으로 읽는다.
	var facing := Basis(Vector3.UP,side*PI/2.)
	var normal := facing.z
	tube(tubes,center+normal*.106,.382,.017,METAL,PI/2)
	tube(tubes,center+normal*.118,.359,.015,ENAMEL,PI/2)
	for i in range(60):
		var frame := facing*Basis(Vector3.BACK,-i*TAU/60.)
		var major := i%5==0
		piece(center+normal*.13+frame.y*(.302 if major else .327),
				Vector3(.022 if major else .008,.079 if major else .029,.009),INK,frame)
	for i in range(2):
		var frame := facing*Basis(Vector3.BACK,-TAU*(3.7/12. if i==0 else .7))
		var length_m := .205 if i==0 else .283
		piece(center+normal*(.145+i*.014)+frame.y*(length_m*.5-.026),
				Vector3(.032-i*.012,length_m+.052,.011),INK,frame)
	tube(tubes,center+normal*.172,.032,.028,RUST,PI/2)
