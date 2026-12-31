extends "res://pixel/homes/Lane.gd"
# 길 아래 목욕탕의 뒷지붕(금에서 끊음). 본편은 평지붕 상자라 바다를 가려, 낮은 기와지붕 두 겹과 굴뚝으로 다시 지었다. 금 동쪽은 전의 덩어리를 잘라서 남긴다.
const E := -67.79
func build(village: RefCounted,spec: Dictionary) -> void:
	var rest: Dictionary = spec.duplicate(true)
	var ring := PackedVector2Array()
	for p: Array in rest.blocks[0].line: ring.append(Vector2(p[0],p[1]))
	var cut := Geometry2D.intersect_polygons(ring,PackedVector2Array([Vector2(E,-90),Vector2(0,-90),Vector2(0,-40),Vector2(E,-40)]))
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(spec.id)
	for q: PackedVector2Array in ([] if town_quiet(village) else cut):      # 한적한 자리의 동쪽은 두부 가게(QuietTofu.gd)
		rest.blocks[0].line = Array(q).map(func(v: Vector2) -> Array: return [v.x,v.y])
		village.block(rest.blocks[0],rest,dice)
	start(village,Vector3(E,0.,-68.95),PI)
	const LONG := 18.2
	var from: float = 9.4 if town.quiet else 0.      # 한적한 자리에서는 동쪽 절반이 목욕탕의 앞채다(QuietBath.gd)
	kit.slab("mw_creams",[Vector2(from,15.3),Vector2(LONG,15.3),Vector2(LONG,12.8),Vector2(from,12.8)],.0,15.3)
	for k: Array in [[from,-1.],[LONG,1.]]: kit.flank("mw_creams",k[0],12.8,15.3,0.,8.4,k[1])
	gable("mw_tile",from+.02,LONG,8.4,15.3,16.75,.45,"mw_creams",.0)
	# 가운데 솟은 김 빼는 지붕
	var base: Vector3 = kit.zero
	kit.zero += kit.deep*2.7+kit.right*(11.2 if town.quiet else 6.)
	kit.punched("hu_clap",0.,5.,16.,17.35,0.,[],17.35)
	for i in 9: kit.box("cf_beam",.2,4.8,16.62+i*.075,16.65+i*.075,-.05,.0)
	for k: Array in [[0.,-1.],[5.,1.]]: kit.flank("hu_clap",k[0],16.,17.35,0.,3.,k[1])
	gable("mw_tile",0.,5.,3.,17.35,17.95,.35,"hu_clap",.3)
	kit.zero = base
	var stack: float = 17.0 if town.quiet else 14.2
	# 굴뚝: 벽돌에 쇠띠
	kit.turn("hu_brick",kit.p(stack,0.,6.6),[[21.6,.0],[21.6,.24],[21.6,.33],[21.35,.35],[21.3,.31],[13.,.46]],12)
	for y: float in [17.6,19.,20.4]: kit.turn("cf_iron",kit.p(stack,0.,6.6),[[y+.05,.36],[y+.05,.44-(y-17.6)*.018],[y-.03,.44-(y-17.6)*.018]],12)

func town_quiet(village: RefCounted) -> bool: return village.town.quiet!=null
