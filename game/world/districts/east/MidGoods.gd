extends "res://world/districts/east/HighStreet.gd"
## 상점가 가운데(N277)의 물건. 철판구이집 앞 그림 입간판과 줄 기둥, 자료관 앞 안내판·궤짝·전단판·발판, 벽에서 내민 간판.
## 자리는 N277 카메라(278.6, 78.0, 눈높이 1.87 m)에서 본 방위와 발치 높이로 구했다. 모양은 tools/mesh/street_mid.py가 만든다.
## 자료관 쪽은 게임의 집이 사진보다 0.55 m 서쪽까지 넓어 그만큼 옮겼다. 글과 그림은 모두 지어냈다.
var feet := PackedVector3Array()
var gear := HareStreetProps.new()
var marks := HareMarks.new(277)

func build_mid(world: Dictionary,height: Callable) -> void:
	recall(height)
	add_child(gear)
	marks.name = "MidMarks"
	marks.ground = func(flat: Vector2) -> float: return crown(flat,height,known)+.015
	add_child(marks)
	for house: Dictionary in world.houses:
		if house.id=="B2501":
			face(house,4,3.24)
			eatery(height)
			archive(height)
			signs()
	var p := Vector2(281.89,-78.61)
	# 돌마다 높이가 달라 길의 물매를 따라 눕히고 가장 높은 돌 위로 띄운다.
	var fall := Vector2(level(p+Vector2(.5,0),height,{})-level(p-Vector2(.5,0),height,{}),level(p+Vector2(0,.5),height,{})-level(p-Vector2(0,.5),height,{}))
	var slant := Basis(Quaternion(Vector3.UP,Vector3(-fall.x,1.,-fall.y).normalized()))
	gear.put("mouth_lane_mark",Transform3D(slant*Basis(Vector3.UP,atan2(-ALONG.y,ALONG.x)),Vector3(p.x,level(p,height,known)+.024,p.y)))
	north(height)
	marks.rest(gear,.20,1.4,"foot",Color("0f0d0a"),["mouth_lane_mark"])
	gear.finish()
	marks.finish()
	remember()
	wall = Transform3D.IDENTITY

func ground(x: float,z: float,height: Callable) -> float:
	var p := wall*Vector3(x,0,z)
	return level(Vector2(p.x,p.z),height,{})+.014-wall.origin.y

## 벽 좌표 (x,z)의 바닥에 세운다. blocks 는 물건의 좌우로 걸음을 막을 자리, dirt 는 발치에 앉은 때의 폭과 깊이.
func set_down(key: String,x: float,z: float,turn: float,height: Callable,blocks: Array,dirt := Vector2.ZERO) -> void:
	var y := ground(x,z,height)
	gear.put(key,Transform3D(wall.basis*Basis(Vector3.UP,turn),wall*Vector3(x,y,z)))
	for d: float in blocks:
		feet.append(wall*Vector3(x+d*cos(turn),y,z-d*sin(turn)))
	if dirt!=Vector2.ZERO:
		marks.put("stain",wall*Vector3(x+.03,y,z-.03),Vector3.UP,dirt,.7,atan2(wall.basis.z.x,wall.basis.z.z)+turn,Color("1a1612"))

func eatery(height: Callable) -> void:
	set_down("mouth_poster_stand",13.15,1.20,-.06,height,[-.25,0.,.25],Vector2(.8,.5))
	set_down("mouth_rope_post",12.72,.86,.4,height,[0.],Vector2(.44,.42))
	set_down("mouth_rope_post",13.58,.82,-.3,height,[0.],Vector2(.44,.42))
	set_down("mouth_trough",12.52,.38,0.,height,[-.3,0.,.3],Vector2(1.15,.55))
	set_down("mouth_doormat",14.30,.52,0.,height,[])
	# 차림표 하나는 물건함 위에, 하나는 줄 기둥에 기대 세웠다.
	var y := ground(12.62,.38,height)
	var tilt := Basis(Vector3.UP,-.12)*Basis(Vector3.RIGHT,-.20)
	gear.put("mouth_menu_frame",Transform3D(wall.basis*tilt,wall*Vector3(12.66,y+.655,.40)))
	gear.put("mouth_menu_frame",Transform3D(wall.basis*Basis(Vector3.UP,-.35),wall*Vector3(13.60,y+1.06,.86)))

func archive(height: Callable) -> void:
	set_down("mouth_lamp_sign",15.55,.92,-.42,height,[-.2,.2],Vector2(.7,.7))
	set_down("mouth_tall_board",16.20,.62,-.42,height,[-.25,0.,.25],Vector2(.85,.55))
	set_down("mouth_book_cart",17.95,.58,-.05,height,[-.45,-.15,.15,.4],Vector2(1.1,.65))
	set_down("mouth_flyer_board",18.78,.46,.10,height,[-.25,0.,.25],Vector2(.8,.55))
	set_down("mouth_step",19.60,.42,0.,height,[-.3,0.,.3],Vector2(.9,.55))
	set_down("mouth_note_stand",19.17,.66,.12,height,[0.])
	gear.put("mouth_photo_wall",Transform3D(wall.basis,wall*Vector3(17.02,.62,.17)))
	gear.put("mouth_andon",Transform3D(wall.basis,wall*Vector3(15.70,2.86,.04)))

# 북쪽: 기둥에 묶은 우측통행 표지(N277 H000)와 셔터 앞 화분(H045). 사진의 화분은 꽃 없이 잎만 있다.
func north(height: Callable) -> void:
	# HighStreet.gd의 posts()가 세우는 북쪽 기둥 자리
	var post := Vector3(280.75,level(Vector2(280.75,-82.04),height,{}),-82.04)
	var out := Vector3(-ALONG.y,0,ALONG.x)
	gear.put("mouth_keep_right",Transform3D(Basis(Vector3.UP,atan2(out.x,out.z)-.30),post+Vector3.UP*2.58+out*.17-Vector3(ALONG.x,0,ALONG.y)*.20))
	for pot: Array in [["mouth_low_bush",284.30,-83.22,1.,-.38]]:
		var at := Vector2(pot[1],pot[2])
		var foot := Vector3(at.x,level(at,height,known)+.014,at.y)
		gear.put(pot[0],Transform3D(Basis(Vector3.UP,pot[4]).scaled(Vector3.ONE*float(pot[3])),foot))
		feet.append(foot)

func signs() -> void:
	gear.put("mouth_lamp_red",Transform3D(wall.basis,wall*Vector3(11.92,3.62,.10)))
	gear.put("mouth_lamp_bag",Transform3D(wall.basis.scaled(Vector3.ONE*.92),wall*Vector3(8.20,3.47,.10)))
	gear.put("mouth_lamp_fruit",Transform3D(wall.basis,wall*Vector3(5.00,2.88,.08)))
