extends RefCounted
## 영상 찍기. 토막마다 [시각, 눈 자리, 보는 자리] 를 이어 걷고, 문과 방은 놀 때와 똑같이 스스로 움직인다.
const TAKES := {
	# X 비교 영상: 실사판과 같은 길(공유 폴더의 arcade_camera_path.json). 어귀 밖에서 라멘집 앞까지 8.4초, 큰길을 따라 13초
	"x_enter":[[0.,Vector3(-38.6,1.6,-1.2),Vector3(-27.,3.4,1.8)],[3.6,Vector3(-33.,1.6,-1.),Vector3(-25.8,2.9,3.6)],[6.4,Vector3(-28.9,1.6,-.7),Vector3(-26.4,2.7,4.2)],[8.4,Vector3(-27.2,1.6,.4),Vector3(-26.7,2.,4.6)],[10.2,Vector3(-26.9,1.6,1.9),Vector3(-26.85,1.5,6.)]],
	"x_walk":[[0.0,Vector3(-37.9,1.6,0.8),Vector3(-25,3.5,0.75)],[3.0,Vector3(-34.6,1.6,0.6),Vector3(-21,3.1,0.5)],[6.0,Vector3(-31.4,1.6,0.4),Vector3(-17.5,2.8,0.4)],[9.0,Vector3(-27.1,1.6,0.4),Vector3(-13,2.5,0.4)],[13.0,Vector3(-21.3,1.6,0.4),Vector3(-7,2.2,0.4)]],
	# 시장 안을 오가는 사람들(Passers.gd). 천천히 걷다가 멈춰 서서 본다
	"folk":[[0.,Vector3(-21.4,1.58,.9),Vector3(-11.,1.42,.3)],[4.,Vector3(-19.6,1.58,.8),Vector3(-9.,1.40,.2)],[7.,Vector3(-18.8,1.58,.9),Vector3(-8.,1.38,0.)]],
	"folk_photo":[[0.,Vector3(-32.3,1.5,2.5),Vector3(-37.2,1.35,-.9)],[8.,Vector3(-33.1,1.5,2.7),Vector3(-37.2,1.35,-.9)]],
	"folk_meet":[[0.,Vector3(-13.3,1.52,-1.9),Vector3(-8.6,1.12,1.3)],[8.,Vector3(-12.5,1.52,-2.1),Vector3(-8.4,1.12,1.3)]],
	"folk_day":[[0.,Vector3(-11.2,1.55,-1.9),Vector3(-14.7,1.15,2.8)],[4.,Vector3(-11.4,1.55,-1.9),Vector3(-14.2,1.15,2.2)],[9.5,Vector3(-12.3,1.50,-1.7),Vector3(-10.5,1.18,1.5)],[17.5,Vector3(-11.9,1.50,-1.6),Vector3(-10.4,1.18,1.5)],[21.5,Vector3(-9.6,1.52,-1.7),Vector3(-6.6,1.15,1.6)],[27.5,Vector3(-7.4,1.55,-1.7),Vector3(-3.5,1.15,2.6)]],
	"folk_water":[[0.,Vector3(-10.9,1.45,-1.0),Vector3(-8.5,1.05,1.9)],[16.,Vector3(-10.5,1.45,-1.1),Vector3(-8.1,1.05,1.9)]],
	"folk_nap":[[0.,Vector3(36.7,1.30,9.7),Vector3(35.3,.85,12.6)],[10.,Vector3(36.5,1.30,9.9),Vector3(35.3,.85,12.6)]],
	"folk_rain":[[0.,Vector3(-23.6,1.58,-1.3),Vector3(-29.,1.40,.9)],[6.,Vector3(-23.9,1.58,-1.3),Vector3(-29.4,1.40,.8)]],
	"folk_yard":[[0.,Vector3(24.8,1.58,.9),Vector3(35.,1.42,.3)],[4.,Vector3(26.4,1.58,.8),Vector3(37.,1.40,.2)],[7.,Vector3(27.2,1.58,.9),Vector3(38.,1.38,0.)]],
	# 상점가 어귀에서 동상 곁을 지나 거리로 들어간다
	"statue":[[0.,Vector3(-40.6,1.6,.9),Vector3(-36.6,1.75,-3.1)],[3.,Vector3(-38.9,1.6,-.1),Vector3(-36.5,1.8,-3.3)],[5.6,Vector3(-37.6,1.62,-.95),Vector3(-36.5,1.86,-3.35)],[8.4,Vector3(-36.3,1.62,-1.05),Vector3(-36.5,1.88,-3.35)],[11.,Vector3(-35.1,1.62,-.95),Vector3(-36.45,1.86,-3.35)],[13.,Vector3(-34.1,1.6,-.6),Vector3(-35.1,1.95,-3.6)],[15.,Vector3(-33.,1.6,-.5),Vector3(-27.5,2.4,.2)],[17.,Vector3(-31.6,1.6,-.6),Vector3(-22.,2.3,.4)]],
	"fan":[[0.,Vector3(17.30,1.60,1.50),Vector3(16.05,4.10,3.70)],[2.5,Vector3(16.75,3.00,2.35),Vector3(16.05,3.95,3.70)],[6.,Vector3(16.45,3.45,2.45),Vector3(16.05,3.93,3.70)]],      # 꼬치구이집 송풍기를 가까이서
	# 노을 진 입구에서 라멘집 앞까지, 문간에서 한 걸음 물러났다가 안쪽 끝까지 한 번에
	"enter":[[0.,Vector3(-38.6,1.6,-1.2),Vector3(-27.,3.4,1.8)],[3.6,Vector3(-33.,1.6,-1.),Vector3(-25.8,2.9,3.6)],[6.4,Vector3(-28.9,1.6,-.7),Vector3(-26.4,2.7,4.2)],[8.4,Vector3(-27.2,1.6,.4),Vector3(-26.7,2.,4.6)],[10.2,Vector3(-26.9,1.6,1.9),Vector3(-26.85,1.5,6.)],[11.6,Vector3(-26.85,1.6,3.1),Vector3(-26.85,1.42,8.)],[13.2,Vector3(-26.85,1.6,4.5),Vector3(-26.8,1.42,9.)],
		[14.6,Vector3(-26.85,1.6,5.15),Vector3(-26.8,1.42,9.)],[16.2,Vector3(-26.85,1.6,4.42),Vector3(-26.8,1.42,9.)],[17.,Vector3(-26.85,1.6,4.4),Vector3(-26.8,1.42,9.)],[18.8,Vector3(-26.95,1.6,5.2),Vector3(-26.6,1.42,9.5)],[20.4,Vector3(-27.3,1.6,5.9),Vector3(-26.,1.45,9.2)],[21.8,Vector3(-27.4,1.58,6.25),Vector3(-25.3,1.58,7.7)],[24.2,Vector3(-27.4,1.58,6.32),Vector3(-25.3,1.68,7.)],[26.,Vector3(-27.4,1.58,6.32),Vector3(-25.1,1.6,5.75)],[28.4,Vector3(-27.4,1.58,6.34),Vector3(-25.1,1.6,5.7)],[29.8,Vector3(-27.38,1.58,6.6),Vector3(-25.6,1.5,7.)],
		[31.6,Vector3(-27.32,1.6,7.4),Vector3(-26.5,1.35,11.)],[34.,Vector3(-27.3,1.55,8.6),Vector3(-26.8,1.25,12.)],[36.4,Vector3(-27.3,1.55,8.8),Vector3(-26.8,1.25,12.)]],
	# 오뎅집 천을 걷고 들어갔다가, 안에서 다시 걷고 나온다
	"noren":[[0.,Vector3(4.9,1.6,1.7),Vector3(5.6,1.8,4.2)],[2.2,Vector3(5.5,1.6,2.85),Vector3(5.57,1.68,5.)],[3.6,Vector3(5.57,1.6,3.4),Vector3(5.6,1.62,6.)],[6.2,Vector3(5.57,1.6,4.2),Vector3(5.8,1.55,7.)],[8.,Vector3(5.57,1.6,5.1),Vector3(6.6,1.4,7.4)],[10.2,Vector3(5.5,1.6,5.8),Vector3(7.3,1.25,7.2)],[12.2,Vector3(5.45,1.6,6.),Vector3(7.1,1.5,4.9)],[13.6,Vector3(5.5,1.6,5.6),Vector3(5.57,1.6,3.)],[16.4,Vector3(5.57,1.6,4.2),Vector3(5.5,1.6,1.)],[18.6,Vector3(5.57,1.6,3.1),Vector3(5.2,1.7,-1.)],[20.2,Vector3(5.5,1.6,2.5),Vector3(5.,1.8,-2.)]],
	"noren_ramen":[[0.,Vector3(-27.2,1.6,1.3),Vector3(-26.85,1.9,4.6)],[2.4,Vector3(-26.9,1.6,2.85),Vector3(-26.85,1.65,6.)],[3.8,Vector3(-26.85,1.6,3.4),Vector3(-26.85,1.6,7.)],[6.4,Vector3(-26.85,1.6,4.2),Vector3(-26.8,1.5,8.)],[8.2,Vector3(-26.9,1.6,5.2),Vector3(-26.7,1.42,9.)],[10.,Vector3(-27.,1.6,5.6),Vector3(-26.6,1.42,9.)]],
	# 나오면서 돌아보면 물러난 만큼 다시 그림이 된다
	"leave":[[0.,Vector3(-27.3,1.6,6.2),Vector3(-26.8,1.5,0.)],[2.4,Vector3(-26.9,1.6,4.2),Vector3(-26.9,1.7,-2.)],[4.4,Vector3(-26.7,1.6,1.9),Vector3(-27.6,1.8,-4.)],[6.2,Vector3(-26.4,1.6,.5),Vector3(-31.,2.,1.4)],[8.2,Vector3(-26.4,1.6,-.6),Vector3(-26.6,2.3,4.2)],[12.,Vector3(-26.2,1.6,-1.),Vector3(-26.5,2.7,4.2)]]}
const FINE := ["x_enter","x_walk","folk","folk_yard","folk_rain","folk_photo","folk_meet","folk_day","folk_water","folk_nap"]      # 1초에 서른 장으로 찍는 토막. --fixed-fps 30 으로 켠다
const LENS := {"statue":52.,"folk":58.,"folk_yard":58.,"folk_rain":56.,"folk_photo":50.,"folk_meet":58.,"folk_day":56.,"folk_water":54.,"folk_nap":48.}      # 화각. 안 적으면 66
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
	if title in FINE: rate = 30.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--fps="):
			rate = float(arg.trim_prefix("--fps="))
	lens = LENS.get(title,66.)
	var last := mini(to,int(take[-1][0]*rate)+(1 if title in FINE else 0))
	town.clock = {"x_enter":83.7,"x_walk":49.6,"enter":10.3,"leave":47.,"noren":20.,"noren_ramen":10.3}.get(title,own.get("clock",0.))
	if title=="leave":
		for shop: Node3D in town.shops:
			if shop.trade=="ramen":
				shop.gap = 1.
				shop.spread = 1.
	RenderingServer.render_loop_enabled = false
	var first := maxi(from-45,0) if title in FINE and not title in ["folk_day","folk_water"] else 0      # 이어 찍을 때는 한 걸음 반 앞에서 시작한다
	town.clock += first/rate
	var views: Array = [town.world,town.below] if title in FINE else []      # 건너뛰는 장은 거리도 비친 화면도 그리지 않는다
	for i in range(first,last):
		place(town,take,i/rate)
		for v: SubViewport in views: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if i>=from-6 else SubViewport.UPDATE_DISABLED
		if title in FINE and i<from and i>=from-6:      # 이어 찍는 첫 장에서 안개가 튀지 않게 몇 장 먼저 그린다
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
		elif i>=from and (i-from)%every==0:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			if i>from:
				town.get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg"%[folder,title,i],.95)
			RenderingServer.render_loop_enabled = every==1
		else:
			await town.get_tree().process_frame
