extends "res://world/districts/east/PathHouse.gd"
## 분홍 박공집의 북쪽 옆벽. 찻집 앞(N100, 2014년)에서 내려다보이는 분홍 뿜칠 벽과 2층의 녹슨 난간, 아래층 눈썹지붕이다.
## x는 박공벽 모서리에서 서쪽으로, z는 북쪽으로 잰다. 높이는 그대로 쓴다.
## 사진에는 모서리에서 3 m까지만 보인다. 그 서쪽의 창과 관은 지어냈다.
const BAY := 3.42
const FAR := 15.2
const NEAR_Z := .22
const HIGH_Z := .52
const LOW_Z := .80
const STEP_Y := 18.05
const TOP_Y := 20.16
const RAIL_IRON := "4f3d33"

func build_back(village: Node3D,height: Callable) -> void:
	start(village,height)
	dice.seed = 1001
	back_frame()
	near_bay()
	far_wall()
	balcony()
	washing()
	pipes_of_back()
	finish_coats()
	close("PinkBack_")

func back_frame() -> void:
	home()
	wall = wall*Transform3D(Basis(Vector3.LEFT,Vector3.UP,Vector3.FORWARD),Vector3(23.17,-HOUSE_AT.y,-9.90))

# 창 자리를 비운 뿜칠 벽. 창은 아래 것부터 적는다.
func holed(x0: float,x1: float,y0: float,y1: float,z: float,holes: Array) -> void:
	var xs := [x0,x1]
	for h: Array in holes:
		xs.append_array([h[0],h[1]])
	xs.sort()
	for i in xs.size()-1:
		var a: float = xs[i]
		var c: float = xs[i+1]
		if c-a<.005:
			continue
		var low := y0
		for h: Array in holes:
			if h[0]<=a+.001 and h[1]>=c-.001:
				pink(a,c,low,h[2],z)
				low = h[3]
		pink(a,c,low,y1,z)

func pink(x0: float,x1: float,y0: float,y1: float,z: float) -> void:
	if y1-y0>.005:
		patch("calm_stucco",Vector3(x0,y0,z),Vector3(x1-x0,0,0),Vector3(0,y1-y0,0),Color(PINK).darkened(.05),.35,0.,Vector2(x0,y0))

func back_sash(h: Array,z: float,split: Array,tint := "9b9c93") -> void:
	reveal("calm_stucco",h,z,z-.09,PINK)
	patch("plain",Vector3(h[0],h[2],z-.088),Vector3(h[1]-h[0],0,0),Vector3(0,h[3]-h[2],0),Color("23241f"),.4)
	frost(h[0]+.03,h[1]-.03,h[2]+.03,h[3]-.03,z-.060,"5d665f",false)
	frame((h[0]+h[1])*.5,(h[2]+h[3])*.5,z-.035,h[1]-h[0]-.05,h[3]-h[2]-.05,split,tint,"steel",.042,[],true)

func brow(x0: float,x1: float,y: float,z: float,deep: float) -> void:
	var tilt := Basis(Vector3.RIGHT,.24)
	solid("skin_paint",(x0+x1)*.5,y,z+deep*.5,x1-x0,.035,deep+.04,"6e5a4d",.006,tilt)
	solid("wood",(x0+x1)*.5,y-.055-deep*.10,z+deep-.01,x1-x0,.055,.026,"5f493c",.004)
	for x: float in [x0+.05,(x0+x1)*.5,x1-.05]:
		pipe([Vector3(x,y-.04-deep*.08,z+deep-.05),Vector3(x,y-.36,z+.02)],.011,RAIL_IRON,"rust",8)

func near_bay() -> void:
	const Z := NEAR_Z
	var door := [.92,2.52,18.02,19.86]
	var low := [1.20,2.25,15.75,16.80]
	ledge(0.,BAY,20.05,1.4,.22)
	ledge(.4,3.2,17.84,1.5,.38)
	holed(-.03,BAY,PIT_Y-.2,TOP_Y,Z,[low,door])
	back_sash(door,Z,[.5])
	back_sash(low,Z,[.5])
	brow(1.02,2.43,17.10,Z,.46)
	solid("plain",BAY*.5,18.62,Z+.001,BAY,.012,.004,"7d6056",.001)
	# 박공벽과 만나는 모서리
	patch("calm_stucco",Vector3(-.03,PIT_Y-.2,-.12),Vector3(0,0,Z+.12),Vector3(0,TOP_Y-PIT_Y+.2,0),Color(PINK).darkened(.10),.5)
	# 습기로 어두워진 벽 밑
	solid("skin_mud",BAY*.5,PIT_Y+.12,Z+.012,BAY,.5,.03,"5a5148",.010)

func far_wall() -> void:
	for item: Array in [[HIGH_Z,STEP_Y-.02,TOP_Y],[LOW_Z,PIT_Y-.2,STEP_Y]]:
		var z: float = item[0]
		var holes := []
		if z==HIGH_Z:
			ledge(BAY,FAR,20.05,1.2,.25)
			holes = [[4.35,5.55,18.72,19.62],[7.6,9.2,18.62,19.62],[11.4,12.6,18.72,19.62]]
		else:
			ledge(BAY,FAR,STEP_Y-.05,1.3,.30)
			holes = [[4.9,5.7,16.35,17.05],[8.3,9.5,15.95,17.05],[11.9,12.5,16.45,17.05]]
		holed(BAY,FAR,item[1],item[2],z,holes)
		for h: Array in holes:
			back_sash(h,z,[.5])
			solid("steel",(h[0]+h[1])*.5,h[2]-.02,z+.03,h[1]-h[0]+.08,.03,.09,"85837a",.004)
			if h[3]>19.:
				brow(h[0]-.12,h[1]+.12,h[3]+.19,z,.34)
		for x: float in [6.6,10.4]:
			solid("plain",x,(item[1]+item[2])*.5,z+.001,.012,item[2]-item[1]-.1,.004,"7a5c51",.001)
		# 앞으로 나온 만큼의 옆면
		patch("calm_stucco",Vector3(BAY,item[1],NEAR_Z-.02),Vector3(0,0,z-NEAR_Z+.02),Vector3(0,item[2]-item[1],0),Color(PINK).darkened(.10),.5)
		patch("calm_stucco",Vector3(FAR,item[1],z),Vector3(0,0,-.9),Vector3(0,item[2]-item[1],0),Color(PINK).darkened(.10),.5)
		ledges.clear()
	# 아래층이 나온 어깨의 함석
	solid("steel",(BAY+FAR)*.5,STEP_Y+.015,(HIGH_Z+LOW_Z)*.5+.03,FAR-BAY+.06,.022,LOW_Z-HIGH_Z+.10,"6a6058",.004,Basis(Vector3.RIGHT,.10))
	solid("skin_mud",(BAY+FAR)*.5,PIT_Y+.12,LOW_Z+.012,FAR-BAY,.5,.03,"5a5148",.010)

# 2층 창 앞에 내단 좁은 빨래 난간. 앵글과 관을 이어 만들었고 녹이 났다.
func balcony() -> void:
	const X0 := .55
	const X1 := 3.05
	const FLOOR := 17.90
	const OUT := NEAR_Z+.86
	for z: float in [NEAR_Z+.03,OUT]:
		solid("rust",(X0+X1)*.5,FLOOR-.04,z,X1-X0,.075,.045,RAIL_IRON,.004)
	for x: float in [X0,X1]:
		solid("rust",x,FLOOR-.04,(NEAR_Z+OUT)*.5,.045,.075,OUT-NEAR_Z,RAIL_IRON,.004)
	for k in 8:
		solid("wood",(X0+X1)*.5,FLOOR+.012,NEAR_Z+.10+k*.105,X1-X0-.04,.024,.088,["5c4c3f","66564a","544539"][k%3],.004)
	for x: float in [X0,(X0+X1)*.5,X1]:
		pipe([Vector3(x,FLOOR-.06,OUT),Vector3(x,FLOOR+1.0,OUT)],.019,RAIL_IRON,"rust",10)
		# 벽으로 버틴 빗대
		pipe([Vector3(x,FLOOR-.08,OUT-.04),Vector3(x,FLOOR-.72,NEAR_Z+.01)],.017,RAIL_IRON,"rust",8)
	for y: float in [.34,.67,1.0]:
		pipe([Vector3(X0,FLOOR+y,NEAR_Z),Vector3(X0,FLOOR+y,OUT),Vector3(X1,FLOOR+y,OUT),Vector3(X1,FLOOR+y,NEAR_Z)],.016 if y<1. else .021,RAIL_IRON,"rust",10,.03)
	for k in 17:
		var x := lerpf(X0,X1,(k+1.)/18.)
		pipe([Vector3(x,FLOOR,OUT),Vector3(x,FLOOR+1.0,OUT)],.0065,"5d4a3e","rust",6)
	# 처마에서 내려온 빨래 기둥
	for x: float in [X0+.02,X1-.02]:
		pipe([Vector3(x,FLOOR+.98,OUT),Vector3(x,TOP_Y+.02,OUT)],.017,RAIL_IRON,"rust",8)

func washing() -> void:
	const Z := NEAR_Z+.62
	pipe([Vector3(.52,19.55,Z),Vector3(3.08,19.55,Z)],.014,"8f9a98","steel",10)
	var at := 2.05
	for item: Array in [[.44,.78,"3f7f80"],[.30,.52,"a9aaa3"]]:
		var pts := []
		for j in 9:
			var row := []
			for i in 9:
				var u := i/8.
				var v := j/8.
				row.append(Vector3(at+item[0]*u,19.565-item[1]*v,Z+.018+.022*v*sin(u*13.+at*3.)+.010*sin(v*5.+u*4.)))
			pts.append(row)
		drape(pts,1.,Color(item[2]))
		at += float(item[0])+.10

func pipes_of_back() -> void:
	pipe([Vector3(BAY-.10,TOP_Y,NEAR_Z+.07),Vector3(BAY-.10,PIT_Y+.1,NEAR_Z+.07)],.032,"b4aea2","steel",12)
	pipe([Vector3(10.9,TOP_Y,HIGH_Z+.07),Vector3(10.9,STEP_Y+.30,HIGH_Z+.07),Vector3(10.9,STEP_Y+.05,LOW_Z+.07),Vector3(10.9,PIT_Y+.1,LOW_Z+.07)],.034,"b4aea2","steel",12,.08)
	for y: float in [19.2,18.45]:
		solid("steel",10.9,y,HIGH_Z+.045,.10,.026,.085,"8f8d84",.003)
	for y: float in [17.3,16.1,14.9]:
		solid("steel",10.9,y,LOW_Z+.045,.10,.026,.085,"8f8d84",.003)
