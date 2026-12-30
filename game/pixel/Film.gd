extends RefCounted
## 영상 찍기. 토막마다 [시각, 눈 자리, 보는 자리] 를 이어 걷고, 문과 방은 놀 때와 똑같이 스스로 움직인다.
const TAKES := {
	# 상점가 어귀에서 동상 곁을 지나 거리로 들어간다
	"statue":[[0.,Vector3(-40.6,1.6,.9),Vector3(-36.6,1.75,-3.1)],[3.,Vector3(-38.9,1.6,-.1),Vector3(-36.5,1.8,-3.3)],[5.6,Vector3(-37.6,1.62,-.95),Vector3(-36.5,1.86,-3.35)],[8.4,Vector3(-36.3,1.62,-1.05),Vector3(-36.5,1.88,-3.35)],[11.,Vector3(-35.1,1.62,-.95),Vector3(-36.45,1.86,-3.35)],[13.,Vector3(-34.1,1.6,-.6),Vector3(-35.1,1.95,-3.6)],[15.,Vector3(-33.,1.6,-.5),Vector3(-27.5,2.4,.2)],[17.,Vector3(-31.6,1.6,-.6),Vector3(-22.,2.3,.4)]],
	"fan":[[0.,Vector3(17.30,1.60,1.50),Vector3(16.05,4.10,3.70)],[2.5,Vector3(16.75,3.00,2.35),Vector3(16.05,3.95,3.70)],[6.,Vector3(16.45,3.45,2.45),Vector3(16.05,3.93,3.70)]],      # 꼬치구이집 송풍기를 가까이서
	# 노을 진 입구에서 라멘집 앞까지, 문간에서 한 걸음 물러났다가 안쪽 끝까지 한 번에
	"enter":[[0.,Vector3(-38.6,1.6,-1.2),Vector3(-27.,3.4,1.8)],[3.6,Vector3(-33.,1.6,-1.),Vector3(-25.8,2.9,3.6)],[6.4,Vector3(-28.9,1.6,-.7),Vector3(-26.4,2.7,4.2)],[8.4,Vector3(-27.2,1.6,.4),Vector3(-26.7,2.,4.6)],[10.2,Vector3(-26.9,1.6,1.9),Vector3(-26.85,1.5,6.)],[11.6,Vector3(-26.85,1.6,3.1),Vector3(-26.85,1.42,8.)],[13.2,Vector3(-26.85,1.6,4.5),Vector3(-26.8,1.42,9.)],
		[14.6,Vector3(-26.85,1.6,5.15),Vector3(-26.8,1.42,9.)],[16.2,Vector3(-26.85,1.6,4.42),Vector3(-26.8,1.42,9.)],[17.,Vector3(-26.85,1.6,4.4),Vector3(-26.8,1.42,9.)],[18.8,Vector3(-26.95,1.6,5.2),Vector3(-26.6,1.42,9.5)],[20.4,Vector3(-27.3,1.6,5.9),Vector3(-26.,1.45,9.2)],[21.8,Vector3(-27.4,1.58,6.25),Vector3(-25.3,1.58,7.7)],[24.2,Vector3(-27.4,1.58,6.32),Vector3(-25.3,1.68,7.)],[26.,Vector3(-27.4,1.58,6.32),Vector3(-25.1,1.6,5.75)],[28.4,Vector3(-27.4,1.58,6.34),Vector3(-25.1,1.6,5.7)],[29.8,Vector3(-27.38,1.58,6.6),Vector3(-25.6,1.5,7.)],
		[31.6,Vector3(-27.32,1.6,7.4),Vector3(-26.5,1.35,11.)],[34.,Vector3(-27.3,1.55,8.6),Vector3(-26.8,1.25,12.)],[36.4,Vector3(-27.3,1.55,8.8),Vector3(-26.8,1.25,12.)]],
	# 골목 계단을 올라 음악다방으로. 문간의 어둠에서 스피커 앞을 지나 창가까지 걸어가 돌아본다
	"uta":[[0.,Vector3(-33.2,1.6,-.2),Vector3(-28.9,2.6,4.4)],[3.2,Vector3(-30.4,1.6,2.3),Vector3(-29.3,2.5,6.)],[4.8,Vector3(-29.4,1.6,4.2),Vector3(-29.35,3.,9.)],[10.4,Vector3(-29.35,5.,8.7),Vector3(-29.1,5.1,12.)],[12.,Vector3(-29.3,5.1,9.28),Vector3(-26.6,5.05,9.4)],[14.,Vector3(-29.2,5.1,9.3),Vector3(-26.6,5.05,9.4)],[16.6,Vector3(-27.9,5.1,9.35),Vector3(-25.,5.,8.9)],[19.4,Vector3(-26.8,5.1,9.2),Vector3(-24.6,4.8,8.2)],
		[22.6,Vector3(-26.2,5.1,9.1),Vector3(-25.6,4.7,5.)],[25.4,Vector3(-26.,5.1,8.4),Vector3(-26.4,4.6,4.8)],[29.,Vector3(-25.8,5.1,6.4),Vector3(-27.6,4.5,5.4)],[31.6,Vector3(-25.75,5.1,5.3),Vector3(-24.4,4.7,7.8)],[34.6,Vector3(-25.85,5.1,4.95),Vector3(-26.1,4.65,10.5)],[39.,Vector3(-25.85,5.1,4.9),Vector3(-26.1,4.65,10.5)]],
	# 오뎅집 천을 걷고 들어갔다가, 안에서 다시 걷고 나온다
	"noren":[[0.,Vector3(4.9,1.6,1.7),Vector3(5.6,1.8,4.2)],[2.2,Vector3(5.5,1.6,2.85),Vector3(5.57,1.68,5.)],[3.6,Vector3(5.57,1.6,3.4),Vector3(5.6,1.62,6.)],[6.2,Vector3(5.57,1.6,4.2),Vector3(5.8,1.55,7.)],[8.,Vector3(5.57,1.6,5.1),Vector3(6.6,1.4,7.4)],[10.2,Vector3(5.5,1.6,5.8),Vector3(7.3,1.25,7.2)],[12.2,Vector3(5.45,1.6,6.),Vector3(7.1,1.5,4.9)],[13.6,Vector3(5.5,1.6,5.6),Vector3(5.57,1.6,3.)],[16.4,Vector3(5.57,1.6,4.2),Vector3(5.5,1.6,1.)],[18.6,Vector3(5.57,1.6,3.1),Vector3(5.2,1.7,-1.)],[20.2,Vector3(5.5,1.6,2.5),Vector3(5.,1.8,-2.)]],
	"noren_ramen":[[0.,Vector3(-27.2,1.6,1.3),Vector3(-26.85,1.9,4.6)],[2.4,Vector3(-26.9,1.6,2.85),Vector3(-26.85,1.65,6.)],[3.8,Vector3(-26.85,1.6,3.4),Vector3(-26.85,1.6,7.)],[6.4,Vector3(-26.85,1.6,4.2),Vector3(-26.8,1.5,8.)],[8.2,Vector3(-26.9,1.6,5.2),Vector3(-26.7,1.42,9.)],[10.,Vector3(-27.,1.6,5.6),Vector3(-26.6,1.42,9.)]],
	# 나오면서 돌아보면 물러난 만큼 다시 그림이 된다
	"leave":[[0.,Vector3(-27.3,1.6,6.2),Vector3(-26.8,1.5,0.)],[2.4,Vector3(-26.9,1.6,4.2),Vector3(-26.9,1.7,-2.)],[4.4,Vector3(-26.7,1.6,1.9),Vector3(-27.6,1.8,-4.)],[6.2,Vector3(-26.4,1.6,.5),Vector3(-31.,2.,1.4)],[8.2,Vector3(-26.4,1.6,-.6),Vector3(-26.6,2.3,4.2)],[12.,Vector3(-26.2,1.6,-1.),Vector3(-26.5,2.7,4.2)]]}
const LENS := {"statue":52.}      # 화각. 안 적으면 66
var rate := 15.      # 1초에 몇 장. shoot.py film 의 --fps 로 바꾼다

func spline(a: Vector3,b: Vector3,c: Vector3,d: Vector3,t0: float,t1: float,t2: float,t3: float,t: float) -> Vector3:
	# 시각이 고르지 않은 점들 사이를 튀지 않게 잇는다.
	var u := (t-t1)/(t2-t1)
	var m1 := (c-a)/maxf(t2-t0,.001)*(t2-t1)
	var m2 := (d-b)/maxf(t3-t1,.001)*(t2-t1)
	return b*(2.*u*u*u-3.*u*u+1.)+m1*(u*u*u-2.*u*u+u)+c*(-2.*u*u*u+3.*u*u)+m2*(u*u*u-u*u)

func place(town: Control,take: Array,t: float) -> void:
	var k := 0
	while k<take.size()-2 and t>take[k+1][0]:
		k += 1
	var a: Array = take[maxi(k-1,0)]
	var b: Array = take[k]
	var c: Array = take[k+1]
	var d: Array = take[mini(k+2,take.size()-1)]
	var at := spline(a[1],b[1],c[1],d[1],a[0],b[0],c[0],d[0],t)
	var to := spline(a[2],b[2],c[2],d[2],a[0],b[0],c[0],d[0],t)
	var pace: float = ((c[1]-b[1]) as Vector3).length()/(c[0]-b[0])
	at.y += .018*sin(t*TAU*1.7)*clampf(pace,0.,1.)
	town.eye.fov = lens
	var low: float = town.bowed(at)
	at.y -= .12*low
	town.eye.position = at
	town.eye.look_at(to)
	town.eye.rotation.x -= .10*low

# 거리에서 옮긴 집은 영상 길도 같은 만큼 옮긴다(Street.gd 의 MOVED)
var lens := 66.

func moved(take: Array,x: float) -> Array:
	return take.map(func(k: Array) -> Array: return [k[0],k[1]+Vector3(x,0,0),k[2]+Vector3(x,0,0)])

func play(town: Control,folder: String,title: String,from: int,to: int,every := 1) -> void:
	# 가게 파일에 const FILM := {"clock":시각,"take":[[시각, 눈, 보는 자리], …]} 이 있으면 그 가게 이름으로 찍는다.
	var shop_: Node3D = null if title in TAKES else town.shop_of(title)
	var own: Dictionary = shop_.get_script().get_script_constant_map().get("FILM",{}) if shop_ else {}
	var take: Array = moved(own.take,town.drift(shop_.get_script())) if own else TAKES[title]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):
			rate = float(arg.trim_prefix("--fps="))
	lens = LENS.get(title,66.)
	var last := mini(to,int(take[-1][0]*rate))
	town.clock = {"enter":10.3,"leave":47.,"uta":20.,"noren":20.,"noren_ramen":10.3}.get(title,own.get("clock",0.))
	if title=="leave":
		for shop: Node3D in town.shops:
			if shop.trade=="ramen":
				shop.gap = 1.
				shop.spread = 1.
	RenderingServer.render_loop_enabled = false
	for i in last:
		place(town,take,i/rate)
		if i>=from and (i-from)%every==0:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			if i>from:
				town.get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg"%[folder,title,i],.95)
			RenderingServer.render_loop_enabled = every==1
		else:
			await town.get_tree().process_frame
