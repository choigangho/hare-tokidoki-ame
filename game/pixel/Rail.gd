extends RefCounted
# 철길: 레일과 침목, 전철 기둥과 전차선, 길가의 울타리. 큰길 북쪽 가장자리를 따라가는 점들만 주면 어디든 놓인다.
# 치수는 본편 Tracks.gd 를 따른다(레일 사이 1.067 m, 침목 0.6 m).
const TRACKS := [[3.35,.60],[6.95,.76]]      # 길가 선에서 두 선로까지의 거리와 높이
var town: Control
var kit: RefCounted

# ps 를 옆으로 far 만큼 민 자리. 점마다 앞뒤 방향의 가운데를 쓴다
func aside(ps: Array,far: float,up := 0.) -> Array:
	var out := []
	for i in ps.size():
		var d: Vector3 = ps[mini(i+1,ps.size()-1)]-ps[maxi(i-1,0)]
		d.y = 0.
		out.append(ps[i]+d.normalized().cross(Vector3.DOWN)*far+Vector3.UP*up)
	return out

func bar(title: String,a: Vector3,b: Vector3,wide: float,high: float) -> void:
	var x := (b-a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	var y := z.cross(x)
	var long := a.distance_to(b)
	for k: Array in [[z,y,wide,high],[-z,y,wide,high],[y,-z,high,wide]]:
		var r: Vector3 = x if (k[1] as Vector3).cross(x).dot(k[0])<0. else -x
		town.face(title,(a if r==x else b)+k[0]*k[2]*.5+k[1]*k[3]*.5,r,-k[1],Vector2(long,k[3]))

func build(ps: Array,plot: Callable) -> void:
	kit = load("res://pixel/Kit.gd").new()
	kit.town = town
	kit.right = Vector3.RIGHT
	for i in ps.size()-1:
		plot.call(ps[i])
		var run: Array = [ps[i],ps[i+1]]
		for t: Array in TRACKS:
			var a: Vector3 = aside(ps,t[0],t[1])[i]
			var b: Vector3 = aside(ps,t[0],t[1])[i+1]
			var x := (b-a).normalized()
			var z := x.cross(Vector3.UP).normalized()
			for s: float in [-.5335,.5335]:
				bar("rl_steel",a+z*s+Vector3.UP*.13,b+z*s+Vector3.UP*.13,.075,.14)
				bar("rl_crown",a+z*s+Vector3.UP*.205,b+z*s+Vector3.UP*.205,.062,.012)
			var n := maxi(1,roundi(a.distance_to(b)/.6))
			for j in n: bar("rl_tie",a.lerp(b,(j+.5)/n)-z*1.04+Vector3.UP*.02,a.lerp(b,(j+.5)/n)+z*1.04+Vector3.UP*.02,.21,.10)
	# 전철 기둥: 길 쪽은 격자 철탑, 맞은편은 가는 기둥. 가로보가 두 선로를 건넌다
	var long := 0.
	var next := 22. if town.quiet else 9.      # 한적한 길에서는 육교의 둥근 데를 기둥이 비켜 선다
	var last := []
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ps.size()-1:
		var w: float = ps[i].distance_to(ps[i+1])
		if long+w>=next:
			var here := frame(aside(ps,1.45,.40)[i],aside(ps,8.75,.62)[i],plot)
			for k in here.size():
				if not last: continue
				if town.quiet and last[k].x<-13.3 and here[k].x>-13.3:      # 육교 밑으로는 낮춰 지난다. 위쪽 급전선은 이 사이를 비운다
					if k<2: continue
					var low: Vector3 = last[k].lerp(here[k],(-13.3-last[k].x)/(here[k].x-last[k].x))
					low.y = 4.95 if k%2 else 5.25
					town.wire(tool,last[k],low,.02)
					town.wire(tool,low,here[k],.02)
				else: town.wire(tool,last[k],here[k],.42 if k<2 else .04)
			last = here
			next += 27.
		long += w
	var node := MeshInstance3D.new()
	node.name = "rail_wires"
	node.mesh = tool.commit()
	node.material_override = town.thin(0,Color("0b0a14"))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	town.street.add_child(node)

func frame(a: Vector3,b: Vector3,plot: Callable) -> Array:
	const HIGH := 7.6
	plot.call(a)
	var z := (b-a)
	z.y = 0.
	z = z.normalized()
	var x := z.cross(Vector3.UP)
	kit.turn("vg_pole",a,[[.30,.0],[.30,.40],[-.5,.44]],8)
	for i in 4:
		var c: Vector3 = (x if i in [0,1] else -x)*.17+(z if i in [1,2] else -z)*.17
		var e: Vector3 = (x if i in [3,0] else -x)*.17+(z if i in [0,1] else -z)*.17
		bar("rl_steel",a+c,a+c+Vector3(.001,HIGH,0),.05,.05)
		for k in 14: bar("rl_steel",a+(c if k%2 else e)+Vector3.UP*HIGH*k/14.,a+(e if k%2 else c)+Vector3.UP*HIGH*(k+1)/14.,.026,.026)
	kit.turn("rl_steel",b,[[HIGH-.6,.0],[HIGH-.6,.085],[-.5,.10]],8)
	var top := a.y+5.95
	for y: float in [top,top+.52]: bar("rl_steel",Vector3(a.x,y,a.z),Vector3(b.x,y,b.z),.07,.07)
	for k in 12:
		var p := Vector3(a.x,top+.52*(k%2),a.z).lerp(Vector3(b.x,top+.52*(k%2),b.z),k/12.)
		var q := Vector3(a.x,top+.52*((k+1)%2),a.z).lerp(Vector3(b.x,top+.52*((k+1)%2),b.z),(k+1)/12.)
		bar("rl_steel",p,q,.035,.035)
	var ends := []
	for s: float in [-.5,.5]:      # 머리 위의 급전선
		var p: Vector3 = a+Vector3.UP*(HIGH-.25)+z*s*1.5
		bar("rl_steel",a+Vector3.UP*(HIGH-.32),p-Vector3.UP*.07,.05,.05)
		kit.turn("pz_ivory",p,[[.16,.0],[.16,.045],[.10,.06],[.05,.045],[.0,.055],[.0,.0]],7)
		ends.append(p+Vector3.UP*.16)
	for t: Array in TRACKS:      # 선로 위로 드리운 가선
		var m: Vector3 = a+z*(float(t[0])-1.45)
		m.y = top
		bar("rl_steel",m,m+Vector3(.001,-.40,0),.03,.03)
		kit.turn("pz_ivory",m-Vector3.UP*.52,[[.16,.0],[.16,.04],[.08,.055],[.0,.04],[.0,.0]],7)
		ends.append(m-Vector3.UP*.55)
		ends.append(m-Vector3.UP*1.05)
		bar("rl_steel",m-Vector3.UP*.55,m-Vector3(.001,1.05,0),.018,.018)
	return ends
