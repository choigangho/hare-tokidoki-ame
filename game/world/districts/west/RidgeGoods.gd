extends Node3D
## 고갯마루 비탈길(N027·N013)의 소품. 모양은 tools/mesh/street_ridge.py 가 만든다.
## 집·석축·바위 계단·바닥은 건물 쪽 파일이 맡고, 여기서는 붙이거나 세우는 물건만 놓는다. 바닥 물건의 높이는 걷는 바닥에서 잰다.
const RAIL := "3a302b"
const WHITE := "8f9290"
const PVC := "86857c"
const LANE := 34.6
## 문 앞 참, 담 위 화단 흙, 석축 앞 낮은 화단 흙의 높이
const GATE_FLOOR := 36.2
const BED_FLOOR := 36.32
const BED_TOP := 35.75
## 가로등 기둥과 노란 버팀줄의 발
const POLE := Vector2(220.9,-263.75)
const GUY := Vector2(218.97,-263.68)
## 길 남쪽 난간 두 줄. 사이로 아랫집에 내려가는 계단이 든다.
const WEST_RAIL := [Vector2(214.6,-258.7),Vector2(216.,-260.),Vector2(218.,-261.1),Vector2(219.55,-261.95),Vector2(220.7,-262.7)]
const EAST_RAIL := [Vector2(220.95,-262.1),Vector2(222.4,-262.7),Vector2(224.9,-263.4),Vector2(227.4,-264.3),Vector2(229.7,-265.05),Vector2(232.,-265.8)]
## LaneGoods 의 고갯길 아래 전봇대 꼭대기
const LOW_TOP := Vector3(242.4,40.6,-261.15)
var gear: HareStreetProps
var feet: Array[Vector3] = []
var floor_at: Callable

func build(height: Callable) -> void:
	floor_at = height
	gear = HareStreetProps.new()
	gear.name = "RidgeGear"
	add_child(gear)
	pole_and_bin()
	rail(WEST_RAIL)
	rail(EAST_RAIL)
	lids()
	tufts()
	rock_stair()
	stone_wall()
	flower_bed()
	gear.finish()

func turned(at: Vector3,yaw: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw),at)

# 걷는 바닥이 없는 자리는 길 높이로 본다.
func ground(at: Vector2) -> Vector3:
	var y: float = floor_at.call(at)
	return Vector3(at.x,y if is_finite(y) else LANE,at.y)

# 가로로 뻗은 물건을 바닥 기울기에 맞춰 눕힌다. x 가 way 쪽이다.
func laid(at: Vector2,way: Vector2) -> Transform3D:
	var side := Vector2(-way.y,way.x)
	var x := ground(at-way*.3).direction_to(ground(at+way*.3))
	var z := ground(at-side*.25).direction_to(ground(at+side*.25))
	var y := z.cross(x).normalized()
	return Transform3D(Basis(x,y,x.cross(y)),ground(at))

func sagging(a: Vector3,c: Vector3,sag: float,t: float) -> Vector3:
	return a.lerp(c,t)-Vector3.UP*4.*sag*t*(1.-t)

# 굵기가 다른 통신선을 끈으로 조인 다발
func bundle(a: Vector3,c: Vector3,sag: float) -> void:
	gear.wire(a,c,sag,.028)
	gear.wire(a+Vector3(.02,.03,.02),c+Vector3(.02,.03,.02),sag*1.03,.016)
	gear.wire(a+Vector3(-.02,-.03,0),c+Vector3(-.02,-.03,0),sag*.97,.020)
	var count := ceili(a.distance_to(c)/2.6)
	for i in range(1,count):
		var t := float(i)/count
		var p := sagging(a,c,sag,t)
		var half := (sagging(a,c,sag,t+.01)-p).normalized()*.02
		gear.pipe([p-half,p+half],.038,"232426",false,6)

func pole_and_bin() -> void:
	var foot := ground(POLE)
	feet.append(foot)
	# 등은 길 가운데 위로 뻗고 띠표는 길을 본다.
	gear.put("lane_pole_lamp",turned(foot,-.61))
	gear.put("cable_loop",turned(foot+Vector3(-.05,5.5,.05),2.1))
	var low := LOW_TOP
	gear.wire(foot+Vector3.UP*6.24,low,.55,.018)
	bundle(foot+Vector3.UP*5.55,low-Vector3.UP*.45,.7)
	# 노란 덮개를 씌운 버팀줄
	var peg := ground(GUY)
	feet.append(peg)
	var top := foot+Vector3.UP*5.35
	gear.wire(top,peg,0.,.012)
	gear.put("lane_guy_yellow",Transform3D(Basis(Quaternion(Vector3.UP,peg.direction_to(top))),peg))
	# 담에 등을 댄 빨간 쓰레기장
	var box := ground(Vector2(222.2,-264.43))
	gear.put("lane_bin_red",turned(box,.30))
	for x: float in [-.32,0.,.32]:
		feet.append(turned(box,.30)*Vector3(x,0,.05))

# 둥근 꼭지 기둥을 세우고 관 세 줄을 잇는다. 기둥은 곧게 서고 관만 비탈을 따른다.
func rail(line: Array) -> void:
	var posts: Array[Vector3] = []
	for at: Vector2 in line:
		posts.append(ground(at))
	for i in posts.size():
		var way := posts[maxi(i-1,0)].direction_to(posts[mini(i+1,posts.size()-1)])
		gear.put("lane_post_ball",turned(posts[i],atan2(-way.z,way.x)))
	for i in posts.size()-1:
		for h: float in [.28,.56,.84]:
			gear.pipe([posts[i]+Vector3.UP*h,posts[i+1]+Vector3.UP*h],.0215,RAIL,false,14)
		var count := ceili(posts[i].distance_to(posts[i+1])/.3)
		for k in count+1:
			feet.append(posts[i].lerp(posts[i+1],float(k)/count))

func lids() -> void:
	gear.put("lane_lid_ribbed",laid(Vector2(217.08,-261.78),Vector2(.93,-.37)))
	gear.put("lane_lid_ribbed",laid(Vector2(213.02,-257.72),Vector2(.67,-.74)))

# 바위 계단의 흰 세 줄 난간과 기와 문의 창살문
func rock_stair() -> void:
	var a := ground(Vector2(217.7,-262.9))
	var c := ground(Vector2(218.6,-265.2))
	var way := a.direction_to(c)
	var yaw := atan2(-way.z,way.x)
	var side := Basis(Vector3.UP,yaw).z*.032
	for p: Vector3 in [a,c]:
		gear.put("lane_post_white",turned(p,yaw))
	for h: float in [.38,.63,.88]:
		gear.pipe([a+Vector3.UP*h+side-way*.09,c+Vector3.UP*h+side+way*.05],.0225,WHITE,false,16)
	for k in 9:
		feet.append(a.lerp(c,k/8.))
	# 문짝 폭 1.72 m를 기둥 사이 1.35 m에 맞춘다.
	gear.put("lane_gate_lattice",turned(Vector3(219.2,GATE_FLOOR,-265.52),-.165).scaled_local(Vector3(.785,.833,1.)))
	# 계단 옆 낮은 담에서 나온 흰 배수관
	gear.pipe([Vector3(218.62,34.86,-263.75),Vector3(218.45,34.84,-263.5),Vector3(218.32,34.62,-263.35),Vector3(218.24,34.50,-263.25)],.045,PVC,false,16)

# 막돌 석축에 붙은 것. 나무 안내판, 녹슨 배수관, 화단에서 넘친 풀과 모서리의 큰 잎 덩굴
func stone_wall() -> void:
	gear.put("lane_sign_hand",turned(Vector3(210.7,35.45,-258.70),.48))
	gear.put("lane_drain_iron",turned(Vector3(206.25,35.55,-256.12),.77))
	for q: Array in [[209.05,-257.35,.50,1.],[207.35,-256.35,.60,.92]]:
		gear.put("lane_weed_spill",turned(Vector3(q[0],BED_TOP,q[1]),q[2]).scaled_local(Vector3(q[3],1.,.72)))
	gear.put("lane_dry_canes",turned(Vector3(210.45,BED_TOP,-258.18),.5).scaled_local(Vector3(1.,1.,.7)))
	gear.put("lane_fig_vine",turned(Vector3(214.75,37.55,-261.85),.55).scaled_local(Vector3.ONE*1.15))

# 기와 문 오른쪽 담 위의 화단
func flower_bed() -> void:
	for q: Array in [["school_camellia",219.55,-264.5,-.28,.62],["lane_bed_iris",220.45,-264.66,.26,1.25],["lane_bed_feather",221.5,-265.02,1.1,1.25],["lane_bed_iris",222.75,-265.32,2.9,1.05],["school_camellia",224.0,-265.8,.3,.72],["lane_bed_feather",225.45,-266.25,2.2,.85],["pot_camellia",226.4,-266.4,.3,1.2],["lane_bed_iris",227.5,-266.85,.3,1.05]]:
		gear.put(q[0],turned(Vector3(q[1],BED_FLOOR,q[2]),q[3]).scaled_local(Vector3.ONE*q[4]))

# 시멘트 틈과 담 밑의 풀
func tufts() -> void:
	for q: Array in [[211.3,-255.1,1.2],[211.1,-257.0,.8],[210.2,-256.2,1.05],[209.4,-255.3,.9],[218.6,-263.95,.55],[219.95,-264.0,.6],[221.05,-264.2,.7],[223.4,-264.95,.8],[225.9,-265.8,.65]]:
		gear.put("lane_tuft",turned(ground(Vector2(q[0],q[1])),q[0]*7.).scaled_local(Vector3.ONE*q[2]))
