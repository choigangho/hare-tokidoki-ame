extends "res://pixel/Clutter.gd"
## 골목 쪽 입구. 어느 집이 무엇인지는 동부 진행표(docs/world/east.csv)의 집별 기록과 앞면 자료(tools/terrain/data/shops.json)를 따르고,
## 자료가 말하지 않는 벽에는 큰길 가게의 뒷문을 낸다. 아직 열리지 않는다. 안을 지을 때 그 집 파일로 옮긴다.
##   뒷골목: N301·N306 단팥집과 뒷문, N315 유리 미닫이 검은 목조집, N328 침술원, N337 회벽집·다다미 가게·밥집  /  샛길 2: 藤江 문패 집과 주산 교실
##   샛길 1, 좁은 골목: 앞면 자료에 살림집(showa)과 살창집(machiya)

# 문 하나. w 쪽 벽, 가운데 z. step 은 디딤 높이
func door(title: String,w: float,z: float,step := .12) -> void:
	var s: Vector2 = town.extent(title)
	var turn := -w*PI*.5
	var x := off(w,.035)
	town.crate(title,"hu_post",Vector3(x,y+step,z),.05,turn)
	# 문틀은 벽보다 한 뼘 나와 그늘을 만든다
	for q: float in [-1.,1.]:
		town.crate("hu_post","hu_post",Vector3(off(w,.07),y,z+q*(s.x*.5+.05)),.14,turn,true,Vector2(.10,s.y+step+.08))
	town.crate("hu_post","hu_post",Vector3(off(w,.08),y+step+s.y,z),.16,turn,true,Vector2(s.x+.30,.11))
	town.crate("hu_conc","hu_conc",Vector3(off(w,.17),y,z),.34,turn,true,Vector2(s.x+.16,step))

# 벽에 붙인 작은 것(우편함, 문패, 초인종)
func pin(title: String,w: float,z: float,high: float,thick := .03) -> void:
	town.crate(title,"hu_post",Vector3(off(w,thick*.5+.004),y+high,z),thick,-w*PI*.5)

func lamp_at(w: float,z: float,high: float,power := .8) -> void:
	lanes.bar("hu_post",Vector3(off(w,0.),y+high+.36,z),Vector3(off(w,.20),y+high+.36,z),.03)
	town.loose("dr_lamp",Vector3(off(w,.20),y+high,z))
	town.lamp(Vector3(off(w,.45),y+high,z),"ffbe72",power,3.6)

func home(title: String,w: float,z: float,name_at: int,side := 1.) -> void:
	door(title,w,z)
	var e: float = z+side*(town.extent(title).x*.5+.28)
	pin("dr_name%d"%name_at,w,e,1.62)
	pin("dr_bell",w,e,1.36)
	pin("dr_post",w,e,.98,.16)
	lamp_at(w,e,2.02)

func noren(title: String,w: float,z: float,high: float) -> void:
	var s: Vector2 = town.extent(title)
	town.face(title,Vector3(off(w,.24),y+high,z-w*s.x*.5),Vector3(0,0,w),Vector3.DOWN,s)
	for q: float in [-.5,.5]:
		lanes.bar("hu_post",Vector3(off(w,0.),y+high-.02,z+q*s.x),Vector3(off(w,.25),y+high-.02,z+q*s.x),.03)

func board(n: int,w: float,z: float,high: float) -> void:
	pin("dr_board%d"%n,w,z,high,.05)

func fill() -> void:
	lane(27.,30.,0.)      # 샛길 1
	home("dr_slide",-1.,-7.0,1,-1.)
	home("dr_dark",1.,-8.95,2,1.)
	lane(45.4,48.5,0.)      # 샛길 2
	home("dr_slide",-1.,-8.95,0,1.)
	door("dr_wood",1.,-6.75)
	board(0,1.,-7.55,.75)
	lamp_at(1.,-6.1,2.05)
	lane(25.4,27.2,0.)      # 좁은 골목
	door("dr_bar",1.,6.65)
	noren("dr_noren_bar",1.,6.65,2.08)
	board(2,1.,5.95,1.0)
	lamp_at(1.,7.3,1.95,.9)
	door("dr_iron",-1.,8.6)
	lane(-20.6,-16.6,0.)      # 뒷골목
	door("dr_wood",-1.,8.7)
	door("dr_iron",1.,9.6)
	home("dr_wood",-1.,13.4,2,-1.)
	door("dr_slide",1.,15.35,.24)
	town.crate("hu_conc","hu_conc",Vector3(off(1.,.46),0,15.35),.30,PI*.5,true,Vector2(1.7,.12))
	block(1.,.62,14.45,16.25)
	noren("dr_noren_sweet",1.,15.35,2.28)
	lamp_at(1.,14.2,2.02,1.)
	lanes.lean_in()      # 뒷골목 아래쪽
	lane(lanes.INNER[0],lanes.INNER[1],-.80)
	home("dr_slide",-1.,21.5,1,1.)
	door("dr_glass",1.,22.9)
	lamp_at(1.,21.35,2.0,.7)
	door("dr_wood",1.,28.95)
	board(1,1.,29.75,.7)
	lamp_at(1.,28.3,2.02)
	home("dr_slide",-1.,30.4,2,1.)      # N337 회벽집
	door("dr_glass",1.,35.9,.06)      # N337 다다미 가게. 짜다 만 다다미를 기대어 두었다
	board(4,1.,34.0,.85)
	lamp_at(1.,37.6,2.0,.9)
	for i in 3:
		town.crate("dr_mat","dr_mat_edge",Vector3(off(1.,.10+.07*i),y,38.35+.07*i),.06,-PI*.5,true)
	block(1.,.35,37.9,38.9)
	door("dr_slide",-1.,36.4)      # N337 밥집
	noren("dr_noren_meal",-1.,36.4,2.2)
	board(3,-1.,35.0,.8)
	lamp_at(-1.,37.6,2.0,1.)
	home("dr_wood",1.,42.3,0,-1.)
	lanes.lean_out()
