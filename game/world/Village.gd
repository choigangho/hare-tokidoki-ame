extends "res://world/brick/Brick.gd"

var lane := preload("res://world/west/WallLane.gd").new()
var east := preload("res://world/brick/EastLane.gd").new()

func brick_end(left: Vector2,right: Vector2,height: float) -> void:
	east.build(self,left,right,height)

func foundation() -> void:
	for i in ROAD.size()-1:
		var a := (point(i,0)+point(i,2))*.5
		var b := (point(i+1,0)+point(i+1,2))*.5
		beam(a,b,-18.,-2.4,7.2,"746b58")

func west_end() -> void:
	lane.build(self)

func floor_at(pos: Vector2,current: float) -> float:
	if pos.x< -66. and pos.distance_squared_to(lane.crossing.p(-.24,.52))<.09*.09:
		return INF
	return super(pos,current)

func extra_checks() -> int:
	var errors := super()
	errors += lane.check(self)
	errors += east.check(self)
	return errors

func _ready() -> void:
	super()
	var survey := OS.get_cmdline_user_args().has("--east-survey")
	if reviewing or not survey and not OS.get_cmdline_user_args().has("--west-survey"):
		return
	reviewing = true
	cam.fov = 90.
	var views := east.views(self) if survey else west_views()
	for view in views:
		foot = view[0]
		yaw = view[1]
		level = view[2]
		pitch = -25.
		pose()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://%s.png" % view[3])
	get_tree().quit()

func west_views() -> Array:
	var views := lane.CAMERAS.duplicate()
	for h in [0,180,270]:
		views.append([lane.crossing.center,h+17.,lane.crossing.BASE,"N237_%03d" % h])
	for h in [90,270]:
		views.append(lane.crossing.ledge_view(h))
	for h in [0,90,180]:
		views.append(lane.crossing.lower.view(h))
	for h in [45,180,225]:
		views.append(lane.crossing.lower.roof_lane.view(h))
	views.append_array(lane.crossing.outer.views())
	return views
