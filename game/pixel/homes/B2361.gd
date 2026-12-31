extends "res://pixel/homes/Lane.gd"
# 길 아래 집의 지붕. 길에서는 낮은 기와지붕만 보여 그 너머로 바다가 트인다. 뼈대는 본편 B2361.
func build(village: RefCounted,_spec: Dictionary) -> void:
	start(village,Vector3(-103.0,0.,-68.5),PI+.12)
	const LONG := 8.8
	for k: Array in [[0.,-1.],[LONG,1.]]: kit.flank("hu_clap",k[0],14.,19.75,.4,4.4,k[1])
	kit.slab("hu_clap",[Vector2(0,19.75),Vector2(LONG,19.75),Vector2(LONG,14.),Vector2(0,14.)],.4,19.75)
	gable("mw_tile",0.,LONG,4.8,19.75,20.75,.10,"hu_clap",.35)
	aerial(6.2,20.7,2.4,1.5)
	kit.box("hu_brick",2.1,2.55,20.2,21.35,3.0,3.45)
	kit.box("of_step",2.05,2.60,21.30,21.38,2.95,3.5)
