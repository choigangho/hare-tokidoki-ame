extends "res://world/districts/east/BackLane.gd"
## 뒷골목 남쪽 절반(N310·N315). 벽 위 칸 자리는 N315에서 본 방위와 집터 모서리를 맞춰 읽었다.
## 높이는 눈높이 2.0 m로 잰 추정값이다. 지도 집터는 그대로 두고 앞면만 새로 두른다.
const FLOOR := 2.62
const WOOD := "wood"
const RIB := "rib"
const PLASTERED := "plastered"
const FRAME := "2e2420"
const GLASS := "a39f8f"
const TILES := "4b5254"
const RAIL := "73868e"
const SHUT := "0#8d9294"
const LEAF := "3f9a45"

func source(skin: String) -> Array:
	match skin:
		WOOD:
			return ["p_siding_wood",2.0,"54443b"]
		RIB:
			return ["p_spandrel",1.1,"b3a891"]
		PLASTERED:
			return ["p_mortar_old",2.6,"cfcdc4"]
	return super.source(skin)

func build(world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	for house: Dictionary in world.houses:
		if house.id=="B2567":
			dark_house(house,height)
		elif house.id=="B2560":
			shutters(house)
	skins()

# --- 동쪽: 발코니가 달린 검은 목조집 ------------------------------------

func dark_house(house: Dictionary,height: Callable) -> void:
	var w := face(house,1,FLOOR)
	const TOP := 6.20
	clad(-.05,2.60,-.35,2.15,FACE,PLASTERED)
	clad(2.60,w+.05,-.35,2.15,FACE,WOOD)
	clad(-.05,w+.05,2.15,TOP,FACE,WOOD)
	# 북쪽 옆벽. 갈색 골함석집과의 틈으로 보인다.
	quad([Vector3(-.14,-.35,-3.2),Vector3(-.14,-.35,FACE),Vector3(-.14,TOP,FACE),Vector3(-.14,TOP,-3.2)],[Vector2(0,.35),Vector2(3.33,.35),Vector2(3.33,-TOP),Vector2(0,-TOP)],WOOD)
	quad([Vector3(w+.14,-.35,FACE),Vector3(w+.14,-.35,-1.),Vector3(w+.14,TOP,-1.),Vector3(w+.14,TOP,FACE)],[Vector2(0,.35),Vector2(1.13,.35),Vector2(1.13,-TOP),Vector2(0,-TOP)],WOOD)
	b(w+.09,(TOP-.35)*.5,.13,.12,TOP+.35,.10,FRAME)
	b(-.09,(TOP-.35)*.5,.13,.12,TOP+.35,.10,FRAME)
	for x: float in [-.02,1.36,3.55,5.6,w+.02]:
		b(x,4.35,.16,.09,3.7,.05,FRAME)
	b(w*.5,TOP-.03,.18,w+.16,.12,.16,FRAME)
	# 콘크리트 턱
	b(w*.5,-.16,.30,w,.42,.30,"77776f")
	# 종이를 바른 유리 미닫이. 문살 간격은 사진 방위로 읽었다.
	var posts := [2.60,3.08,3.58,4.26,4.94,5.65]
	b(4.12,1.94,.19,3.16,.10,.14,FRAME)
	b(4.12,.07,.19,3.16,.10,.16,FRAME)
	for i in posts.size():
		b(posts[i],.98,.19,.13 if i==3 else .07,1.90,.10,FRAME)
	for i in posts.size()-1:
		var mid: float = (posts[i]+posts[i+1])*.5
		var wide: float = posts[i+1]-posts[i]-.07
		b(mid,1.24,.155,wide,1.34,.02,GLASS)
		b(mid,.32,.165,wide,.42,.03,"3b2c26")
		b(mid,.55,.18,wide,.05,.05,FRAME)
	# 쪽문과 벽보, 계량기 둘
	b(6.10,.98,.17,.84,1.90,.05,"3a2d28")
	b(6.10,.98,.20,.70,1.74,.02,"46362f")
	b(6.42,1.02,.23,.04,.16,.05,"9a968a")
	b(6.02,1.52,.215,.30,.42,.008,"c9c3a8")
	b(6.02,1.60,.22,.22,.12,.008,"6e8f86")
	for item: Array in [[6.78,1.86],[6.80,1.36]]:
		b(item[0],item[1],.23,.24,.32,.17,"a49f90")
		b(item[0],item[1]+.03,.32,.14,.13,.012,"4d5554")
	pipe([Vector3(6.80,2.05,.18),Vector3(6.80,.05,.18)],.02,PVC)
	# 껍질이 남은 통나무 기둥
	for k in 5:
		rod(Vector3(7.20+.012*(k%2),k*.40,.34),Vector3(7.20+.012*((k+1)%2),k*.40+.42,.34),.098+.008*(k%3),"58443a")
	# 흰 벽의 낡은 간판 조각과 등
	b(2.02,1.66,.24,.50,.22,.05,"4a3b33")
	b(2.02,1.66,.27,.42,.15,.012,"c4bda9")
	hood(1.62,1.96,FACE,.20)
	pent(w)
	balcony(w)
	eave(w)
	# 담 밑 실외기, 빈 진열 선반, 화분과 수레바퀴
	outdoor(1.02,stand(1.02,.62,height)+.05,.62,.80,.60)
	shelf(1.86,height)
	planter(4.72,height)
	bundle(.2,w,2.30,.17)
	pipe([Vector3(.10,TOP-.1,.20),Vector3(.10,.05,.20)],.042,"6d675d")
	close("LaneDark_")

# 1층 위 좁은 기와 처마
func pent(w: float) -> void:
	const BACK := 2.28
	const EDGE := 2.02
	const OUT := .66
	var from := -.04
	var to := w+.02
	piece(wall*Vector3((from+to)*.5,(BACK+EDGE)*.5-.05,(FACE+OUT)*.5),Vector3(to-from,.045,OUT-FACE+.06),FRAME,wall.basis*Basis(Vector3.RIGHT,atan((BACK-EDGE)/(OUT-FACE))))
	var count := roundi((to-from)/.21)
	for i in count:
		var x := lerpf(from,to,(i+.5)/count)
		# 기와 한 줄은 볼록한 등과 낮은 골로 나뉜다.
		rod(Vector3(x,BACK+.02,FACE),Vector3(x,EDGE+.02,OUT),.046,TILES)
		piece(wall*Vector3(x+.105,(BACK+EDGE)*.5-.012,(FACE+OUT)*.5),Vector3(.13,.035,OUT-FACE+.04),"41484a",wall.basis*Basis(Vector3.RIGHT,atan((BACK-EDGE)/(OUT-FACE))))
		rod(Vector3(x,EDGE+.02,OUT-.01),Vector3(x,EDGE+.013,OUT+.02),.050,"555c5d")
	b((from+to)*.5,BACK+.06,FACE+.05,to-from,.09,.12,TILES)

# 하늘색 쇠난간. 살 몇 개는 사진처럼 휘어 있다.
func balcony(w: float) -> void:
	const LOW := 2.38
	const HIGH := 3.20
	const OUT := .62
	const FROM := 1.40
	b((FROM+w)*.5,LOW-.05,(FACE+OUT)*.5,w-FROM,.05,OUT-FACE,"4a4f4d")
	for y: float in [LOW,HIGH]:
		b((FROM+w)*.5,y,OUT,w-FROM+.05,.06,.05,RAIL)
		for x: float in [FROM,w]:
			b(x,y,(FACE+OUT)*.5,.05,.05,OUT-FACE,RAIL)
	var count := roundi((w-FROM)/.145)
	for i in count+1:
		var x := lerpf(FROM,w,float(i)/count)
		if i%11==0:
			b(x,(LOW+HIGH)*.5,OUT,.055,HIGH-LOW,.055,RAIL)
		elif i in [18,19,21,30]:
			var bow := .045 if i%2 else -.05
			pipe([Vector3(x,LOW,OUT),Vector3(x+bow,(LOW+HIGH)*.5-.1,OUT),Vector3(x+bow*.4,(LOW+HIGH)*.5+.2,OUT),Vector3(x,HIGH-.02,OUT)],.010,RAIL)
		else:
			b(x,(LOW+HIGH)*.5,OUT,.018,HIGH-LOW,.018,RAIL)
	for k in 3:
		b(FROM,(LOW+HIGH)*.5,FACE+.10+k*.13,.018,HIGH-LOW,.018,RAIL)
	# 안쪽 덧문과 미닫이, 난간에 놓인 실외기
	for item: Array in [[2.02,.92,"6f5a55"],[2.92,.80,"77766c"],[5.05,.86,"4a3a32"],[6.35,1.10,"7d7a6b"]]:
		b(item[0],3.24,.17,item[1],1.70,.04,item[2])
		b(item[0],3.24,.195,.04,1.70,.02,FRAME)
		b(item[0],3.24,.195,item[1],.04,.02,FRAME)
	outdoor(3.86,LOW+.02,.40,.80,.62)

# 2층 처마. 서까래 끝이 골목으로 나온다.
func eave(w: float) -> void:
	const Y := 4.50
	const OUT := .92
	var tilt := Basis(Vector3.RIGHT,.30)
	piece(wall*Vector3(w*.5,Y+.10,(FACE+OUT)*.5),Vector3(w+.30,.05,OUT-FACE+.05),"3a3f40",wall.basis*tilt)
	for i in 17:
		var x := lerpf(.05,w-.05,i/16.)
		piece(wall*Vector3(x,Y+.05,(FACE+OUT)*.5-.03),Vector3(.05,.06,OUT-FACE-.02),"43352d",wall.basis*tilt)
	for i in 31:
		var x := lerpf(-.12,w+.12,i/30.)
		rod(Vector3(x,Y+.26,FACE),Vector3(x,Y+.01,OUT),.055,TILES)
	rod(Vector3(-.15,Y-.05,OUT+.05),Vector3(w+.15,Y-.09,OUT+.05),.055,"6b655a")

func shelf(x: float,height: Callable) -> void:
	var y := stand(x,.62,height)
	for side: float in [-.34,.34]:
		for z: float in [.45,.80]:
			b(x+side,y+.36,z,.035,.72,.035,"c9c4b2")
	for h: float in [.12,.70]:
		b(x,y+h,.45,.70,.035,.035,"c9c4b2")
		b(x,y+h,.80,.70,.035,.035,"c9c4b2")
		for side: float in [-.34,.34]:
			b(x+side,y+h,.625,.035,.035,.36,"c9c4b2")
	for k in 5:
		b(x-.24+k*.12,y+.14,.625,.05,.02,.36,"b3ad9c")
	b(x,y+.71,.625,.66,.008,.33,"9fb0ac")

func planter(x: float,height: Callable) -> void:
	var y := stand(x,.58,height)
	b(x+.34,y+.05,.56,1.15,.07,.36,"4b3a31")
	b(x,y+.30,.56,.26,.46,.26,"c9c6ba")
	b(x,y+.54,.56,.31,.05,.31,"d6d3c7")
	var rng := RandomNumberGenerator.new()
	rng.seed = 315
	for k in 120:
		var way := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()*rng.randf_range(.10,.24)
		var turn := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.9,.9))
		piece(wall*Vector3(x+way.x,y+.82+way.y*1.15,.56+way.z),Vector3(.085,.008,.05),["35502f","42603a","2c4429"][k%3],turn)
	# 바퀴는 벽에 기대 있다.
	var hub := Vector3(x+.52,y+.37,.55)
	const R := .27
	for i in 20:
		var a := i*TAU/20
		var c := (i+1)*TAU/20
		bar(hub+Vector3(cos(a)*R,sin(a)*R,0),hub+Vector3(cos(c)*R,sin(c)*R,0),.045,"5b4a40")
	for i in 10:
		var a := i*TAU/10
		bar(hub,hub+Vector3(cos(a)*R,sin(a)*R,0),.026,"655449")
	b(hub.x,hub.y,hub.z,.10,.10,.10,"4b3c34")

# --- 서쪽: 셔터 두 칸 ----------------------------------------------------

# 옛 돌턱(폭 약 75 cm) 앞까지 셔터를 내어 땅에서 바로 서게 한다. 걷는 폭은 그대로다.
func shutters(house: Dictionary) -> void:
	const LINE := .80
	var w := face(house,10,FLOOR)
	clad(-.02,w+.02,2.9,6.45,FACE,RIB)
	b(w*.5,1.3,LINE*.5,w,3.2,LINE-.06,"5b5a55")
	b(w*.5,-.10,LINE+.02,w,.30,.10,"8b8b84")
	var edges := [.06,1.52,2.10,w-.10]
	for i in edges.size()-1:
		var wide: float = edges[i+1]-edges[i]
		shutter(edges[i]+.03,wide-.06,.05,2.52,SHUT,LINE-.02)
		b((edges[i]+edges[i+1])*.5,.86,LINE+.05,.20,.035,.02,"6b5648")
	for x: float in edges:
		b(x,1.30,LINE+.03,.075,2.60,.09,"8c9092")
	# 둥근 셔터 상자
	b(w*.5,2.92,LINE-.05,w,.76,.44,"85888a")
	rod(Vector3(.0,2.78,LINE+.13),Vector3(w,2.78,LINE+.13),.22,"8b8f91")
	rod(Vector3(.0,3.02,LINE+.10),Vector3(w,3.02,LINE+.10),.22,"8b8f91")
	awning(w,LINE)
	upstairs(w)
	pipe([Vector3(w-.02,6.3,LINE+.02),Vector3(w-.02,.05,LINE+.02)],.045,"9a8f7a")
	close("LaneShutA_")
	# 두 칸 사이의 짧은 꺾인 벽
	w = face(house,0,FLOOR)
	clad(-.05,w+.05,-.35,6.5,.04,RIB)
	const LOW_LINE := .34
	w = face(house,1,FLOOR-.12)
	clad(-.02,w+.02,2.45,6.55,FACE,RIB)
	b(w*.5,1.1,LOW_LINE*.5-.03,w,2.9,LOW_LINE-.10,"5b5a55")
	b(w*.5,-.08,LOW_LINE,w,.30,.12,"85857d")
	for i in 3:
		var mid := w*(i+.5)/3.
		shutter(mid-w/6.+.05,w/3.-.10,.07,2.22,"0#7b8082",LOW_LINE-.08)
		b(mid-w/6.,1.15,LOW_LINE-.02,.07,2.30,.08,"7e8283")
	b(w-.03,1.15,LOW_LINE-.02,.07,2.30,.08,"7e8283")
	b(w*.5,2.42,LOW_LINE-.06,w,.34,.30,"7a7d7d")
	# 2층의 살창과 비스듬한 채양
	for x: float in [1.35,3.6]:
		window(x,3.95,1.30,1.05,FACE,"5d5a53")
		for k in 8:
			b(x-.56+k*.16,3.95,.30,.022,1.10,.022,"b9b6aa")
		for y: float in [3.42,4.48]:
			b(x,y,.30,1.24,.03,.03,"b9b6aa")
		piece(wall*Vector3(x,4.82,.45),Vector3(1.55,.03,.70),"6e7675",wall.basis*Basis(Vector3.RIGHT,.35))
	pipe([Vector3(.12,6.4,.20),Vector3(.12,.1,.20)],.04,"8d877a")
	close("LaneShutB_")

# 초록 바탕에 검고 흰 줄. 앞자락은 접혀 처져 있다.
func awning(w: float,line: float) -> void:
	const BACK := 4.02
	const EDGE := 3.36
	var out := line+.50
	var tilt := wall.basis*Basis(Vector3.RIGHT,atan((BACK-EDGE)/(out-FACE)))
	var long := Vector2(BACK-EDGE,out-FACE).length()
	piece(wall*Vector3(w*.5,(BACK+EDGE)*.5,(FACE+out)*.5),Vector3(w-.04,.018,long),LEAF,tilt)
	b(w*.5,EDGE-.09,out,w-.04,.20,.014,LEAF)
	for i in 7:
		var x := .26+i*(w-.52)/6.
		for item: Array in [[-.055,"20302a"],[.0,"d9ddcf"],[.055,"20302a"]]:
			piece(wall*Vector3(x+item[0],(BACK+EDGE)*.5+.012,(FACE+out)*.5),Vector3(.03,.012,long),item[1],tilt)
			b(x+item[0],EDGE-.09,out+.010,.03,.20,.010,item[1])
	for x: float in [.05,w-.05]:
		bar(Vector3(x,3.30,line),Vector3(x,EDGE,out-.03),.025,"7c7f7d")

func upstairs(w: float) -> void:
	window(w*.5,4.95,1.45,.95,FACE,"4b463e")
	b(w*.5,5.52,.30,1.75,.05,.40,"4a4c49")
	for x: float in [.5,w-.5]:
		b(x,4.9,.16,.04,3.0,.05,"8f866f")
