class_name TownPlan
## Shared town layout: ground levels and terrain flatten pads used by Terrain.h() and the town builders.
## Coordinates: x east, z south, origin in front of the station gates.

const ROAD_Y := 0.55        # asphalt top
const WALK_Y := 0.67        # sidewalk / plaza top (= station concourse floor)
const PAD_Y := 0.38         # terrain under built areas (hidden under slabs)

## [x0, x1, z0, z1, blend]
const PADS := [
	[-50.0, 50.0, -31.0, 24.0, 8.0],     # station plaza
	[-19.0, 19.0, 14.0, 126.0, 6.0],     # あさぎり通り arcade + service lanes
]

static func pad(x: float, z: float, y: float) -> float:
	for p: Array in PADS:
		var b: float = p[4]
		var dx := maxf(maxf(p[0] - x, x - p[1]), 0.0)
		var dz := maxf(maxf(p[2] - z, z - p[3]), 0.0)
		var d := sqrt(dx * dx + dz * dz)
		if d < b:
			var t := d / b
			t = t * t * (3.0 - 2.0 * t)
			y = lerpf(PAD_Y, y, t)
	return y
