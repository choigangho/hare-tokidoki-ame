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
	[-125.0, 165.0, 110.0, 152.0, 6.0],   # 県道 (old prefectural road) + studio corner
	[-156.0, 126.0, -18.0, 26.0, 6.0],    # 駅前通り shop rows
	[18.0, 62.0, 20.0, 133.0, 5.0],      # 裏通り back lane + のれん横丁
	[-64.0, -18.0, 20.0, 133.0, 5.0],    # 西小路 + ほたる横丁 + park
	[-75.0, 75.0, 147.0, 232.0, 6.0],    # 南通り + first residential blocks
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
