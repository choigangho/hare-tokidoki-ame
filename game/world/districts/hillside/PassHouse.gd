extends "res://world/buildings/RooftopHome.gd"
## LN126. B2074의 뒤로 물린 부엌과 길 쪽으로 튀어나온 미닫이문을 한 축대로 받친다.
const BASE := Vector3(255.81,38.35,-264.82)
const STONE := "8c8579"
const SILL := 1.617
const STEP := 1.908
var inverse := Transform3D.IDENTITY

func build(boards: Texture2D) -> void:
	timber = boards
	var along := Vector3(5.29,0,-.91).normalized()
	transform = Transform3D(Basis(along,Vector3.UP,along.cross(Vector3.UP)),BASE)
	inverse = transform.affine_inverse()
	# 흙단 위로 얇게 떠 있던 바닥을 아랫길보다 깊게 받친다.
	piece(Vector3(2.217,-.816,.956),Vector3(4.586,1.623,.177),"756d62")
	piece(Vector3(2.217,-.049,1.014),Vector3(4.602,.128,.149),STONE)
	piece(Vector3(4.507,-.585,1.253),Vector3(.195,1.16,.676),"716c61")
	piece(Vector3(5.655,-.51,1.493),Vector3(2.427,1.016,.237),STONE)
	piece(Vector3(2.165,-.204,1.264),Vector3(4.485,.446,.449),"756d62")
	piece(Vector3(2.165,.018,1.493),Vector3(4.498,.098,.098),STONE)
	piece(Vector3(2.165,.029,1.26),Vector3(4.457,.025,.391),"564836")
	# 비탈을 따라 기초 아랫단만 기울여 화단이 양 끝까지 흙에 닿게 한다.
	var grade := Basis(Vector3(1,.08,0),Vector3.UP,Vector3.BACK)
	for i in 5:
		var x := .377+.894*i
		piece(Vector3(x,-.701+.08*(x-2.165),1.264),Vector3(.89,.945,.426),"716c61",grade)
	trellis()
	repair_wall()
	# 골목 높이가 달라지는 쪽으로 넓어진 참과 한 장의 화강석 디딤.
	piece(Vector3(6.281,-.314,1.17),Vector3(2.76,.648,.894),"766b5e")
	for j in 4:
		for i in 12:
			var shade: String = ["a89986","978a79","a09381"][(i*3+i*j+j)%3]
			piece(Vector3(5.017+.229*i,.019,.844+.22*j),Vector3(.225,.018,.216),shade)
	piece(Vector3(6.665,-.383,(SILL+STEP)*.5),Vector3(1.232,.498,STEP-SILL+.002),STONE)
	piece(Vector3(6.665,-.142,1.762),Vector3(1.248,.037,.31),"a99f8c")
	for j in 3:
		piece(Vector3(6.665,-.123,1.885-j*.019),Vector3(1.164,.003,.008),FRAME)
	hood(6.654,2.347,2.421,.821,.665)
	for x: float in [5.82,7.553]:
		piece(Vector3(x,1.051,.769),Vector3(.065,2.07,.163),DARK)
	piece(Vector3(6.691,2.073,.764),Vector3(1.826,.094,.184),ASH)
	piece(Vector3(5.707,1.903,.785),Vector3(.145,.234,.174),FRAME)
	piece(Vector3(5.707,1.903,.875),Vector3(.122,.195,.086),"f0d7a5")
	for i in 3:
		piece(Vector3(5.707,1.84+i*.064,.92),Vector3(.13,.014,.016),FRAME)
	finish_parts()
	for child: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		child.visibility_range_end = 54.
		child.visibility_range_end_margin = 5.

# B2080 밑 옹벽이 꺾이며 흙이 드러나는 두 변을 덧댄다.
func repair_wall() -> void:
	var path := PackedVector3Array([Vector3(265.373,40.3,-264.849),
		Vector3(265.287,40.3,-266.59),Vector3(264.864,40.3,-267.568)])
	for i in range(1,path.size()):
		var a := inverse*path[i-1]
		var b := inverse*path[i]
		var along := b.direction_to(a)
		var out := along.cross(Vector3.UP)
		var axes := Basis(along,Vector3.UP,out)
		var length := a.distance_to(b)
		var center := a.lerp(b,.5)
		piece(center-Vector3.UP*1.05-out*.116,Vector3(length+.068,2.1,.3),"77736b",axes)
		piece(center-out*.11,Vector3(length+.058,.085,.34),STONE,axes)
		for j in 3:
			for k in 2:
				var at := center+along*(k-.5)*length*.54-Vector3.UP*(.293+.572*j)+out*.036
				piece(at,Vector3(.036,.036,.008),"514f49",axes)

func trellis() -> void:
	var vine := HareGlory.new()
	add_child(vine)
	vine.leaves.rng.seed = 2074
	for x: float in [.123,2.166,4.241]:
		span(Vector3(x,.011,1.3),Vector3(x,1.978,.902),.037,.039,ASH)
		span(Vector3(x,1.953,.918),Vector3(x,1.953,-.021),.038,.039,DARK)
	for i in 6:
		var h := .254+.332*i
		piece(Vector3(2.182,h,1.3-.202*h),Vector3(4.231,.022,.026),ASH)
	for i in 18:
		var x := .254+i*.225
		var base := Vector3(x,.039,1.304)
		span(base,Vector3(x,1.967,.914),.006,.006,"cab498")
		var height := 1.535+.347*cos(i*.88)-.748*exp(-pow((x-2.67)/.6,2))
		vine.climb(base,height,.202,i)
	vine.finish_vines()
	vine.finish_parts()

func floor_at(at: Vector2,ground: float) -> float:
	var p := inverse*Vector3(at.x,0,at.y)
	if p.x>-.12 and p.x<4.513 and p.z>.862 and p.z<1.666:
		return -INF
	if p.x>4.92 and p.x<7.635 and p.z>1.021 and p.z<SILL:
		return BASE.y+.028
	if absf(p.x-6.665)<.612 and p.z>=SILL and p.z<STEP:
		return BASE.y-.123
	return ground
