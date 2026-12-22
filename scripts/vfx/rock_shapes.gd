class_name RockShapes
## Rough, broken-looking rock shapes made in code, so earth attacks look like
## real chunks of stone instead of smooth boxes and cylinders. Each shape is a
## lumpy block about 1 x 1 x 1 m (centre in the middle): scale the
## MeshInstance3D to the size you need (tall = a spire, flat = a slab).
## A few different shapes are made once and reused.

const VARIANTS: int = 10
## How many sample points per side (more = finer chips, slower to build).
const GRID: int = 5

static var _meshes: Dictionary = {}  # taper -> Array[ArrayMesh]


## One of the rock shapes (random if `variant` < 0). `taper` > 0 narrows the
## top (0.8 = a pointed spike, 0.3 = a pillar).
static func chunk(variant: int = -1, taper: float = 0.0) -> ArrayMesh:
	var key: int = roundi(taper * 10.0)
	if not _meshes.has(key):
		var list: Array[ArrayMesh] = []
		for i in VARIANTS:
			list.append(_build(i + key * 31, key / 10.0))
		_meshes[key] = list
	if variant < 0:
		variant = randi() % VARIANTS
	return _meshes[key][variant % VARIANTS]


## A ready-to-use rock: rough shape, sandstone look, sized `size` metres.
static func rock(size: Vector3, material: Material = null, taper: float = 0.0) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = chunk(-1, taper)
	mesh_instance.material_override = material if material else VfxLook.rock_material()
	mesh_instance.scale = size
	mesh_instance.rotation.y = randf() * TAU
	return mesh_instance


## A block chipped by random flat cuts (like stone split along its grain),
## with a little roughness on top, and flat facets with sharp edges.
static func _build(seed_value: int, taper: float) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value * 7919 + 13
	noise.frequency = 3.0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 104729 + 7
	# The cuts: each slices a corner or edge off flat.
	var cuts: Array = []
	for i in rng.randi_range(7, 12):
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		cuts.append([n, rng.randf_range(0.3, 0.46)])
	var squash := Vector3(rng.randf_range(0.85, 1.15), rng.randf_range(0.85, 1.15), rng.randf_range(0.85, 1.15))
	var tools := SurfaceTool.new()
	tools.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: Array = [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT],
	]
	for face: Array in faces:
		var normal: Vector3 = face[0]
		var u_axis: Vector3 = face[1]
		var v_axis: Vector3 = face[2]
		for i in GRID:
			for j in GRID:
				var corners: Array[Vector3] = []
				for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u: float = float(i + c.x) / GRID - 0.5
					var v: float = float(j + c.y) / GRID - 0.5
					corners.append(_shape(normal * 0.5 + u_axis * u + v_axis * v, cuts, noise, squash, taper))
				var outward: bool = (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0
				var order: Array = [0, 1, 2, 0, 2, 3] if not outward else [0, 2, 1, 0, 3, 2]
				for k: int in order:
					tools.add_vertex(corners[k])
	tools.generate_normals()  # Not indexed, so every facet is flat (chipped stone).
	return tools.commit()


## Where one point of the cube ends up on the rock.
static func _shape(p: Vector3, cuts: Array, noise: FastNoiseLite, squash: Vector3, taper: float) -> Vector3:
	# Flat cuts: anything past a cut plane is pushed back onto it.
	for cut: Array in cuts:
		var n: Vector3 = cut[0]
		var past: float = p.dot(n) - cut[1]
		if past > 0.0:
			p -= n * past
	# A little grit so faces aren't perfectly flat.
	p += p.normalized() * noise.get_noise_3dv(p * 4.0) * 0.025
	# Narrower toward the top (spikes, pillars).
	if taper > 0.0:
		var shrink: float = 1.0 - taper * clampf(p.y + 0.5, 0.0, 1.0)
		p.x *= shrink
		p.z *= shrink
	return p * squash
