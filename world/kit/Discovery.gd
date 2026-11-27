@tool
class_name Discovery
extends Marker3D
## A walk reward (DESIGN_WALK §5). The marker sits where the player stands.
##   photo — a scene worth a picture: face `subject` from within `radius` and press [F]; the shot goes to the album
##   place — a district name; written onto the hand-drawn map once the player comes within `radius`
##   path  — a hidden shortcut; drawn onto the map once walked through (within `radius`)
## Optional `hours` window (e.g. 19.0..23.5, wraps past midnight) and `era`.

@export var id := ""
@export var title := ""
@export_enum("photo", "place", "path") var kind := "photo"
@export var subject := Vector3.ZERO      # world point the camera must face (photo)
@export var line := ""                   # Sekine's short monologue after the shot
@export var radius := 5.0
@export var hours := Vector2(-1.0, -1.0) # -1 = any time
@export_enum("both", "2026", "2036") var era := "both"

func _ready() -> void:
	add_to_group("discovery")

func open_now() -> bool:
	if not (era == "both" or era == Game.era()):
		return false
	if hours.x < 0.0:
		return true
	var h: float = Game.state.get("hour", 12.0)
	return (h >= hours.x and h <= hours.y) if hours.x <= hours.y else (h >= hours.x or h <= hours.y)
