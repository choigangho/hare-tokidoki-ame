class_name HareHouseOdds extends HareShopDisplay
## 살림집 창가와 문가의 작은 것. 젖빛 유리에 비친 세제 병, 커튼, 문패, 편지 구멍, 벽의 금.
## 모두 추정이다. 이름은 지어냈고 벽에 붙은 얇은 것이라 걷는 판정에 닿지 않는다.

## 젖빛 유리 뒤로 비치는 살림. z는 유리 앞면. veil을 주면 커튼을 반쯤 친다.
func frost(x0: float,x1: float,y0: float,y1: float,z: float,sheets: int,seed: int,veil := "") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var glass := Color("8b9b98")
	var w := x1-x0
	var h := y1-y0
	for i in sheets:
		var c := x0+(i+.5)*w/sheets
		box(Vector3(c,(y0+y1)*.5,z+.001),Vector3(w/sheets-.04,h-.04,.004),("8b9b98" if i%2 else "93a29e"))
	# 물건은 유리에 바싹 붙은 아래쪽만 또렷하고 위로 갈수록 흐리다.
	var x := x0+.08
	while x<x1-.10:
		var wide := rng.randf_range(.055,.10)
		var high := minf(h,.75)*rng.randf_range(.24,.52)
		var tone := Color(["c25a48","4f7fa6","d9b24e","5f9a72","e6e2d6","b77fa0","6f6a62"][rng.randi()%7]).lerp(glass,.42)
		if rng.randf()<.80:
			box(Vector3(x+wide*.5,y0+.03+high*.42,z+.004),Vector3(wide,high*.84,.003),tone.to_html(false))
			box(Vector3(x+wide*.5,y0+.03+high*.92,z+.004),Vector3(wide*.45,high*.18,.003),tone.darkened(.12).to_html(false))
		x += wide+rng.randf_range(.02,.12)
	if veil!="":
		var tone := Color(veil).lerp(glass,.30)
		var n := maxi(5,int(w/.075))
		for i in n:
			var at := x0+(i+.5)*w/n
			if absf(at-(x0+x1)*.5)<w*.10:
				continue
			box(Vector3(at,y0+h*.56,z+.006),Vector3(w/n,h*.84,.004),(tone.darkened(.10) if i%2 else tone).to_html(false))

## 나무 문패. 글자는 부르는 쪽이 얹는다.
func plate(at: Vector3,size := Vector2(.10,.24),tint := "b8905c") -> void:
	box(at,Vector3(size.x,size.y,.018),tint)
	box(at+Vector3(0,size.y*.5+.004,0),Vector3(size.x+.012,.008,.024),"7a5a38")

## 문의 편지 구멍, 도어 렌즈, 자물쇠, 손잡이. at은 문 앞면의 가운데 아래.
func door_metal(at: Vector3,wide: float,knob: float) -> void:
	box(at+Vector3(0,.98,.004),Vector3(.26,.055,.010),"b9b7ae")
	box(at+Vector3(0,.975,.010),Vector3(.22,.024,.005),"6a6962")
	rod(at+Vector3(0,1.48,.0),at+Vector3(0,1.48,.012),.014,.012,"4a4a46",10)
	var x := knob*(wide*.5-.09)
	box(at+Vector3(x,.98,.004),Vector3(.055,.21,.010),"a9a79d")
	rod(at+Vector3(x,1.02,.0),at+Vector3(x,1.02,.05),.012,.012,"c4c2b8",8)
	rod(at+Vector3(x,1.02,.05),at+Vector3(x-knob*.10,1.015,.055),.011,.009,"c4c2b8",8)
	rod(at+Vector3(x,.915,.0),at+Vector3(x,.915,.014),.013,.012,"8a887e",10)
	for s: float in [.32,1.62]:
		box(at+Vector3(-knob*(wide*.5-.012),s,.004),Vector3(.020,.11,.014),"8a887e")

## 벽의 실금. 점을 이어 가늘게 긋는다.
func crack(from: Vector3,way: Vector2,long: float,seed: int,tint := "4b4038") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var last := from
	var n := maxi(4,int(long/.11))
	for i in n:
		var turn := way.rotated(rng.randf_range(-.85,.85))*long/n
		var next := last+Vector3(turn.x,turn.y,0)
		var side := Vector3(-turn.y,turn.x,0).normalized()*lerpf(.0045,.0015,float(i)/n)
		tool.set_color(Color(tint))
		quad([last-side,last+side,next+side*.8,next-side*.8],Vector3.BACK)
		last = next

## 덧바른 자리. 둘레가 고르지 않은 여덟 모 꼴이고 벽보다 조금 밝거나 어둡다.
func patch(at: Vector3,size: Vector2,seed: int,tint: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var edge := []
	for i in 11:
		var a := TAU*i/11.
		var r := rng.randf_range(.86,1.08)
		var c := Vector2(cos(a),sin(a))
		c = c/maxf(absf(c.x),absf(c.y))*lerpf(1.,.86,absf(sin(a*2.)))
		edge.append(at+Vector3(c.x*size.x*.5*r,c.y*size.y*.5*r,0))
	tool.set_color(Color(tint))
	tool.set_normal((frame.basis*Vector3.BACK).normalized())
	for i in 11:
		for p: Vector3 in [at,edge[(i+1)%11],edge[i]]:
			tool.add_vertex(frame*p)
