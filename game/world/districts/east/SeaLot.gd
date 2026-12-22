extends "res://world/districts/east/SeaTower.gd"
## 흰 상가 동쪽의 유료 주차장과 붉은 벽돌 아파트(N364·N358·N353·N373).
## s는 흰 상가 왼쪽 끝에서 도로를 따라 잰 거리, q는 바다 쪽 거리다. 걷는 자리는 tools/world/sea_tower.py와 같다.
## 사진의 주차장은 폭이 두 배쯤이지만 동쪽 골목까지 21 m뿐이라 주차장 7.8 m, 벽돌 건물 7.8 m로 줄였다.
const LOT_LEFT := 9.9
const LOT_RIGHT := 17.7
const LOT_BACK := -8.3
const BRICK_LEFT := 20.5
const BRICK_RIGHT := 28.3
const BRICK_BACK := -11.5
const BRICK_TOP := 12.2
const STOREYS := [3.2,6.1,9.0]
const BRICKS := "red_brick"
const TARMAC := "tarmac"
const CMU := "cmu"
const RUST := "rust_board"
const KAWARA := "kawara"
const PIER := "6b4738"
const DUSK := "343b3d"
const PALE := "d6d3c8"

func source(skin: String) -> Array:
	match skin:
		BRICKS:
			return ["p_tw_brick_stretcher",1.9,"e2dccb"]
		TARMAC:
			return ["p_asphalt_patched",4.2,"efe8dd"]
		CMU:
			return ["p_block_cmu",2.0,"c9c6bd"]
		RUST:
			return ["p_spandrel",1.5,"9a7660"]
		KAWARA:
			return ["p_kawara_ibushi",1.8,"b9bcc0"]
	return super.source(skin)

func build(_world: Dictionary,village: Node3D,height: Callable) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	parking(height)
	shed()
	brick_west()
	brick_front(height)
	brick_rear()
	corner(height)
	skins()

func spot_at(s: float,q: float) -> Vector2:
	var along := (FRONT_EAST-FRONT_WEST).normalized()
	return FRONT_WEST+along*s+Vector2(along.y,-along.x)*q

# --- 주차장 -------------------------------------------------------------

func stripe(x0: float,z0: float,x1: float,z1: float) -> void:
	b((x0+x1)*.5,.018,(z0+z1)*.5,absf(x1-x0)+.08,.008,absf(z1-z0)+.08,"d9d8d0")

func parking(height: Callable) -> void:
	line(FRONT_WEST,FRONT_EAST,STREET)
	quad([Vector3(9.4,.012,.03),Vector3(BRICK_LEFT+.1,.012,.03),Vector3(BRICK_LEFT+.1,.012,LOT_BACK-.3),Vector3(9.4,.012,LOT_BACK-.3)],[Vector2(9.4,8.6),Vector2(20.6,8.6),Vector2(20.6,0),Vector2(9.4,0)],TARMAC)
	b((9.4+BRICK_LEFT)*.5,.006,.02,BRICK_LEFT-9.4,.035,.14,"a5a197")
	# 세 칸. 가운데 초록 잠금판과 뒤쪽 바퀴 멈춤대
	for i in 4:
		stripe(10.05+i*2.5,-7.9,10.05+i*2.5,-3.1)
	stripe(10.05,-3.1,17.55,-3.1)
	for i in 3:
		var x := 11.30+i*2.5
		b(x,.045,-5.3,.50,.07,.62,"2f8f6b")
		b(x,.085,-5.1,.42,.02,.20,"55b48f")
		for side: float in [-.55,.55]:
			b(x+side,.07,-7.35,.60,.12,.15,"c9c7be")
		block(str(i+1),x,.60,LOT_BACK+.16,.26,"f0efe8",3)
	# 뒤 담, 옆 담, 오른쪽 경계 담
	bay(9.55,BRICK_LEFT-.25,-.3,.95,LOT_BACK-.15,LOT_BACK+.12,CMU)
	quad([Vector3(9.55,.95,LOT_BACK+.12),Vector3(BRICK_LEFT-.25,.95,LOT_BACK+.12),Vector3(BRICK_LEFT-.25,.95,LOT_BACK-.15),Vector3(9.55,.95,LOT_BACK-.15)],[Vector2(0,0),Vector2(10,0),Vector2(10,.27),Vector2(0,.27)],KERB)
	bay(LOT_RIGHT-.09,LOT_RIGHT+.09,-.3,.58,LOT_BACK,-.55,CMU)
	b(LOT_RIGHT,.60,(LOT_BACK-.55)*.5,.22,.05,-.55-LOT_BACK,"b9b6ac")
	bay(9.62,9.80,-.3,.58,-6.2,-.45,CMU)
	b(9.71,.60,-3.3,.22,.05,5.8,"b9b6ac")
	# 요금판. 상호는 지어낸 것이다.
	for x: float in [10.02,12.48]:
		b(x,1.22,-.28,.08,2.44,.08,"e4e3dc")
		stand(x,-.28,height)
	b(11.25,1.92,-.24,2.50,1.02,.05,"eeede7")
	b(11.25,2.27,-.21,2.50,.32,.02,"8f7f76")
	block("さざなみパーキング",11.25,2.27,-.195,.18,"f5f2ea",3)
	block("30分 100円",10.68,1.86,-.21,.19,"2c2d2f",4)
	block("1日 900円",11.88,1.86,-.21,.19,"2c2d2f",4)
	paint("空きは右の表示をご覧ください",11.25,1.54,-.21,.085,"5b5b58")
	# 정산기와 지붕
	b(13.10,.06,-.55,.95,.12,.80,"bdb9ae")
	b(13.02,.76,-.55,.44,1.30,.42,"d69a35")
	b(13.02,1.10,-.335,.34,.46,.02,"26292b")
	b(13.02,1.15,-.322,.22,.12,.01,"7fa9a0")
	b(13.02,.62,-.335,.30,.16,.02,"e9e4d4")
	for x: float in [12.70,13.50]:
		b(x,1.05,-.86,.05,2.10,.05,"dcdbd4")
	b(13.10,2.12,-.55,1.12,.05,.95,"e8e7e0")
	b(13.10,2.03,-.09,1.12,.14,.03,"33508c")
	b(13.10,1.66,-.84,.72,.46,.03,"e9e7dc")
	stand(13.02,-.55,height)
	# P 표지
	rod(Vector3(13.85,0,-.35),Vector3(13.85,3.65,-.35),.045,"d9d8d1")
	for side: float in [-1.,1.]:
		b(14.17,3.15,-.35+side*.075,.50,.86,.012,"dedcd4")
	b(14.17,3.15,-.35,.54,.90,.14,"c9c8c1")
	b(14.17,3.33,-.262,.46,.46,.012,"2c4fa0")
	block("P",14.17,3.34,-.25,.36,"f2f1ea",5)
	b(14.17,2.90,-.262,.46,.32,.012,"1f3d2c")
	block("空",14.17,2.90,-.25,.23,"62d38c",4)
	stand(13.85,-.35,height)
	# 경계 담 앞의 흰 기둥 둘과 빈 게시판, 보안등
	rod(Vector3(LOT_RIGHT,0,-.32),Vector3(LOT_RIGHT,4.6,-.32),.055,"e2e1da")
	rod(Vector3(LOT_RIGHT+.26,0,-.32),Vector3(LOT_RIGHT+.26,2.75,-.32),.06,"e2e1da")
	b(LOT_RIGHT+.46,2.80,-.32,.44,.10,.17,"e9e8e2")
	b(LOT_RIGHT+.26,1.45,-.24,.24,.56,.14,"d3d2ca")
	stand(LOT_RIGHT,-.32,height)
	stand(LOT_RIGHT+.26,-.32,height)
	# 벽돌 건물 쪽 나무 울타리
	for i in 46:
		b(20.22,.52,-7.9+i*.152,.03,.96,.075,"5b4233" if i%3 else "6b5040")
	for y: float in [.28,.86]:
		b(20.25,y,-4.4,.035,.07,7.0,"4b362a")
	close("LotFence_")
	# 세워 둔 경승합차
	var van := preload("res://world/roads/KeiVan.gd").new()
	van.name = "LotVan"
	add_child(van)
	van.build(Color("b9c0c2"))
	van.transform = wall*Transform3D(Basis(Vector3.UP,PI),Vector3(11.32,.012,-5.75))

# 주차장 뒤의 붉은 함석집. 박공이 바다를 본다.
func shed() -> void:
	const LOW := 4.5
	const RIDGE := 6.15
	var corner := [spot_at(13.7,-9.7),spot_at(18.9,-9.7),spot_at(18.9,-15.6),spot_at(13.7,-15.6)]
	var w := line(corner[0],corner[1],STREET)
	clad(0.,w,-.3,LOW,0.,RUST)
	for item: Array in [[0.,LOW,w*.5,RIDGE],[w*.5,RIDGE,w,LOW]]:
		quad([Vector3(item[0],LOW-.01,0),Vector3(item[2],LOW-.01,0),Vector3(item[2],item[3],0),Vector3(item[0],item[1],0)],[Vector2(item[0],-LOW),Vector2(item[2],-LOW),Vector2(item[2],-item[3]),Vector2(item[0],-item[1])],RUST)
	b(w*.5,2.95,.03,w,.10,.08,"6a4030")
	for item: Array in [[1.05,4.15,.62,.62],[3.2,4.1,1.7,.78],[1.6,1.6,1.0,.9]]:
		window(item[0],item[1],item[2],item[3],.0,"cfcabb")
	for i in 11:
		b(2.4+i*.16,3.78,.20,.02,.42,.02,"4b3d34")
	b(3.2,3.99,.20,1.75,.03,.03,"4b3d34")
	var deep := 5.9
	for item: Array in [[-.45,LOW-.29,w*.5,RIDGE+.06],[w*.5,RIDGE+.06,w+.45,LOW-.29]]:
		quad([Vector3(item[0],item[1],.45),Vector3(item[2],item[3],.45),Vector3(item[2],item[3],-deep-.4),Vector3(item[0],item[1],-deep-.4)],[Vector2(0,0),Vector2(3.1,0),Vector2(3.1,6.7),Vector2(0,6.7)],KAWARA)
	bar(Vector3(w*.5,RIDGE+.12,.5),Vector3(w*.5,RIDGE+.12,-deep-.45),.20,"4d5153")
	for item: Array in [[-.45,LOW-.29],[w+.45,LOW-.29]]:
		bar(Vector3(item[0],item[1]-.03,.44),Vector3(w*.5,RIDGE+.0,.44),.13,"5a4335")
	close("LotShedFront_")
	for i in range(1,4):
		w = line(corner[i],corner[(i+1)%4],STREET)
		clad(0.,w,-.3,LOW,0.,RUST if i!=3 else LOAF)
		if i!=2:
			window(1.9,3.9,1.0,.8,.0,"cfcabb")
			window(4.2,1.7,1.1,.9,.0,"cfcabb")
		else:
			for item: Array in [[0.,LOW,w*.5,RIDGE],[w*.5,RIDGE,w,LOW]]:
				quad([Vector3(item[0],LOW-.01,0),Vector3(item[2],LOW-.01,0),Vector3(item[2],item[3],0),Vector3(item[0],item[1],0)],[Vector2(item[0],-LOW),Vector2(item[2],-LOW),Vector2(item[2],-item[3]),Vector2(item[0],-item[1])],RUST)
	close("LotShedSide_")

# --- 벽돌 건물 ----------------------------------------------------------

# 흰 틀 유리창. 난간과 화분을 달 수 있다.
func sash(x: float,y: float,w: float,h: float,count: int,z: float,seed_index: int,rail:=false) -> void:
	b(x,y,z+.015,w+.10,h+.10,.07,PALE)
	b(x,y,z+.05,w,h,.02,DUSK)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_index
	for i in count:
		if rng.randf()<.45:
			var fall := h*rng.randf_range(.45,1.)
			b(x-w*.5+(i+.5)*w/count,y+h*.5-fall*.5,z+.058,w/count-.05,fall,.008,"a9a490" if i%2 else "8f9189")
	for i in range(1,count):
		b(x-w*.5+w*i/count,y,z+.07,.045,h,.04,PALE)
	b(x,y+h*.18,z+.066,w,.035,.03,PALE)
	if rail:
		for i in roundi(w/.13)+1:
			b(x-w*.5+i*.13,y-h*.5+.24,z+.30,.018,.56,.018,"2d2826")
		for v: float in [-.02,.52]:
			b(x,y-h*.5+v,z+.30,w+.10,.03,.03,"2d2826")
		b(x,y-h*.5-.06,z+.18,w+.12,.05,.30,"3a302b")
		for i in 5:
			b(x-w*.4+i*w*.2,y-h*.5+.05,z+.20,.20,.15,.17,["7b4a35","5f6b45","6d7a4c","8a5a40"][rng.randi()%4])

# 작은 차양
func brow(x: float,y: float,w: float,out: float,tint: String) -> void:
	quad_plate(Vector3(x-w*.5,y,.14),Vector3(x+w*.5,y,.14),out,-.28,tint)

func quad_plate(a: Vector3,c: Vector3,out: float,drop: float,tint: String) -> void:
	var span_x := c.x-a.x
	var slope := Basis(wall.basis.x,atan2(-drop,out))
	piece(wall*Vector3((a.x+c.x)*.5,a.y+drop*.5,a.z+out*.5),Vector3(span_x,.035,Vector2(out,drop).length()),tint,slope*wall.basis)

func ribs(w: float,piers: Array,open_from: float) -> void:
	for x: float in piers:
		b(x,BRICK_TOP*.5,FACE+.05,.30,BRICK_TOP,.14,PIER)
		rod(Vector3(x+.22,.1,FACE+.07),Vector3(x+.22,BRICK_TOP-.1,FACE+.07),.030,"4a2f27")
	for y: float in STOREYS+[BRICK_TOP-.50]:
		b(w*.5,y-.12,FACE+.03,w+FACE*2.+.06,.20,.12,PIER)
	b(w*.5,BRICK_TOP+.05,FACE-.06,w+FACE*2.+.12,.14,.34,"564036")
	b(w*.5,open_from,FACE+.04,w,.06,.10,"4a2f27")

# 옥상 난간
func fence_top(w: float) -> void:
	for i in roundi(w/1.15)+1:
		b(minf(i*1.15,w),BRICK_TOP+.62,-.05,.045,1.05,.045,"6a4a3c")
	for y: float in [.45,.80,1.14]:
		b(w*.5,BRICK_TOP+y,-.05,w,.035,.035,"6a4a3c")

func brick_west() -> void:
	var w := line(spot_at(BRICK_LEFT,BRICK_BACK),spot_at(BRICK_LEFT,0),STREET)
	const OPEN_LOW := 9.95
	const OPEN_HIGH := 11.45
	clad(-FACE,w+FACE,-.4,OPEN_LOW,FACE,BRICKS)
	clad(-FACE,w+FACE,OPEN_HIGH,BRICK_TOP,FACE,BRICKS)
	clad(-FACE,2.75,OPEN_LOW,OPEN_HIGH,FACE,BRICKS)
	# 4층은 앞쪽 네 칸이 뚫린 복도
	var posts := [2.45,4.70,6.95,9.20,w-.15]
	for i in posts.size()-1:
		var x0: float = posts[i]+.30
		var x1: float = posts[i+1]-.30
		quad([Vector3(x0-.6,OPEN_LOW,FACE),Vector3(x0,OPEN_LOW,FACE),Vector3(x0,OPEN_HIGH,FACE),Vector3(x0-.6,OPEN_HIGH,FACE)],[Vector2(0,0),Vector2(.6,0),Vector2(.6,-1.5),Vector2(0,-1.5)],BRICKS)
		b((x0+x1)*.5,10.62,-1.05,1.15,1.25,.05,DUSK)
		b((x0+x1)*.5-.30,10.62,-1.01,.05,1.25,.05,PALE)
		b((x0+x1)*.5+.62,10.62,-1.02,.10,1.4,.05,"6b4a34")
		for k in 11:
			b(lerpf(x0,x1,k/10.),OPEN_LOW+.26,.02,.02,.52,.02,"3c2c26")
		b((x0+x1)*.5,OPEN_LOW+.52,.02,x1-x0,.04,.04,"3c2c26")
	clad(w-.45,w+FACE,OPEN_LOW,OPEN_HIGH,FACE,BRICKS)
	clad(2.4,w,OPEN_LOW-.3,OPEN_HIGH+.2,-1.10,LOAF)
	b((2.4+w)*.5,OPEN_LOW-.02,-.5,w-2.4,.06,1.25,"7a6a5c")
	b((2.4+w)*.5,OPEN_HIGH+.03,-.5,w-2.4,.06,1.25,"9b8a74")
	ribs(w,[.10,2.45,4.70,6.95,9.20,w-.02],OPEN_LOW-.03)
	for i in 5:
		var x: float = [1.25,3.60,5.85,8.10,10.32][i]
		sash(x,4.72,1.55 if i>1 else 1.05,1.05,3 if i>1 else 2,FACE,200+i,i>1)
		if i>1:
			brow(x,5.52,1.75,.42,"cdbf9f")
		sash(x,7.55,1.45 if i>2 else 1.0,1.50 if i>2 else 1.0,2,FACE,210+i,i>2)
		b(x-.85,6.42,FACE+.12,.16,.16,.16,"3f2e28")
	sash(1.25,10.65,.95,1.0,2,FACE,220)
	outdoor(5.0,3.50,.42,.70,.52)
	# 1층의 어두운 가게와 함석 차양
	for item: Array in [[2.6,1.35,1.5],[4.7,1.20,1.2],[6.9,1.30,1.7]]:
		b(item[0],1.45,FACE+.02,item[2],item[1],.05,"5a4030")
		b(item[0],1.45,FACE+.05,item[2]-.14,item[1]-.14,.02,"262b2b")
		b(item[0],1.45,FACE+.065,.05,item[1]-.14,.02,"5a4030")
	b(9.0,1.15,FACE+.02,1.0,2.15,.05,"4b3226")
	b(9.0,1.35,FACE+.05,.7,1.35,.02,"30302b")
	quad_plate(Vector3(1.6,2.95,.14),Vector3(10.0,2.95,.14),1.05,-.36,"c6c1b4")
	b(5.8,2.56,1.19,8.4,.07,.04,"a8a396")
	for x: float in [1.7,3.8,5.9,8.0,9.9]:
		bar(Vector3(x,2.35,.18),Vector3(x,2.58,1.14),.03,"6f6a60")
	fence_top(w)
	close("BrickWest_")

func brick_front(height: Callable) -> void:
	var w := line(spot_at(BRICK_LEFT,0),spot_at(BRICK_RIGHT,0),STREET)
	const OPEN_LOW := 9.95
	const OPEN_HIGH := 11.45
	# 1층은 유리문이 들어갈 자리를 비운다.
	clad(-FACE,.62,-.4,OPEN_LOW,FACE,BRICKS)
	clad(.62,5.75,2.70,OPEN_LOW,FACE,BRICKS)
	clad(5.75,w+FACE,-.4,OPEN_LOW,FACE,BRICKS)
	clad(-FACE,w+FACE,OPEN_HIGH,BRICK_TOP,FACE,BRICKS)
	clad(-FACE,.55,OPEN_LOW,OPEN_HIGH,FACE,BRICKS)
	clad(w-.55,w+FACE,OPEN_LOW,OPEN_HIGH,FACE,BRICKS)
	clad(-FACE,w,OPEN_LOW-.3,OPEN_HIGH+.2,-1.35,LOAF)
	b(w*.5,OPEN_LOW-.02,-.6,w,.06,1.45,"7a6a5c")
	b(w*.5,OPEN_HIGH+.03,-.6,w,.06,1.45,"9b8a74")
	for x: float in [2.2,5.4]:
		b(x,10.62,-1.30,1.5,1.30,.05,DUSK)
		b(x,10.62,-1.26,.05,1.30,.05,PALE)
	for y: float in [.18,.40,.62]:
		b(w*.5,OPEN_LOW+y,.02,w-1.1,.045,.045,"5a3a2d")
	for i in 12:
		b(.6+i*.6,OPEN_LOW+.33,.02,.03,.66,.03,"5a3a2d")
	b(w*.5,(OPEN_LOW+OPEN_HIGH)*.5,.0,.22,OPEN_HIGH-OPEN_LOW,.22,PIER)
	ribs(w,[.02,w-.02],OPEN_LOW-.03)
	sash(w*.5,7.60,5.4,1.95,6,FACE,301,true)
	sash(w*.5,4.70,5.9,1.15,7,FACE,302,true)
	brow(w*.5,5.60,6.2,.60,"cdbf9f")
	# 작은 요릿집. 안쪽으로 물러난 유리문과 남색 천
	b(3.18,1.35,-.42,5.3,2.8,.05,"2a2420")
	b(3.18,.03,-.15,5.1,.10,.62,"8a8074")
	for i in 5:
		var x := 1.14+i*1.02
		b(x,1.25,-.36,.98,2.35,.05,"4a3024")
		b(x,1.55,-.33,.82,1.45,.02,"5c5442" if i!=2 else "6d6148")
		b(x,1.55,-.315,.03,1.45,.02,"4a3024")
		b(x,.45,-.33,.82,.55,.02,"5a3b2b")
	b(3.18,2.52,-.33,5.2,.24,.03,"6b5a40")
	for i in 5:
		b(2.18+i*.40,2.14,-.20,.38,.52,.012,"27364f")
	block("つばき",2.98,2.16,-.19,.24,"ece6d6",3)
	for side: float in [.66,5.70]:
		b(side,1.35,-.12,.10,2.7,.56,PIER)
	quad_plate(Vector3(.4,3.02,.14),Vector3(6.0,3.02,.14),.95,-.34,"b9a98b")
	b(3.2,2.66,1.10,5.6,.10,.03,"a8987a")
	block("小料理　つばき",4.55,3.34,FACE+.12,.20,"efe7d4",4)
	disc(Vector3(1.05,3.36,FACE+.02),.24,.05,"efe9da")
	block("椿",1.05,3.36,FACE+.09,.22,"8c2f2b",4)
	# 아파트 입구
	b(6.72,1.20,FACE+.02,1.05,2.40,.06,"4a3024")
	b(6.72,1.30,FACE+.05,.80,1.90,.02,"39403c")
	b(6.72,1.30,FACE+.065,.04,1.90,.02,"4a3024")
	b(6.72,2.62,FACE+.10,1.2,.10,.42,"8f8474")
	paint("れんが荘",6.72,2.85,FACE+.03,.17,"efe7d4")
	b(7.45,1.45,FACE+.06,.30,.44,.12,"8d918d")
	# 화분과 낮은 차림판
	for item: Array in [[.35,.30],[6.02,.26],[7.45,.24]]:
		b(item[0],.17,.42,item[1],.30,item[1],"7a4a35")
		for k in 4:
			b(item[0]+[-.07,.08,.02,-.04][k],.42+.07*k,.42+[.05,-.05,.07,-.07][k],.16,.17,.16,["4f6b3c","5f7d45","456036","6b8a4e"][k])
		stand(item[0],.42,height)
	b(5.35,.48,.48,.46,.86,.04,"3a2a22")
	b(5.35,.50,.505,.36,.66,.012,"27302c")
	for k in 5:
		b(5.33,.72-k*.09,.514,.24-.04*(k%2),.014,.004,"c8cbbb")
	stand(5.35,.46,height)
	fence_top(w)
	close("BrickFront_")

func brick_rear() -> void:
	var w := line(spot_at(BRICK_RIGHT,0),spot_at(BRICK_RIGHT,BRICK_BACK),STREET)
	clad(-FACE,w+FACE,-.4,BRICK_TOP,FACE,BRICKS)
	ribs(w,[.10,3.9,7.7,w-.02],9.92)
	for y: float in [1.5,4.7,7.6,10.5]:
		for x: float in [2.0,5.8,9.6]:
			sash(x,y,1.2,1.05,2,FACE,int(y*10.+x))
	pipe([Vector3(3.2,BRICK_TOP,.30),Vector3(3.2,-.2,.30)],.05,"8d6a58")
	fence_top(w)
	close("BrickEast_")
	w = line(spot_at(BRICK_RIGHT,BRICK_BACK),spot_at(BRICK_LEFT,BRICK_BACK),STREET)
	clad(-FACE,w+FACE,-.4,BRICK_TOP,FACE,BRICKS)
	for y: float in [1.5,4.7,7.6,10.5]:
		for x: float in [1.8,5.6]:
			sash(x,y,1.1,1.0,2,FACE,int(y*10.+x)+50)
	fence_top(w)
	roof([spot_at(BRICK_LEFT,0),spot_at(BRICK_RIGHT,0),spot_at(BRICK_RIGHT,BRICK_BACK),spot_at(BRICK_LEFT,BRICK_BACK)],STREET+BRICK_TOP+.02,"8c8880")
	line(FRONT_WEST,FRONT_EAST,STREET)
	b(25.8,BRICK_TOP+1.25,-9.2,3.0,2.5,2.6,"dcd9d0")
	b(25.8,BRICK_TOP+2.55,-9.2,3.2,.12,2.8,"a9a59a")
	b(22.4,BRICK_TOP+.75,-9.6,1.3,1.3,1.3,"b9c3c4")
	close("BrickRoof_")

# --- 동쪽 골목 모서리 ----------------------------------------------------

const PINE := Vector2(30.15,-2.5)
const RIM := [[28.6,2.32],[29.2,2.29],[29.8,2.22],[30.4,2.14],[31.5,2.16],[32.9,2.19]]

func corner_top(s: float,q: float) -> float:
	var plane := lerpf(2.32,2.19-.02*q,clampf((s-29.2)/3.6,0.,1.))
	var rim: float = RIM[0][1]
	for i in RIM.size()-1:
		if s>=RIM[i][0]:
			rim = lerpf(RIM[i][1],RIM[i+1][1],clampf((s-RIM[i][0])/(RIM[i+1][0]-RIM[i][0]),0.,1.))
	var h := lerpf(plane,rim,clampf((q+1.6)/1.6,0.,1.))
	# 둥근 보도 끝을 감싸는 부분은 연석보다 낮게 둔다.
	return lerpf(h,lerpf(2.11,2.16,clampf((s-30.2)/1.4,0.,1.)),clampf(q/.3,0.,1.)) if s<32. else h

func corner(height: Callable) -> void:
	line(FRONT_WEST,FRONT_EAST,STREET)
	for i in 20:
		for j in 31:
			var s0 := 28.38+i*.236
			var q0 := -4.4+j*.25
			if (s0<29.2 and q0>-.01) or (s0>32.4 and q0>1.4):
				continue
			var cell := []
			var uv := []
			for pair: Array in [[0,1],[1,1],[1,0],[0,0]]:
				var s: float = s0+pair[0]*.236
				var q: float = minf(q0+pair[1]*.25,3.3 if s0>=29.2 else .0)
				cell.append(Vector3(s,corner_top(s,q)-STREET+.016,q))
				uv.append(Vector2(s,q))
			quad(cell,uv,TARMAC)
	# 소나무 둘레의 돌과 흙
	var bed := corner_top(PINE.x,PINE.y)-STREET
	rod(Vector3(PINE.x,bed,PINE.y),Vector3(PINE.x,bed+.07,PINE.y),.50,"5d4c3a")
	for k in 11:
		var way := Vector3(cos(TAU*k/11.),0,sin(TAU*k/11.))
		piece(wall*(Vector3(PINE.x,bed+.06,PINE.y)+way*.52),Vector3(.20,.18+.03*(k%3),.27),["8b877c","9a958a","7d7a72"][k%3],wall.basis*Basis(Vector3.UP,-TAU*k/11.+.1*(k%2)))
	stand(PINE.x,PINE.y,height)
	pine(Vector3(PINE.x,bed,PINE.y))
	# 뒤쪽 낮은 철망 울타리
	for i in 5:
		var s := 28.6+i*1.0
		var y := corner_top(s,-4.2)-STREET
		rod(Vector3(s,y-.1,-4.2),Vector3(s,y+1.02,-4.2),.024,"8e958f")
		if i:
			var last := corner_top(s-1.,-4.2)-STREET
			for h: float in [.10,.98]:
				bar(Vector3(s-1.,last+h,-4.2),Vector3(s,y+h,-4.2),.028,"8e958f")
			for k in range(1,12):
				var t := k/12.
				bar(Vector3(s-t,lerpf(y,last,t)+.10,-4.2),Vector3(s-t,lerpf(y,last,t)+.98,-4.2),.008,"9aa19b")
	# 벽돌 건물 옆 실외기와 물통
	outdoor(28.9,.36,-3.2,.70,.55)
	rod(Vector3(29.0,0,-1.0),Vector3(29.0,.42,-1.0),.17,"4f6f86")
	stand(29.0,-1.0,height)
	# 전봇대에 걸린 나루터 안내판. 도로 양쪽에서 읽힌다.
	for way: Array in [[spot_at(26.52,2.45),spot_at(26.52,3.80),"渡船のりば →"],[spot_at(26.60,3.80),spot_at(26.60,2.45),"← 渡船のりば"]]:
		line(way[0],way[1],STREET)
		b(.62,3.12,.0,1.20,.46,.03,"2b5793")
		b(.62,3.12,.017,1.14,.40,.006,"e9e8e0")
		b(.62,3.12,.021,1.11,.37,.006,"2b5793")
		block(way[2],.62,3.12,.030,.155,"f1f0e8",4)
	close("LotCorner_")

func pine(base: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3530
	var bark := "5a483b"
	var spine := [Vector3.ZERO,Vector3(.10,.75,.05),Vector3(-.08,1.55,.16),Vector3(.16,2.30,.10),Vector3(.02,3.0,-.06),Vector3(.12,3.55,.0)]
	for i in spine.size()-1:
		rod(base+spine[i],base+spine[i+1],.115-.017*i,bark)
		rod(base+spine[i+1]-Vector3.UP*.03,base+spine[i+1]+Vector3.UP*.05,.112-.017*i,bark)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pads := []
	for k in 13:
		var t := 1.7+k*.145
		var seg := 2 if t<2.3 else (3 if t<3.0 else 4)
		var from: Vector3 = (spine[seg] as Vector3).lerp(spine[mini(seg+1,5)],clampf((t-(spine[seg] as Vector3).y)/.7,0.,1.))
		var turn := k*2.4
		var reach := lerpf(1.25,.45,k/12.)*rng.randf_range(.8,1.1)
		var tip := from+Vector3(cos(turn)*reach,rng.randf_range(.02,.20),sin(turn)*reach)
		var bend := from.lerp(tip,.5)+Vector3.UP*.10
		rod(base+from,base+bend,.036,bark)
		rod(base+bend,base+tip,.024,bark)
		pads.append([tip,.46-.012*k])
		pads.append([bend,.32])
	pads.append([spine[5],.42])
	for pad: Array in pads:
		for i in 120:
			var a := rng.randf()*TAU
			var r: float = sqrt(rng.randf())*pad[1]
			var root: Vector3 = base+pad[0]+Vector3(cos(a)*r,.13*(1.-r/pad[1])+rng.randf_range(-.04,.05),sin(a)*r)
			var tint := Color("35502f").lerp(Color("6c8148"),rng.randf()*(.4+.6*(1.-r/pad[1])))
			for n in 4:
				var lean := Vector3(rng.randf_range(-.8,.8),rng.randf_range(.35,1.),rng.randf_range(-.8,.8)).normalized()*rng.randf_range(.09,.15)
				var side := lean.cross(Vector3(rng.randf()-.5,.2,rng.randf()-.5)).normalized()*.007
				tool.set_color(tint.srgb_to_linear())
				for p: Vector3 in [root-side,root+side,root+lean]:
					tool.set_normal(wall.basis*(Vector3.UP*.8+Vector3(cos(a),0,sin(a))*.6).normalized())
					tool.add_vertex(wall*p)
	var node := MeshInstance3D.new()
	node.name = "CornerPine"
	node.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .9
	node.material_override = mat
	add_child(node)
