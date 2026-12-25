extends "res://world/districts/east/ShopKit.gd"
## 보도 차양의 동쪽 끝. 분홍 골함석 앞판과 샛길을 보는 끝면, 밑면의 철골과 매달린 작은 간판.
## 사진(N282 H180, N303 H135·H180)에서 옮겼다. 잎 모양 간판의 글자와 매단 간판의 말은 지어냈다.
## 좌표는 TrackGarden.gd와 같다. x는 샛길 쪽, -z는 차도 쪽이다.
const FALL := .058
const LOW := 3.58
const HIGH := 4.60
const FRONT := -4.73
const BACK := 1.45
const PINK := "cdbfc4"
const STEEL_TINT := "5a4b43"

var joint := 0.
var tip := 0.

func stand(cement: Texture2D,wood: Texture2D,from: float,to: float) -> void:
	grain = cement
	timber = wood
	load_type()
	joint = from
	tip = to
	begin(303)
	front()
	done("CanopyFront_",130.)
	side()
	done("CanopySide_",130.)
	underneath()
	hoop()
	boards_below()
	done("CanopyUnder_",70.)
	wall = Transform3D.IDENTITY

# 차도에서 본 앞판. 오른쪽(서쪽)으로 갈수록 높아진다.
func front() -> void:
	var lean := atan(FALL)
	var run := (tip-joint)/cos(lean)
	wall = Transform3D(Basis(Vector3.UP,PI)*Basis(Vector3.BACK,lean),Vector3(tip,LOW-(tip-joint)*FALL,FRONT))
	ribbed([0.,run,0.,HIGH-LOW],.073,PINK)
	solid("plain",run*.5,.51,.035,run,1.0,.03,"8d8286",.002)
	for y: float in [.0,HIGH-LOW]:
		solid("tin",run*.5,y,.05,run+.03,.06,.15,"b0a2a2",.008)
	# 이어 붙인 자리의 덧판과 빗물이 샌 자리
	for x: float in [2.42,4.86,7.30,9.75]:
		solid("tin",x,.51,.080,.055,.98,.010,"bcaeb2",.003)
	ledge(0,run,1.0,.5,.35)

func side() -> void:
	wall = Transform3D(Basis(Vector3(0,0,-1),Vector3.UP,Vector3(1,0,0)),Vector3(tip,LOW-(tip-joint)*FALL,0))
	var a := -BACK
	var c := -FRONT+.07
	ribbed([a,c,0.,HIGH-LOW],.030,PINK)
	solid("plain",(a+c)*.5,.51,-.005,c-a,1.0,.03,"8d8286",.002)
	for y: float in [.0,HIGH-LOW]:
		solid("tin",(a+c)*.5,y,.01,c-a+.03,.06,.12,"b0a2a2",.008)
	solid("tin",c-.02,.51,.02,.07,1.02,.09,"b9abaf",.008)
	leaf(1.62)

# 잎 모양 간판. 노란 바탕이 끝으로 갈수록 붉어지고 왼쪽에 단풍잎이 붙었다.
func leaf(x: float) -> void:
	for item: Array in [[1.50,.50,.050,"b65c22"],[1.46,.465,.062,"dc9a35"],[1.12,.36,.068,"e8bd4c"]]:
		var ring := []
		for i in 40:
			var t := TAU*i/40
			var q := Vector2(cos(t),sin(t))
			ring.append(Vector3(x+q.x*float(item[0]),.51+signf(q.y)*pow(absf(q.y),1.35)*float(item[1])+.05*q.x,item[2]))
		var mid := Vector3(x,.51,item[2])
		for i in 40:
			var p: Vector3 = ring[i]
			var q: Vector3 = ring[(i+1)%40]
			quad("plain",[mid,p,q,mid],[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],[Vector2.ZERO,Vector2(p.x,p.y),Vector2(q.x,q.y),Vector2.ZERO],Color(item[3]))
			var out := Vector3(q.y-p.y,p.x-q.x,0).normalized()
			quad("plain",[q-Vector3.BACK*.035,q,p,p-Vector3.BACK*.035],[out,out,out,out],[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO],Color(item[3]).darkened(.3))
	var core := Vector3(x-1.10,.50,.078)
	for i in 5:
		var t := PI*.5+(i-2)*.80
		var way := Vector3(cos(t),sin(t),0)
		var off := Vector3(-way.y,way.x,0)
		var reach := .33-.045*absf(i-2.)
		quad("plain",[core-way*.05,core+way*reach*.45-off*.075,core+way*reach,core+way*reach*.45+off*.075],
			[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO],Color("a8281f"))
	solid("plain",core.x,core.y-.20,.078,.02,.24,.006,"7d2a1c",.001)
	block("ゆうなぎ食堂",x+.16,.47,.086,.215,"2a1a12",5)
	block("お食事・定食",x+.12,.725,.086,.105,"5c2415",3)

func under(x: float) -> float:
	return 3.73-(x-joint)*FALL

# 밑면. 골함석을 받치는 각관과 벽 쪽 도리, 형광등 자리.
func underneath() -> void:
	wall = Transform3D.IDENTITY
	var lean := Basis(Vector3.BACK,-atan(FALL))
	var mid := (joint+tip)*.5
	var run := (tip-joint)/cos(atan(FALL))
	var deep := BACK-FRONT
	solid("tin",mid,under(mid)+.06,(BACK+FRONT)*.5,run,.07,deep,"4d403a",.004,lean)
	# 길이 방향의 골
	var z := FRONT+.12
	while z<BACK:
		solid("tin",mid,under(mid)+.012,z,run,.028,.045,"57483f",.006,lean)
		z += .152
	for i in 13:
		var x := joint+.30+i*.915
		if x<tip-.06:
			solid("tin",x,under(x)-.035,(BACK+FRONT)*.5,.045,.07,deep-.06,STEEL_TINT,.004)
	for at: float in [FRONT+.16,-2.2,-.1]:
		solid("tin",mid,under(mid)-.105,at,run-.05,.075,.05,STEEL_TINT,.004,lean)
	# 기둥 위의 받침살
	pipe([Vector3(tip-.02,2.35,FRONT+.06),Vector3(tip-.02,under(tip)-.08,FRONT+.72)],.018,STEEL_TINT,"tin",8)
	pipe([Vector3(tip-.05,2.35,FRONT+.06),Vector3(tip-.72,under(tip-.72)-.08,FRONT+.06)],.018,STEEL_TINT,"tin",8)
	for x: float in [32.2,35.9,39.4]:
		var y := under(x)-.17
		solid("bare",x,y,-2.9,.10,.055,1.28,"d9d6cb",.01)
		solid("bare",x,y-.045,-2.9,.034,.034,1.18,"efeee6",.012)

# 차양 끝 기둥에 덧댄 붉은 장대. 끝에 깃발을 걸던 고리가 남아 있다.
func hoop() -> void:
	var foot := Vector3(tip+.13,0,FRONT-.02)
	const RED := "8c4234"
	pipe([foot+Vector3.UP*.02,foot+Vector3.UP*3.0],.038,RED,"tin",12)
	pipe([foot+Vector3.UP*2.95,foot+Vector3.UP*5.05],.030,RED,"tin",12)
	solid("tin",foot.x,2.97,foot.z,.10,.07,.10,"6d3328",.02)
	for y: float in [.42,1.6,2.7,3.95]:
		solid("steel",foot.x-.07,y,foot.z+.01,.24,.035,.05,"77716a",.005)
	var ring := []
	for i in 25:
		var t := -PI*.5+TAU*i/24
		ring.append(foot+Vector3(cos(t)*.15,5.42+sin(t)*.37,0))
	pipe(ring,.017,RED,"tin",8,.001)

# 밑면에 매달린 가게 이름판. 걷는 사람이 읽도록 길과 직각으로 걸었다.
func boards_below() -> void:
	for item: Array in [[39.35,"定食","ゆうなぎ","eae5d6","8e3a22"],[36.0,"くだもの","坂の実","e6e4da","25504a"],[31.6,"花","雨あがり","e9e5da","315c59"]]:
		var x: float = item[0]
		var y := under(x)-.42
		solid("plain",x,y,-2.05,.075,.40,.78,item[3],.010)
		for side_y: float in [-.205,.205]:
			solid("tin",x,y+side_y,-2.05,.085,.022,.80,"6b645b",.003)
		for z: float in [-2.34,-1.76]:
			pipe([Vector3(x,y+.2,z),Vector3(x,under(x)-.02,z)],.007,"4b4742","steel",6)
		for way: float in [-1.,1.]:
			for line: Array in [[item[1],-.045,.20],[item[2],.125,.085]]:
				var label := block(line[0],x+way*.044,y+line[1],-2.05,line[2],item[4],4)
				label.rotation.y = way*PI*.5
