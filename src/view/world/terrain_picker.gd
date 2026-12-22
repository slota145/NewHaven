class_name TerrainPicker
extends RefCounted
## Finds the point of the ground or the water under the screen position by marching along the camera ray over the height map
## (no physics colliders needed). Returns Vector3.INF when the ray misses the region.

const STEP := 0.5
const MAX_DISTANCE := 700.0


static func pick(camera: Camera3D, screen_pos: Vector2, map: RegionMap) -> Vector3:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var prev := origin
	var t := 0.0
	while t < MAX_DISTANCE:
		t += STEP
		var p := origin + dir * t
		if p.y < -5.0:
			break
		var x := floori(p.x)
		var z := floori(p.z)
		if map.in_bounds(x, z) and p.y <= map.surface_m(x, z):
			# refine between the last point above the ground and this one
			var lo := prev
			var hi := p
			for i: int in 8:
				var mid := (lo + hi) * 0.5
				if map.in_bounds(floori(mid.x), floori(mid.z)) and mid.y <= map.surface_m(floori(mid.x), floori(mid.z)):
					hi = mid
				else:
					lo = mid
			return hi
		prev = p
	return Vector3.INF
