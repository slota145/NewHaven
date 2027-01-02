class_name LoafStall
extends WaresShow
## The best bread of the governor on a sloping board before the stall of every bakery, each loaf as it was baked.

## The board: its middle, how wide and deep it is, and how steep (radians).
const AT := Vector3(1.55, 0.74, 3.42)
const SIZE := Vector2(2.2, 0.5)
const STEEP := 0.62


func wares() -> GovernorWares:
	return _sim.governor.baker


func _fill(b: Building, looks: Dictionary[int, Dictionary]) -> void:
	var m := MeshBuilder.new()
	var board := Transform3D(Basis(Vector3.RIGHT, STEEP), AT)
	var half := SIZE * 0.5
	var flat := MeshBuilder.new()
	flat.box(Vector3(-half.x, -0.05, -half.y), Vector3(half.x, -0.01, half.y), WorkshopModels.LIGHT, true)
	flat.box(Vector3(-half.x + 0.05, -0.01, -half.y + 0.05), Vector3(half.x - 0.05, 0.0, half.y - 0.05), WorkshopModels.LINEN)
	flat.box(Vector3(-half.x, -0.05, half.y - 0.03), Vector3(half.x, 0.04, half.y + 0.01), WorkshopModels.WOOD, true)
	m.append(flat, board)
	for x: float in [-half.x + 0.05, half.x - 0.11]:
		for z: float in [-half.y + 0.05, half.y - 0.1]:
			var top := (board * Vector3(x, -0.05, z)).y
			m.box(Vector3(AT.x + x, BuildingModels.FLOOR_Y, AT.z + z * cos(STEEP)), Vector3(AT.x + x + 0.06, top, AT.z + z * cos(STEEP) + 0.06), WorkshopModels.WOOD)
	_stand(b, m)
	for kind: int in looks:
		var loaf := LoafView.new()
		add_child(loaf)
		loaf.only_near(SEEN)
		loaf.finished(BakedLoaf.from_dict(looks[kind]))
		var at := board * Transform3D(Basis.IDENTITY, Vector3((kind + 0.5) * SIZE.x / GovernorWares.KINDS - half.x, 0.0, 0.0))
		# never mirrored: letters stay letters
		var t := BuildingModels.within(b, at)
		if b.flip:
			t.basis = BuildingModels.place(b).basis * at.basis
		loaf.transform = t
