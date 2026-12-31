extends RefCounted
## X 에 올릴 30초 영상. 놀 때 돌아갈 필요가 없으니 컷마다 렌즈·빛·물건을 따로 꾸민다(게임에는 영향 없음).
## 켜기: -- --reel 폴더 컷:장 컷:처음-끝 … (--longer, --gloom 과 함께). 장은 1초에 RATE. 마무리는 tools/pixel/reel.py
## 컷: clock 거리의 시각, fov 화각, take [시각, 눈, 보는 자리], focus 초점 거리(m), depth 초점이 맞는 폭(m), blur 흐림, glow 번짐
const RATE := 30.
const CUTS := {
	"rain":{"clock":49.6,"fov":34.,"focus":9.,"depth":7.,"blur":.09,"take":[[0.,Vector3(-44.,.42,.7),Vector3(-30.,2.15,.45)],[4.,Vector3(-42.6,.46,.7),Vector3(-29.,2.1,.45)]]},
	"street":{"clock":49.6,"fov":24.,"focus":16.,"depth":9.,"blur":.08,"take":[[0.,Vector3(-39.,1.35,.9),Vector3(-10.,2.2,.4)],[4.,Vector3(-37.,1.35,.9),Vector3(-9.,2.2,.4)]]},
	"ramen":{"clock":31.,"fov":46.,"focus":6.,"depth":3.,"blur":.09,"take":[[0.,Vector3(-28.6,1.25,-2.7),Vector3(-27.6,1.95,4.2)],[4.,Vector3(-26.2,1.25,-2.7),Vector3(-26.4,1.95,4.2)]]},
	"counter":{"clock":34.,"fov":42.,"focus":2.6,"depth":1.6,"blur":.1,"take":[[0.,Vector3(-27.5,1.5,7.6),Vector3(-25.6,1.35,5.6)],[4.,Vector3(-27.4,1.5,7.2),Vector3(-25.6,1.35,5.4)]]},
	"upstairs":{"clock":40.,"fov":50.,"focus":5.,"depth":3.,"blur":.08,"take":[[0.,Vector3(-28.6,4.75,10.6),Vector3(-26.9,4.35,5.)],[4.,Vector3(-28.,4.75,10.6),Vector3(-26.6,4.35,5.)]]},
	"taiyaki":{"clock":25.,"fov":38.,"focus":1.9,"depth":1.,"blur":.1,"take":[[0.,Vector3(-20.4,1.5,-1.7),Vector3(-19.2,1.12,-3.7)],[3.,Vector3(-19.9,1.45,-1.8),Vector3(-19.1,1.12,-3.7)]]},
	"skewer":{"clock":16.,"fov":42.,"focus":2.4,"depth":1.4,"blur":.09,"take":[[0.,Vector3(17.9,1.5,2.),Vector3(16.35,1.3,4.3)],[3.,Vector3(17.5,1.5,2.2),Vector3(16.35,1.3,4.3)]]},
	"book":{"clock":30.,"fov":52.,"focus":5.,"depth":3.,"blur":.06,"take":[[0.,Vector3(13.9,1.6,-4.4),Vector3(14.4,1.4,-7.6)],[3.,Vector3(13.9,1.6,-5.),Vector3(14.5,1.3,-7.6)]]},
	"sunset":{"clock":47.,"fov":40.,"focus":10.,"depth":8.,"blur":.07,"take":[[0.,Vector3(-14.,.7,.8),Vector3(-34.,2.7,.6)],[5.,Vector3(-15.,.9,.8),Vector3(-34.,2.9,.6)]]},
	"after":{"clock":49.6,"fov":34.,"focus":9.,"depth":7.,"blur":.09,"take":[[0.,Vector3(-44.,.42,.7),Vector3(-30.,2.15,.45)],[4.,Vector3(-42.6,.46,.7),Vector3(-29.,2.1,.45)]]}}

func aim(town: Control,cut: Dictionary,t: float) -> void:
	var take: Array = cut.take
	var k := 0
	while k<take.size()-2 and t>take[k+1][0]: k += 1
	var u := smoothstep(0.,1.,clampf((t-take[k][0])/(take[k+1][0]-take[k][0]),0.,1.)) if cut.get("ease",false) else clampf((t-take[k][0])/(take[k+1][0]-take[k][0]),0.,1.)
	town.eye.fov = cut.fov
	town.eye.position = take[k][1].lerp(take[k+1][1],u)
	town.eye.look_at(take[k][2].lerp(take[k+1][2],u))

func lens(town: Control,cut: Dictionary) -> void:
	var a := CameraAttributesPractical.new()
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = cut.focus+cut.depth*.5
	a.dof_blur_far_transition = cut.depth*1.5
	a.dof_blur_near_enabled = true
	a.dof_blur_near_distance = maxf(cut.focus-cut.depth*.5,.1)
	a.dof_blur_near_transition = cut.depth*.5
	a.dof_blur_amount = cut.blur
	town.eye.attributes = a
	town.mood.glow_intensity = cut.get("glow",.55)

func play(town: Control,args: PackedStringArray) -> void:
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH,true)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_HEXAGON)
	var k := args.find("--reel")
	for want: String in args.slice(k+2):
		if want.begins_with("--"): break
		var part := want.split(":")
		var cut: Dictionary = CUTS[part[0]]
		var span := part[1].split("-")
		var first := int(span[0])
		var last := int(span[-1])
		RenderingServer.render_loop_enabled = false
		lens(town,cut)
		# 문과 방, 사람이 자리를 잡게 앞의 한 걸음 반을 그리지 않고 흘린다
		town.clock = cut.clock+(first-45)/RATE
		for i in range(first-45,last+1):
			aim(town,cut,maxf(i,0)/RATE)
			var draw := i>=first-(8 if first==last else 5)
			for v: SubViewport in [town.world,town.below]: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if draw else SubViewport.UPDATE_DISABLED
			RenderingServer.render_loop_enabled = draw
			if draw: await RenderingServer.frame_post_draw
			else: await town.get_tree().process_frame
			if i>=first: town.get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png"%[args[k+1],part[0],i])
