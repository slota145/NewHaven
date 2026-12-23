class_name BirdMeshes
extends RefCounted
## Land birds, built like the gull (PortMeshes.gull) so that gull.gdshader beats and folds their wings.
## COLOR.a: 0 body, 0.25 legs, 0.5 inner wing, 1 outer wing. BirdsView draws them smaller.

enum Kind { SPARROW, TIT, ROBIN, CROW, GOOSE }

## [back and wings, belly, head, wing tips, beak]
const LOOKS: Array[Array] = [
	[Color("#8a6340"), Color("#d8c6a6"), Color("#6b4a30"), Color("#4f3826"), Color("#4a4038")],
	[Color("#5b86b8"), Color("#f0cf4a"), Color("#3f6ea8"), Color("#33496b"), Color("#35322e")],
	[Color("#7a6a50"), Color("#e0672c"), Color("#7a6a50"), Color("#4e4434"), Color("#4a4038")],
	[Color("#2e3038"), Color("#3a3d47"), Color("#25272e"), Color("#1c1d23"), Color("#3c3c40")],
	[Color("#8c8377"), Color("#d6cfc2"), Color("#5a5048"), Color("#413a34"), Color("#e08a3a")]]


static func bird(kind: Kind) -> ArrayMesh:
	var look := LOOKS[kind]
	var back := Color(look[0], 0.0)
	var belly := Color(look[1], 0.0)
	var head := Color(look[2], 0.0)
	var beak := Color(look[4], 0.0)
	var m := MeshBuilder.new()
	if kind == Kind.GOOSE:
		m.box(Vector3(-0.09, -0.08, -0.22), Vector3(0.09, 0.08, 0.2), back, true)
		m.box(Vector3(-0.08, -0.1, -0.16), Vector3(0.08, -0.06, 0.16), belly, true)
		m.box(Vector3(-0.06, -0.02, -0.34), Vector3(0.06, 0.04, -0.2), belly, true)
		m.box(Vector3(-0.03, 0.0, 0.18), Vector3(0.03, 0.06, 0.5), head, true)
		m.box(Vector3(-0.045, -0.005, 0.48), Vector3(0.045, 0.085, 0.6), head, true)
		m.box(Vector3(-0.025, 0.01, 0.6), Vector3(0.025, 0.05, 0.69), beak, true)
	else:
		# round and with a big head, as small birds are
		m.box(Vector3(-0.1, -0.06, -0.18), Vector3(0.1, 0.1, 0.14), back, true)
		m.box(Vector3(-0.085, -0.09, -0.12), Vector3(0.085, 0.03, 0.165), belly, true)
		m.box(Vector3(-0.05, 0.0, -0.4), Vector3(0.05, 0.045, -0.17), Color(look[3], 0.0), true)
		m.box(Vector3(-0.085, 0.06, 0.08), Vector3(0.085, 0.23, 0.27), head, true)
		m.box(Vector3(-0.03, 0.11, 0.27), Vector3(0.03, 0.15, 0.36 if kind != Kind.CROW else 0.42), beak, true)
		for s: int in [-1, 1]:
			m.box(Vector3(s * 0.087 - 0.004, 0.15, 0.18), Vector3(s * 0.087 + 0.004, 0.19, 0.22), Color("#15130f", 0.0) if kind != Kind.CROW else Color("#c9c4b8", 0.0), true)
			if kind == Kind.TIT:
				m.box(Vector3(s * 0.087 - 0.003, 0.08, 0.12), Vector3(s * 0.087 + 0.003, 0.14, 0.25), Color("#f5f2ea", 0.0), true)
	for s: int in [-1, 1]:
		m.box(Vector3(s * 0.045 - 0.012, -0.2, -0.02), Vector3(s * 0.045 + 0.012, -0.07, 0.01), Color(look[4], 0.25), true)
		m.box(Vector3(minf(s * 0.07, s * 0.38), 0.03, -0.12), Vector3(maxf(s * 0.07, s * 0.38), 0.06, 0.13), Color(look[0], 0.5), true)
		m.box(Vector3(minf(s * 0.38, s * 0.6), 0.03, -0.11), Vector3(maxf(s * 0.38, s * 0.6), 0.055, 0.08), Color(look[3], 1.0), true)
	return m.build()
