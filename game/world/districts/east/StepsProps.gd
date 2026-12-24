extends Node3D
## 학교 앞 큰 계단 발치의 소품. N179·N189 사진에서 자리를 재고 모양은 tools/mesh/street_school.py가 만든다.
## 사진 두 장은 찍은 해가 달라 가로등·표지(N179)와 전봇대(N189)가 따로 보이지만 게임에는 둘 다 세운다.
## 지도와 안내 글, 돌기둥 이름, 나무 안내판 글, 타일 그림, 표지 시간, 전봇대 번호는 지어낸 것이다.
const PowerLine := preload("res://world/districts/school/SchoolLine.gd")
# 석축 위 소나무 사이에 선 변압기 전봇대
const UPPER_POLE := Vector3(238.55,15.3,-138.1)
# 타일 길 옆 갈색 집의 북쪽 모서리와 앞면 방향(TilePath.gd와 같다)
const HOUSE_NW := Vector3(243.2,0,-150.4)
const HOUSE_S := Vector3(.1577,0,.9875)
var level_of: Callable
var gear: HareStreetProps
var feet: Array[Vector3] = []

func build(height: Callable) -> void:
	level_of = height
	gear = HareStreetProps.new()
	gear.name = "StepsGear"
	add_child(gear)
	board_corner()
	road_side()
	poles()
	cycles()
	pines()
	gear.finish()

func ground(x: float,z: float,fallback: float) -> Vector3:
	var y: float = level_of.call(Vector2(x,z))
	return Vector3(x,y if is_finite(y) else fallback,z)

func stand(key: String,at: Vector3,yaw: float,tint := "ffffff") -> Transform3D:
	var place := Transform3D(Basis(Vector3.UP,yaw),at)
	gear.put(key,place,tint)
	return place

# 석축 모서리의 마을 지도판, 공중전화, 블록 화단과 돌기둥
func board_corner() -> void:
	var foot := ground(240.3,-134.3,11.5)
	var board := stand("board_map",Vector3(239.72,foot.y,-134.92),.5)
	for x: float in [-.93,-.31,.31,.93]:
		feet.append(board*Vector3(x,0,0))
	var phone := ground(239.66,-134.14,11.5)
	stand("phone_box",phone,.5)
	feet.append(phone)
	var post := ground(239.32,-133.70,11.5)
	stand("post_route",post,.5)
	feet.append(post)
	var bed := stand("bed_block",ground(240.75,-136.2,11.6)*Vector3(1,1,0)+Vector3(-.66,0,-136.45),1.29)
	for x: float in [-.5,0.,.5]:
		feet.append(bed*Vector3(x,0,.45))
	var mural := Transform3D(Basis(Vector3.UP,-.03)*Basis(Vector3.RIGHT,-.05),Vector3(236.4,12.95,-134.60))
	gear.put("tile_mural",mural)

# 계단 왼쪽 아래의 붉은 가로등과 찻길 쪽 표지
func road_side() -> void:
	var lamp := ground(239.55,-129.60,11.2)
	stand("lamp_hook",lamp,-1.25)
	feet.append(lamp)
	var sign_foot := ground(237.75,-129.32,11.1)
	stand("sign_time",sign_foot,1.15)
	feet.append(sign_foot)
	var slats := ground(236.7,-129.36,11.15)
	stand("board_slats",slats,1.0)
	feet.append(slats)
	var guide := ground(235.6,-126.35,11.2)
	stand("post_guide",guide,0.)
	feet.append(guide)
	lid("manhole",236.0,-128.45,.4)
	lid("manhole_plain",236.75,-127.35,.1)

# 맨홀 뚜껑을 길의 기울기에 맞춰 눕힌다. 울퉁불퉁한 곳에서도 테두리가 묻히지 않게 가장 높은 쪽에 맞춘다.
func lid(key: String,x: float,z: float,yaw: float) -> void:
	const R := .33
	var mid := ground(x,z,11.15)
	var e := ground(x+R,z,mid.y)
	var w := ground(x-R,z,mid.y)
	var s := ground(x,z+R,mid.y)
	var n := ground(x,z-R,mid.y)
	var up := (s-n).cross(e-w).normalized()
	var high := maxf(mid.y,maxf((e.y+w.y)*.5,(s.y+n.y)*.5))
	var turn := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,yaw)
	gear.put(key,Transform3D(turn,Vector3(x,high+.006,z)))

# 길가의 가는 전봇대는 SchoolLine.gd의 전선이 끝나는 기둥이다. 버팀 기둥으로 밀고 석축 위 전봇대로 전선을 넘긴다.
func poles() -> void:
	var steel := PowerLine.steel_post()
	gear.put("pole_round",steel)
	var foot := ground(234.9,-129.22,11.3)
	var axis := foot.direction_to(steel*Vector3(0,5.6,0))
	var side := axis.cross(Vector3.BACK).normalized()
	gear.put("pole_brace",Transform3D(Basis(side,axis,side.cross(axis)),foot))
	feet.append(foot)
	var upper := Transform3D(Basis(Vector3.UP,.05),UPPER_POLE)
	gear.put("pole",upper)
	gear.put("pole_trans",upper)
	for i in 3:
		gear.wire(upper*Vector3([.32,-.32,-.56][i],8.74,.21),steel*PowerLine.STEEL_PINS[i],.16+.03*i,.018)
	var last := PackedVector3Array()
	for i in 3:
		var from := steel*Vector3(.19,[6.95,6.60,6.10][i],0)
		var to := upper*Vector3(.22,[6.15,5.78,5.30][i],0)
		gear.wire(from,to,.22+.09*i,[.026,.036,.022][i])
		last.append(from)
		last.append(to)
	# 통신선 이음함은 전봇대 바로 옆에 매달린다.
	var t := .13
	var way := last[0].direction_to(last[1])
	var out := way.cross(Vector3.UP).normalized()
	gear.put("cable_joint",Transform3D(Basis(way,out.cross(way),out),last[0].lerp(last[1],t)-Vector3.UP*4.*.22*t*(1.-t)))

# 돌계단 위 대지에서 층층이 다듬은 소나무. 끝의 두 그루는 계단 왼쪽 길가 석축 위에 있다. 대지는 갓돌보다 2 m쯤 낮아 길에서는 구름 같은 잎과 줄기 윗부분만 보인다.
const PINES := [["",Vector3(236.6,15.95,-139.7),.5,1.28],["_low",Vector3(234.6,15.3,-137.1),2.3,1.52],["",Vector3(238.0,15.6,-136.95),4.4,1.3],["",Vector3(239.0,15.6,-141.9),3.5,1.22],["_low",Vector3(231.4,14.6,-137.5),1.2,1.45],
	["",Vector3(230.55,14.05,-131.55),2.9,.86],["_low",Vector3(228.6,14.15,-131.75),.3,.95]]

func pines() -> void:
	for item: Array in PINES:
		var size: float = item[3]
		gear.put("school_garden_pine"+item[0],Transform3D(Basis(Vector3.UP,item[2]).scaled(Vector3(size,size*1.07,size)),item[1]))
		feet.append(item[1])

# 갈색 집 기단 앞과 석축 모서리에 줄지어 세운 자전거
func cycles() -> void:
	var tints := ["4f7f86","2f3438","b5bcc0","345a86","8a3a36","5b6b4a"]
	var house := Transform3D(Basis(HOUSE_S,Vector3.UP,HOUSE_S.cross(Vector3.UP)),HOUSE_NW)
	var angle := Vector3.RIGHT.signed_angle_to(HOUSE_S,Vector3.UP)
	for i in 6:
		var p := house*Vector3(9.5+i*.52,0,.92)
		var foot := ground(p.x,p.z,12.8)
		stand("school_bike_child" if i==2 else "bike_city" if i%3 else "bike_sport",foot+Vector3.UP*.03,angle+.62+.05*sin(i*3.1),tints[i])
		feet.append(foot)
	for i in 2:
		var foot := ground(242.75-.05*i,-153.4-i*.75,14.7)
		stand("bike_city",foot+Vector3.UP*.03,1.25,["c9ccca","3f5f8a"][i])
		feet.append(foot)
