extends "res://world/buildings/Shop.gd"
## 능선에서 바다를 볼 때 정면에 오는 B2283. 박공과 두 창은 구운 외벽의 실제 좌표를 쓴다.
const PERSIMMON := Vector3(64.13,37.17,-103.38)
const OAK := "695040"
const DARK := "473b34"
const TIN := "686f71"

func part_material(tint: String) -> Material:
	if tint in [OAK,DARK] and timber:
		return joinery(tint)
	return super.part_material(tint)

func build(wood: Texture2D,beds: Array) -> void:
	# 골짜기 낮은 쪽에 심어 계단 위에서는 수관 사이로 건너편 산이 보인다.
	beds.append(["kaki",92.,37.18,-102.,.86,1.35])
	var scatter := RandomNumberGenerator.new()
	scatter.seed = 2283
	# 서쪽 계단 아래, 마을과 수로 사이로 보이는 집 뒤편.
	beds.append(["kaki",PERSIMMON.x,PERSIMMON.y,PERSIMMON.z,1.05,.86])
	for root_at: Vector3 in [Vector3(63.,36.94,-103.2),Vector3(64.6,37.02,-101.9),
			Vector3(64.,36.90,-102.),Vector3(65.,37.14,-102.),Vector3(62.1,37.10,-104.17)]:
		beds.append(["ajisai",root_at.x,root_at.y,root_at.z,.82,root_at.x*2.7])
	beds.append(["kaki",81.,40.65,-105.64,.78,2.18])
	for site: Vector4 in [
			Vector4(98.2,39.43,-99.22,.32),Vector4(97.4,39.6,-98.95,.47),
			Vector4(96.4,39.68,-98.64,.49),Vector4(95.4,39.76,-98.8,.65),
			Vector4(94.85,39.49,-99.5,.59),Vector4(94.2,38.61,-100.55,.84),
			Vector4(93.25,37.63,-101.35,.67),Vector4(91.4,37.68,-103.,.93),
			Vector4(90.8,38.15,-103.6,.74),Vector4(90.,39.26,-104.35,.89),
			Vector4(89.5,40.53,-104.9,.75),Vector4(89.2,41.24,-105.7,.57),
			Vector4(88.,41.13,-105.64,.53),Vector4(87.,41.01,-105.64,.68),
			Vector4(85.,41.10,-106.22,.62),Vector4(84.,41.04,-106.22,.94),
			Vector4(83.,40.75,-105.64,.77),Vector4(82.,41.11,-106.98,.54),
			Vector4(81.,40.89,-106.22,.77),Vector4(80.,40.56,-105.64,.83),
			Vector4(79.,40.78,-106.22,.64),Vector4(78.,41.,-106.98,.48)]:
		var species := "ajisai" if scatter.randf()<.48 else "shrub"
		beds.append([species,site.x,site.y,site.z,site.w,scatter.randf()*TAU])
	# 실외기와 길 사이의 좁은 흙단을 낮은 벽돌 테두리로 감싼다.
	var bed := HareStructure.new()
	get_parent().add_child(bed)
	bed.position = Vector3(82.75,42.19,-109.93)
	bed.piece(Vector3(0,-.39,0),Vector3(3.44,.74,.78),"695344")
	for side: float in [-1.,1.]:
		for i in 9:
			bed.piece(Vector3((i-4)*.384,-.25,side*.411),Vector3(.38,.52,.092),"897263")
			bed.piece(Vector3((i-4)*.384,.024,side*.411),Vector3(.378,.039,.107),"aa8971")
		bed.piece(Vector3(side*1.674,-.23,0),Vector3(.095,.52,.735),"897263")
	for x: float in [81.45,81.96,82.54,83.21,83.54,84.08]:
		beds.append(["ajisai" if x<83 else "sedge",x,42.14,-109.97,scatter.randf_range(.49,.73),scatter.randf()*TAU])
	var pots := {}
	for site: Vector3 in [Vector3(76.18,-111.63,.16),Vector3(76.54,-111.32,.21),
			Vector3(76.96,-111.04,.13),Vector3(78.67,-109.77,.19),Vector3(79.09,-109.71,.14)]:
		var local := Vector3(site.x,42.015,site.y)-bed.position
		var r := site.z
		var clay := "975c45" if r>.15 else "706052"
		bed.tube(pots,local+Vector3.UP*r*.74,r,1.48*r,clay)
		bed.tube(pots,local+Vector3.UP*r*1.4,r*1.09,.24*r,clay)
		bed.tube(pots,local+Vector3.UP*r*1.52,r*.91,.025,"4d3a32")
		beds.append(["shrub" if r>.15 else "sedge",site.x,42.+1.5*r,site.y,r*2.7,scatter.randf()*TAU])
	bed.finish_tubes(pots)
	bed.finish_parts()
	terrace()
	timber = wood
	var along := Vector3(6.87,0,-3.38).normalized()
	var base := Vector3(93.28,41.95,-95.13)
	position = base+along*7.66
	basis = Basis(-along,Vector3.UP,Vector3.UP.cross(along))
	var ridge := Vector3(4.69,2.35,.653)
	# 용마루가 가운데에서 비껴나 있어 좌우 지붕의 경사를 따로 잡는다.
	for foot: Vector3 in [Vector3(-.70,0,.673),Vector3(10.08,0,.632)]:
		span(foot,ridge,.138,.154,DARK)
		var count := ceili(absf(foot.x-ridge.x)/.41)
		for i in count:
			var p := foot.lerp(ridge,(i+.5)/count)
			piece(p-Vector3.BACK*.298,Vector3(.054,.071,.515),OAK)
	piece(Vector3(4.69,0,.608),Vector3(10.79,.161,.173),DARK)
	for x: float in [1.84,4.69,7.54]:
		var h := 2.35*(1.-absf(x-4.69)/5.39)
		piece(Vector3(x,h*.5,.637),Vector3(.111,h,.113),OAK)
	piece(Vector3(3.27,.78,.646),Vector3(.91,.538,.121),DARK)
	for i in 7:
		piece(Vector3(3.27,.565+i*.069,.717),Vector3(.82,.039,.089),OAK,Basis(Vector3.RIGHT,.42))
	for x: float in [1.92,5.75]:
		var tilt := Basis(Vector3.RIGHT,.147)
		piece(Vector3(x,-.481,.278),Vector3(2.07,.048,.613),TIN,tilt)
		piece(Vector3(x,-.549,.567),Vector3(2.083,.087,.052),DARK)
		for side: float in [-.834,.834]:
			span(Vector3(x+side,-.786,.055),Vector3(x+side,-.517,.493),.042,.042,OAK)
		# 2층 창턱 아래에 붙인 얕은 쇠난간.
		piece(Vector3(x,-2.091,.153),Vector3(1.965,.056,.31),TIN)
		piece(Vector3(x,-1.694,.286),Vector3(1.936,.044,.043),DARK)
		for j in 15:
			piece(Vector3(x+(j-7)*.136,-1.89,.286),Vector3(.019,.396,.021),TIN)
		for side: float in [-.953,.953]:
			piece(Vector3(x+side,-1.694,.143),Vector3(.039,.037,.291),DARK)
	finish_parts()

# 능선 모퉁이 집의 2층 테라스. 기존 가슴벽 위를 따라 낮은 철제 난간을 잇는다.
func terrace() -> void:
	var deck := HareStructure.new()
	get_parent().add_child(deck)
	var corner := Vector3(79.80,45.61,-110.21)
	var paint := "52595a"
	for endpoint: Vector3 in [Vector3(77.12,45.61,-111.57),Vector3(80.31,45.61,-111.46)]:
		var length_m := endpoint.distance_to(corner)
		var count := ceili(length_m/1.1)
		var along := corner.direction_to(endpoint)
		for h: float in [.10,.79]:
			deck.span(corner+Vector3.UP*h,endpoint+Vector3.UP*h,.047,.047,paint)
		for i in count+1:
			if i==0 and length_m<2.:
				continue
			var base := corner.lerp(endpoint,float(i)/count)
			deck.piece(base+Vector3.UP*.39,Vector3(.044,.82,.044),paint)
			deck.piece(base+Vector3.UP*.026,Vector3(.091,.052,.091),paint)
		for i in count:
			for j in range(1,8):
				var base := corner+along*(length_m*(i+j/8.)/count)
				deck.piece(base+Vector3.UP*.44,Vector3(.017,.69,.017),paint)
	deck.finish_parts()
