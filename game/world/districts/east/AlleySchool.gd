extends "res://world/districts/east/ShopKit.gd"
## 학교 난간 뒤의 유리문과 창(N128·N132). 흰 살을 촘촘히 댄 무늬 유리 너머로 주름진 회색 커튼이 비친다.
## 좌표는 AlleyRow.gd gallery()의 벽 좌표와 같고 높이만 FLOOR에서 잰다. 칸마다 다른 커튼의 주름은 지어냈다.
const FLOOR := 18.86
const SASH := "b9bcba"
const Z := .125

func build_glass(village: Node3D,house: Transform3D) -> void:
	grain = village.surface_texture("Concrete048")
	timber = village.surface_texture("Wood098")
	wall = house*Transform3D(Basis.IDENTITY,Vector3(0,FLOOR,0))
	begin(159)
	shade(0.,30.,3.6,1.3,.8)
	for i in 9:
		var x0 := 1.4+i*2.75+.24
		bay(x0,x0+2.27,i%2==0,i)
	done("AlleySchool",60.)

# 높은 칸막이 창을 얹은 두 가지 칸. dado가 참이면 아래를 시멘트 벽으로 막았다.
func bay(x0: float,x1: float,dado: bool,number: int) -> void:
	const TOP := 3.30
	const RAIL := 2.12
	if number>=4:
		wide_bay(x0,x1,number)
		return
	var c := (x0+x1)*.5
	var w := x1-x0
	var low := .98 if dado else .10
	patch("plain",Vector3(x0,.0,Z-.012),Vector3(w,0,0),Vector3(0,TOP,0),Color("232323"),.8)
	pleats(x0+.02,x1-.02,RAIL,TOP,"78726a",number)
	pleats(x0+.02,x1-.02,low,RAIL,["8f908b","989891","868983"][number%3],number+3)
	if dado:
		solid("mortar",c,low*.5,Z+.04,w,low,.12,"94928a",.008)
		solid("mortar",c,low+.01,Z+.07,w+.04,.045,.20,"a19f95",.008)
	else:
		solid("mortar",c,.05,Z+.05,w,.10,.16,"8b8980",.008)
	# 굵은 틀과 위아래를 나누는 가로대
	for y: float in [low+.05,RAIL,TOP-.04]:
		solid("bare",c,y,Z+.055,w,.070,.075,SASH,.004)
	for i in 5:
		var x := lerpf(x0+.03,x1-.03,i/4.)
		solid("bare",x,(low+TOP)*.5,Z+.055,.058 if i%2==0 else .044,TOP-low,.060,SASH,.004)
	# 유리마다 세로 한 줄과 가로 살
	for i in 4:
		var x := lerpf(x0+.03,x1-.03,(i+.5)/4.)
		solid("bare",x,(low+RAIL)*.5,Z+.050,.018,RAIL-low-.1,.024,SASH,.002)
	var rows := 3 if dado else 5
	for k in range(1,rows):
		solid("bare",c,lerpf(low+.05,RAIL,float(k)/rows),Z+.050,w-.06,.018,.024,SASH,.002)

# 골목 동쪽에서 보이는 네 칸(N126·N120). 바닥까지 내려오는 넓은 미닫이 뒤로 흰 커튼이 비친다.
func wide_bay(x0: float,x1: float,number: int) -> void:
	const TOP := 3.05
	const RAIL := 1.92
	var c := (x0+x1)*.5
	var w := x1-x0
	patch("plain",Vector3(x0,.0,Z-.012),Vector3(w,0,0),Vector3(0,TOP+.25,0),Color("3b3a36"),.8)
	solid("mortar",c,TOP+.13,Z+.05,w,.26,.14,"b7ac93",.008)
	pleats(x0+.02,x1-.02,RAIL,TOP,"b9b5a8",number)
	pleats(x0+.02,x1-.02,.10,RAIL,["c3bfb2","bdb9ad"][number%2],number+3)
	solid("mortar",c,.05,Z+.05,w,.10,.16,"9a978c",.008)
	for y: float in [.13,RAIL,TOP-.02]:
		solid("bare",c,y,Z+.055,w,.060,.075,"c6c8c5",.004)
	for i in 5:
		solid("bare",lerpf(x0+.03,x1-.03,i/4.),(.10+TOP)*.5,Z+.055,.052 if i%2==0 else .040,TOP-.10,.060,"c6c8c5",.004)
	solid("bare",c,.92,Z+.050,w-.06,.032,.030,"c6c8c5",.002)

# 무늬 유리 너머로 흐리게 보이는 커튼 주름
func pleats(x0: float,x1: float,y0: float,y1: float,tint: String,number: int) -> void:
	var paint := Color(tint)
	var x := x0
	while x<x1-.001:
		var wide := minf(.055+.035*absf(sin(x*11.+number*2.)),x1-x)
		for half in 2:
			var a := x+wide*.5*half
			var tone := paint.darkened(.05+.12*dice.randf()) if half==0 else paint.darkened(.30+.14*dice.randf())
			patch("cloth",Vector3(a,y0,Z+(.0 if half==0 else .012)),Vector3(wide*.5,0,.012 if half==0 else -.012),Vector3(0,y1-y0,0),tone,1.5)
		x += wide
