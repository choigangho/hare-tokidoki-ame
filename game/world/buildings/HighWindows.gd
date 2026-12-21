extends "res://world/buildings/Shop.gd"
## B2354. 해협 계단 위 도로에서 바로 보이는 2층 북서벽.
const DARK := "463933"
const BOARD := "785647"
const TRIM := "615045"
const METAL := "596360"
var pavement: Material
var windows := preload("res://world/buildings/AlleyWindow.gd").new()

func part_material(tint: String) -> Material:
	if tint=="817e74":
		return pavement
	if tint in [BOARD,TRIM,DARK]:
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D,concrete: Material) -> void:
	pavement = concrete
	var west := Vector3(-9.53,0,8.57).normalized()
	transform = Transform3D(Basis(west,Vector3.UP,west.cross(Vector3.UP)),Vector3(118.94,25.55,-81.52))
	timber = wood
	# 찻길과 붙는 구간만 판벽을 두르고 옹벽이 꺾이는 곳에서 마친다.
	piece(Vector3(5.13,3.98,.018),Vector3(10.26,1.54,.048),DARK)
	for i in 57:
		piece(Vector3(.09+i*.18,3.98,.05),Vector3(.174,1.54,.039),TRIM if i%7 in [1,4] else BOARD)
	piece(Vector3(5.13,4.75,.045),Vector3(10.27,.072,.114),DARK)
	piece(Vector3(5.13,4.793,.058),Vector3(10.29,.017,.135),METAL,Basis(Vector3.RIGHT,.15))
	for x: float in [.045,3.54,7.24,10.21]:
		piece(Vector3(x,4.52,.041),Vector3(.092,2.54,.071),TRIM)
	windows.wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	windows.panes.begin(Mesh.PRIMITIVE_TRIANGLES)
	light(1.76,2.38,true)
	light(5.04,1.42,false)
	light(8.84,1.68,false)
	add_child(windows.finish())
	utility_wall()
	drain()
	flowers()
	finish_parts()
	for node: GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end = 52.
		node.visibility_range_end_margin = 5.

func light(x: float,w: float,screen: bool) -> void:
	var y := 5.212
	piece(Vector3(x,y,.032),Vector3(w+.106,.733,.079),DARK)
	windows.panel(x,y,.074,w,.63,x*.1,4)
	for side: float in [-1.,1.]:
		var z := .09+side*.008
		for edge: float in [-1.,1.]:
			windows.bar(x+side*w*.25,y+edge*.30,z,w*.5,.032,.026,"938c7d")
			windows.bar(x+side*(w*.25+edge*(w*.25-.014)),y,z,.028,.59,.024,"81786b")
	piece(Vector3(x,4.866,.087),Vector3(w+.18,.057,.186),TRIM)
	piece(Vector3(x,5.61,.137),Vector3(w+.28,.032,.294),METAL,Basis(Vector3.RIGHT,.19))
	piece(Vector3(x,5.562,.278),Vector3(w+.29,.048,.023),METAL)
	if screen:
		# 두 장을 서로 다른 높이로 걷어 올린다.
		for side: float in [-1.,1.]:
			var at := x+side*w*.25
			var drop := .68 if side<0 else .435
			windows.panel(at,5.53-drop*.5,.184,w*.5-.022,drop,.45,2)
			for top: float in [5.53,5.53-drop]:
				windows.bar(at,top,.184,w*.5-.01,.033,.042,"946339")
			for offset: float in [-.47,-.16,.16,.47]:
				windows.bar(at+offset,5.555-drop*.5,.19,.009,drop+.07,.01,"65442c")
	else:
		for h: float in [5.,5.426]:
			piece(Vector3(x,h,.138),Vector3(w+.08,.032,.083),DARK)
		var count := ceili(w/.108)
		for i in count+1:
			piece(Vector3(x+w*(float(i)/count-.5),y,.18),Vector3(.024,.661,.033),TRIM)

# 낮은 담 너머로 보이는 서쪽 끝. N284의 환기구와 작은 계량기, 노출 배관.
func utility_wall() -> void:
	for x: float in [10.74,11.83,12.45]:
		piece(Vector3(x,4.22,.028),Vector3(.41,.69,.085),METAL)
		piece(Vector3(x,4.22,.076),Vector3(.352,.632,.021),"283539")
		piece(Vector3(x,4.856,.057),Vector3(.275,.218,.101),TRIM)
		for i in 5:
			piece(Vector3(x,4.78+i*.039,.132),Vector3(.292,.018,.086),"98775b",Basis(Vector3.RIGHT,.32))
	var tubes := {}
	for x: float in [11.39,11.51]:
		tube(tubes,Vector3(x,3.766,.087),.014,1.05,METAL)
		for h: float in [3.56,4.09]:
			piece(Vector3(x,h,.046),Vector3(.048,.031,.114),METAL)
	piece(Vector3(11.45,4.32,.098),Vector3(.214,.181,.137),"929790")
	piece(Vector3(11.45,4.344,.172),Vector3(.137,.049,.014),"283539")
	tube(tubes,Vector3(11.04,4.285,.131),.056,2.61,METAL)
	for h: float in [3.57,4.81,5.47]:
		tube(tubes,Vector3(11.04,h,.131),.063,.044,"929790")
		piece(Vector3(11.04,h,.066),Vector3(.036,.04,.131),METAL)
	tube(tubes,Vector3(11.04,5.605,.131),.098,.035,"929790")
	finish_tubes(tubes,10)

func drain() -> void:
	# 물받이에서 판벽 물끊기 바깥으로 빼고 배수 덮개에 묻는다.
	var tubes := {}
	var x := .241
	tube(tubes,Vector3(x,5.775,.138),.077,.105,METAL)
	tube(tubes,Vector3(x,4.635,.19),.042,2.08,METAL)
	tube(tubes,Vector3(x,5.712,.164),.042,.121,METAL,0.,-.55)
	for h: float in [3.81,4.93,5.58]:
		tube(tubes,Vector3(x,h,.19),.049,.036,"85877d")
		piece(Vector3(x,h,.091),Vector3(.114,.041,.183),METAL)
	finish_tubes(tubes)
	# 도로의 종단 경사를 따라 콘크리트 덮개와 철제 격자를 잇는다.
	var levels := [3.66,3.72,3.81,3.89,3.99,4.10,4.19,4.28,4.38,4.48,4.57,4.59]
	for i in 11:
		var length := 1. if i<10 else .26
		var rise: float = levels[i+1]-levels[i]
		var axes := Basis(Vector3.BACK,atan2(rise,length))
		var mid := Vector3(i+length*.5,(levels[i]+levels[i+1])*.5,.256)
		var width := Vector2(length,rise).length()
		piece(mid-Vector3.UP*.047,Vector3(width,.11,.302),"383936",axes)
		# 2층 벽과 아스팔트 사이에 흙이 비치지 않게 덮개 옆을 메운다.
		var apron := .5
		piece(mid+Vector3.BACK*(.148+apron*.5)-Vector3.UP*.029,Vector3(width+.004,.106,apron),"817e74",axes)
		var slots := 1 if i==10 else 2
		var step := width/slots
		for j in slots:
			var base := mid+axes.x*(step*(j+.5)-width*.5)
			if j==1 and i in [2,8]:
				for side: float in [-1.,1.]:
					piece(base+Vector3.BACK*.133*side,Vector3(step-.008,.05,.034),METAL,axes)
				for k in 13:
					piece(base+axes.x*(k-6)*step/13.,Vector3(.014,.05,.24),METAL,axes)
			else:
				piece(base,Vector3(step-.007,.049,.301),"8b8980" if i%3 else "93928b",axes)
				if i<10 and i+j>0:
					piece(base+axes.x*.167+axes.y*.025,Vector3(.037,.002,.096),"383936",axes)

func flowers() -> void:
	var pot := HareBorder.new().build(true)
	for site: Vector3 in [Vector3(.69,3.708,.73),Vector3(1.13,3.747,.91),Vector3(1.51,3.778,.59)]:
		var node := MeshInstance3D.new()
		node.mesh = pot
		node.position = Vector3(site.x,site.y,.266)
		node.rotation.y = site.x*5.
		node.scale = Vector3.ONE*site.z
		add_child(node)
