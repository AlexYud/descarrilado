extends RefCounted
class_name MeshBatch

## Builds one mesh out of many small shapes, one surface per material key (so a whole room of boxes is a handful of draw calls). Used by
## `JulianaHouseBuilder` in the editor; what it makes is saved in the scene.
##
## Every vertex has a position, a normal, a UV and a colour (vertex-coloured materials read the colour; the plaster reads its red as "this
## face is on an outer wall"). Godot's front faces are clockwise: the front normal of a triangle (a, b, c) is (c - a) x (b - a), and each
## triangle is turned to face the direction it is given. Flat shapes are mapped in metres by their own position (`UV_PROJECT`: on the plane
## most facing them; `UV_TOP`: x and z); the soft ones (sheets, curtains) are smooth-shaded grids.

enum { UV_PROJECT, UV_TOP }

const FACES: Array[String] = ["+x", "-x", "+y", "-y", "+z", "-z"]

var _tools: Dictionary = {}
var _keys: Array[String] = []
var _counts: Dictionary = {}


func is_empty() -> bool:
	return _keys.is_empty()


## The mesh, one surface per key in the order they were first used, each with `materials[key]`, tangents made (for normal maps).
func commit(materials: Dictionary) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	for key: String in _keys:
		var tool: SurfaceTool = _tools[key]
		tool.generate_tangents()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
		var index: int = mesh.get_surface_count() - 1
		mesh.surface_set_material(index, materials.get(key) as Material)
		mesh.surface_set_name(index, key)
	return mesh


# ============================================================
# FLAT SHAPES
# ============================================================

func triangle(key: String, a: Vector3, b: Vector3, c: Vector3, facing: Vector3, uv_mode: int = UV_PROJECT, colour: Color = Color.WHITE) -> void:
	var normal: Vector3 = (c - a).cross(b - a)
	if normal.length_squared() < 1e-12:
		return
	if normal.dot(facing) < 0.0:
		var swap: Vector3 = b
		b = c
		c = swap
	normal = facing.normalized()
	var tool: SurfaceTool = _tool(key)
	var base: int = _counts[key]
	for p: Vector3 in [a, b, c]:
		_vertex(tool, p, normal, _uv(p, normal, uv_mode), colour)
	tool.add_index(base)
	tool.add_index(base + 1)
	tool.add_index(base + 2)
	_counts[key] = base + 3


## A flat quad, its corners in order round it.
func quad(key: String, points: Array, facing: Vector3, uv_mode: int = UV_PROJECT, colour: Color = Color.WHITE) -> void:
	var p: Array[Vector3] = [points[0], points[1], points[2], points[3]]
	triangle(key, p[0], p[1], p[2], facing, uv_mode, colour)
	triangle(key, p[0], p[2], p[3], facing, uv_mode, colour)


## A box between two corners (axis-aligned). Each face takes the material `face_keys[face]` ("+x", "-x", "+y", "-y", "+z", "-z"),
## or `key` when the face is not named; an empty key leaves the face out (hidden in a wall or under the roof). `face_colours` likewise.
func box_between(from: Vector3, to: Vector3, face_keys: Dictionary = {}, face_colours: Dictionary = {}, colour: Color = Color.WHITE, key: String = "") -> void:
	var lo: Vector3 = from.min(to)
	var hi: Vector3 = from.max(to)
	_box_faces(Transform3D(Basis(), (lo + hi) * 0.5), hi - lo, face_keys, face_colours, colour, key)


## A box of `size` placed by `xform` (its middle at the origin), all faces of `key`.
func box(key: String, xform: Transform3D, size: Vector3, colour: Color = Color.WHITE) -> void:
	_box_faces(xform, size, {}, {}, colour, key)


func _box_faces(xform: Transform3D, size: Vector3, face_keys: Dictionary, face_colours: Dictionary, colour: Color, key: String) -> void:
	var h: Vector3 = size * 0.5
	for face: String in FACES:
		var face_key: String = face_keys.get(face, key)
		if face_key.is_empty():
			continue
		var axis: int = 0 if face[1] == "x" else (1 if face[1] == "y" else 2)
		var sign_value: float = 1.0 if face[0] == "+" else -1.0
		var normal: Vector3 = Vector3.ZERO
		normal[axis] = sign_value
		var u_axis: int = (axis + 1) % 3
		var v_axis: int = (axis + 2) % 3
		var corners: Array[Vector3] = []
		for k: int in 4:
			var c: Vector3 = Vector3.ZERO
			c[axis] = h[axis] * sign_value
			c[u_axis] = h[u_axis] * (-1.0 if k == 0 or k == 3 else 1.0)
			c[v_axis] = h[v_axis] * (-1.0 if k < 2 else 1.0)
			corners.append(xform * c)
		var world_normal: Vector3 = (xform.basis * normal).normalized()
		quad(face_key, corners, world_normal, UV_PROJECT, face_colours.get(face, colour))


## A cylinder (or a cone's frustum) standing on its local Y, its middle at the origin of `xform`.
func cylinder(key: String, xform: Transform3D, radius_bottom: float, radius_top: float, height: float, sides: int, colour: Color = Color.WHITE, cap_top: bool = true, cap_bottom: bool = true) -> void:
	var half: float = height * 0.5
	var slope: float = (radius_bottom - radius_top) / height
	for i: int in sides:
		var a0: float = TAU * float(i) / float(sides)
		var a1: float = TAU * float(i + 1) / float(sides)
		var d0: Vector3 = Vector3(cos(a0), 0.0, sin(a0))
		var d1: Vector3 = Vector3(cos(a1), 0.0, sin(a1))
		var mid: Vector3 = Vector3(cos((a0 + a1) * 0.5), slope, sin((a0 + a1) * 0.5)).normalized()
		var p0: Vector3 = xform * (d0 * radius_bottom + Vector3(0.0, -half, 0.0))
		var p1: Vector3 = xform * (d1 * radius_bottom + Vector3(0.0, -half, 0.0))
		var p2: Vector3 = xform * (d1 * radius_top + Vector3(0.0, half, 0.0))
		var p3: Vector3 = xform * (d0 * radius_top + Vector3(0.0, half, 0.0))
		quad(key, [p0, p1, p2, p3], (xform.basis * mid).normalized(), UV_PROJECT, colour)
		if cap_top and radius_top > 0.0:
			triangle(key, xform * Vector3(0.0, half, 0.0), p3, p2, (xform.basis * Vector3.UP).normalized(), UV_PROJECT, colour)
		if cap_bottom and radius_bottom > 0.0:
			triangle(key, xform * Vector3(0.0, -half, 0.0), p0, p1, (xform.basis * Vector3.DOWN).normalized(), UV_PROJECT, colour)


func sphere(key: String, xform: Transform3D, radius: float, segments: int, rings: int, colour: Color = Color.WHITE) -> void:
	var grid: Array = []
	for r: int in rings + 1:
		var theta: float = -PI * 0.5 + PI * float(r) / float(rings)
		var row: PackedVector3Array = PackedVector3Array()
		for s: int in segments + 1:
			var phi: float = TAU * float(s) / float(segments)
			row.append(xform * (Vector3(cos(theta) * cos(phi), sin(theta), cos(theta) * sin(phi)) * radius))
		grid.append(row)
	_smooth_grid(key, grid, xform.origin, colour, true)


func torus(key: String, xform: Transform3D, major: float, minor: float, colour: Color = Color.WHITE) -> void:
	var grid: Array = []
	var segments: int = 18
	var sides: int = 6
	for s: int in segments + 1:
		var a: float = TAU * float(s) / float(segments)
		var ring_centre: Vector3 = Vector3(cos(a), 0.0, sin(a)) * major
		var row: PackedVector3Array = PackedVector3Array()
		for k: int in sides + 1:
			var b: float = TAU * float(k) / float(sides)
			var out: Vector3 = Vector3(cos(a), 0.0, sin(a)) * cos(b) + Vector3.UP * sin(b)
			row.append(xform * (ring_centre + out * minor))
		grid.append(row)
	_smooth_grid(key, grid, Vector3.INF, colour, true, func(r: int, c: int) -> Vector3:
		var a: float = TAU * float(r) / float(segments)
		var b: float = TAU * float(c) / float(sides)
		return (xform.basis * (Vector3(cos(a), 0.0, sin(a)) * cos(b) + Vector3.UP * sin(b))).normalized())


## A thin square rod through the points (a cable).
func polyline(key: String, points: Array[Vector3], thickness: float, colour: Color = Color.WHITE) -> void:
	for i: int in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var along: Vector3 = b - a
		if along.length() < 0.001:
			continue
		var up: Vector3 = Vector3.UP if absf(along.normalized().dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var basis: Basis = Basis.looking_at(along.normalized(), up)
		box(key, Transform3D(basis, (a + b) * 0.5), Vector3(thickness, thickness, along.length() + thickness), colour)


# ============================================================
# SOFT SHAPES
# ============================================================

## A box with rounded edges (a superellipsoid: `round_vertical` and `round_horizontal` from 0, sharp, to 1, an ellipsoid), its middle at
## `centre`; `deform` (optional) moves each local point (relative to the middle) before it is placed (the hollow in a pillow).
func soft_box(key: String, centre: Vector3, size: Vector3, round_vertical: float, round_horizontal: float, rings: int, segments: int, deform: Callable) -> void:
	var half: Vector3 = size * 0.5
	var grid: Array = []
	for r: int in rings + 1:
		var theta: float = -PI * 0.5 + PI * float(r) / float(rings)
		var row: PackedVector3Array = PackedVector3Array()
		for s: int in segments + 1:
			var phi: float = TAU * float(s) / float(segments)
			var ct: float = _spow(cos(theta), round_vertical)
			var p: Vector3 = Vector3(half.x * ct * _spow(cos(phi), round_horizontal), half.y * _spow(sin(theta), round_vertical), half.z * ct * _spow(sin(phi), round_horizontal))
			if deform.is_valid():
				p = deform.call(p)
			row.append(centre + p)
		grid.append(row)
	_smooth_grid(key, grid, centre, Color.WHITE, true)


## A blanket on the bed (bed-local: x across, z along, the foot at +z), from its turned-down top edge `z_from` to the foot `z_to` and
## hanging `hang` over the sides and the foot, wrinkled, turned `twist` about the bed's middle and moved `shift` (x, z).
func blanket(key: String, mattress: Vector3, top_y: float, z_from: float, z_to: float, hang: float, twist: float, shift: Vector2, resolution: int) -> void:
	_drape_sheet(key, mattress, top_y + 0.028, z_from, z_to, hang, hang, twist, shift, resolution, 0.012, 7)


## The top sheet folded back over the blanket's top edge: a band across the bed, falling a little over the sides.
func blanket_fold(key: String, mattress: Vector3, top_y: float, z_at: float, twist: float, shift: Vector2) -> void:
	_drape_sheet(key, mattress, top_y + 0.042, z_at - 0.03, z_at + 0.15, 0.14, 0.0, twist, shift, 31, 0.006, 3)


func _drape_sheet(key: String, mattress: Vector3, top_y: float, z_from: float, z_to: float, side_hang: float, foot_hang: float, twist: float, shift: Vector2, resolution: int, wrinkle: float, seed_value: int) -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 3.2
	var half_w: float = mattress.x * 0.5 + 0.015
	var foot: float = mattress.z * 0.5 + 0.02
	var corner: float = 0.07
	var cols: int = resolution
	var rows: int = int(float(resolution) * 1.4)
	var basis: Basis = Basis(Vector3.UP, twist)
	var grid: Array = []
	var z_limit: float = minf(z_to, foot)
	for r: int in rows + 1:
		var v: float = float(r) / float(rows)
		var z_ext: float = lerpf(z_from, z_limit + foot_hang, v)
		var row: PackedVector3Array = PackedVector3Array()
		for c: int in cols + 1:
			var u: float = float(c) / float(cols)
			var x_ext: float = lerpf(-half_w - side_hang, half_w + side_hang, u)
			var ox: float = maxf(absf(x_ext) - half_w, 0.0)
			var oz: float = maxf(z_ext - z_limit, 0.0) if foot_hang > 0.0 else 0.0
			var over: float = sqrt(ox * ox + oz * oz)
			var flat: Vector2 = Vector2(clampf(x_ext, -half_w, half_w), minf(z_ext, z_limit))
			var out: float = 0.0
			var drop: float = 0.0
			if over > 0.0:
				var bend: float = corner * PI * 0.5
				if over < bend:
					var t: float = over / corner
					out = corner * sin(t)
					drop = corner * (1.0 - cos(t))
				else:
					out = corner
					drop = corner + over - bend
				var away: Vector2 = Vector2(signf(x_ext) * ox, oz) / over
				out += 0.005 * sin(flat.y * 13.0 + flat.x * 5.0) * clampf(drop / 0.1, 0.0, 1.0)
				flat += away * out
			var lift: float = noise.get_noise_2d(flat.x, flat.y) * wrinkle
			var p: Vector3 = Vector3(flat.x, top_y - drop + lift, flat.y)
			p = basis * p + Vector3(shift.x, 0.0, shift.y)
			row.append(p)
		grid.append(row)
	# Normals away from a point well inside the bed (the hanging sides face out, the top up; "up" alone flips on the hanging parts).
	_smooth_grid(key, grid, basis * Vector3(0.0, top_y - 0.6, 0.0) + Vector3(shift.x, 0.0, shift.y), Color.WHITE, false)


## A voile panel hanging from the rod: pleated across, a little fuller at the hem.
func curtain(key: String, x_range: Vector2, top_y: float, bottom_y: float, z: float, period: float, depth: float, seed_value: int) -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 2.0
	var cols: int = maxi(int((x_range.y - x_range.x) / period * 8.0), 8)
	var rows: int = 14
	var grid: Array = []
	for r: int in rows + 1:
		var v: float = float(r) / float(rows)
		var row: PackedVector3Array = PackedVector3Array()
		for c: int in cols + 1:
			var x: float = lerpf(x_range.x, x_range.y, float(c) / float(cols))
			var wave: float = sin(TAU * (x - x_range.x) / period) * depth * (1.0 + 0.3 * v)
			var drift: float = noise.get_noise_2d(x * 3.0, v * 2.0) * 0.01 * v
			row.append(Vector3(x + drift * 0.5, lerpf(top_y, bottom_y, v), z + wave + drift))
		grid.append(row)
	_smooth_grid(key, grid, Vector3.INF, Color.WHITE, false, Callable(), Vector3.FORWARD)


## A cloth thrown over the curtain rod: down the room side `front_drop`, over the rod, down the window side `back_drop`; rumpled.
func drape(key: String, x_range: Vector2, rod_y: float, rod_z: float, front_drop: float, back_drop: float, rod_radius: float, seed_value: int) -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 4.0
	var steps_side: int = 12
	var r: float = rod_radius + 0.012
	var cols: int = 28
	var grid: Array = []
	for c: int in cols + 1:
		var u: float = float(c) / float(cols)
		var x: float = lerpf(x_range.x, x_range.y, u)
		# Thrown over, not hung: one end hangs lower than the other, and the hems wander.
		var front: float = front_drop * (0.8 + 0.32 * u + noise.get_noise_2d(x * 0.7, 1.0) * 0.1)
		var back: float = back_drop * (1.08 - 0.25 * u + noise.get_noise_2d(x * 0.7, 5.0) * 0.1)
		var profile: Array[Vector2] = []
		for i: int in steps_side + 1:
			var t: float = float(steps_side - i) / float(steps_side)
			profile.append(Vector2(rod_z - r - 0.012 * t, rod_y - front * t))
		for k: int in range(1, 8):
			var a: float = PI * float(k) / 8.0
			profile.append(Vector2(rod_z - r * cos(a), rod_y + r * sin(a)))
		for i: int in steps_side + 1:
			var t: float = float(i) / float(steps_side)
			profile.append(Vector2(rod_z + r + 0.014 * t, rod_y - back * t))
		var row: PackedVector3Array = PackedVector3Array()
		for i: int in profile.size():
			var p: Vector2 = profile[i]
			var hang: float = clampf((rod_y - p.y) / maxf(back_drop, front_drop), 0.0, 1.0)
			var bump: float = noise.get_noise_2d(x * 2.0, float(i) * 0.3) * 0.02 * hang
			var fold: float = (sin(x * 26.0 + float(i) * 0.04) * 0.6 + sin(x * 47.0 + 1.3) * 0.4) * 0.016 * hang
			row.append(Vector3(x, p.y, p.x + bump + fold * (1.0 if p.x < rod_z else -1.0)))
		grid.append(row)
	# Normals: the room side faces the room, the window side the window, the fold over the rod away from it.
	var arc_from: int = steps_side + 1
	var arc_to: int = steps_side + 7
	_smooth_grid(key, grid, Vector3.INF, Color.WHITE, false, Callable(), Vector3.ZERO, func(_r: int, i: int) -> Vector3:
		if i < arc_from:
			return Vector3.FORWARD
		if i > arc_to:
			return Vector3.BACK
		var a: float = PI * float(i - steps_side) / 8.0
		return Vector3(0.0, sin(a), -cos(a)))


## A small pothos: `count` pointed leaves on short stalks from `base`, some trailing over the pot's rim.
func leaves(key: String, base: Vector3, count: int, spread: float, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in count:
		var around: float = TAU * float(i) / float(count) + rng.randf_range(-0.3, 0.3)
		var out: Vector3 = Vector3(cos(around), 0.0, sin(around))
		var rise: float = rng.randf_range(-0.35, 0.9)
		var reach: float = spread * rng.randf_range(0.35, 0.75)
		var root: Vector3 = base + out * 0.02 + Vector3(0.0, rng.randf_range(0.0, 0.03), 0.0)
		var tip_dir: Vector3 = (out + Vector3(0.0, rise, 0.0)).normalized()
		var leaf_base: Vector3 = root + tip_dir * reach * 0.45
		var length: float = rng.randf_range(0.055, 0.085)
		var tip: Vector3 = leaf_base + (tip_dir + Vector3(0.0, -0.25, 0.0)).normalized() * length
		var side: Vector3 = tip_dir.cross(Vector3.UP).normalized() * length * 0.38
		var middle: Vector3 = (leaf_base + tip) * 0.5 + Vector3(0.0, 0.006, 0.0)
		var tone: Color = Color(0.16, 0.34, 0.13).lerp(Color(0.32, 0.46, 0.18), rng.randf())
		var face: Vector3 = (tip - leaf_base).cross(side).normalized()
		if face.y < 0.0:
			face = -face
		triangle(key, leaf_base, middle + side, tip, face, UV_PROJECT, tone)
		triangle(key, leaf_base, tip, middle - side, face, UV_PROJECT, tone.darkened(0.08))
		polyline(key, [root, leaf_base], 0.003, Color(0.22, 0.32, 0.14))


# ============================================================
# INTERNALS
# ============================================================

func _tool(key: String) -> SurfaceTool:
	if not _tools.has(key):
		var tool: SurfaceTool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = tool
		_keys.append(key)
		_counts[key] = 0
	return _tools[key]


func _vertex(tool: SurfaceTool, p: Vector3, normal: Vector3, uv: Vector2, colour: Color) -> void:
	tool.set_color(colour)
	tool.set_normal(normal)
	tool.set_uv(uv)
	tool.add_vertex(p)


func _uv(p: Vector3, normal: Vector3, uv_mode: int) -> Vector2:
	if uv_mode == UV_TOP:
		return Vector2(p.x, p.z)
	var a: Vector3 = normal.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector2(p.x, p.z)
	if a.x >= a.z:
		return Vector2(p.z, -p.y)
	return Vector2(p.x, -p.y)


func _spow(value: float, exponent: float) -> float:
	return signf(value) * pow(absf(value), exponent)


## A grid of points (rows of columns) as smooth triangles. Normals from the grid itself (or `normal_at(row, col)`), turned away from
## `centre` (when it is finite), towards `orient(row, col)` (when given) or towards `facing`. `closed` joins the last column to the first's
## normals (closed shapes).
func _smooth_grid(key: String, grid: Array, centre: Vector3, colour: Color, closed: bool, normal_at: Callable = Callable(), facing: Vector3 = Vector3.ZERO, orient: Callable = Callable()) -> void:
	var tool: SurfaceTool = _tool(key)
	var base: int = _counts[key]
	var rows: int = grid.size()
	var cols: int = (grid[0] as PackedVector3Array).size()
	var normals: Array[Vector3] = []
	for r: int in rows:
		for c: int in cols:
			var n: Vector3
			if normal_at.is_valid():
				n = normal_at.call(r, c)
			else:
				var c_prev: int = c - 1 if c > 0 else (cols - 2 if closed else 0)
				var c_next: int = c + 1 if c < cols - 1 else (1 if closed else cols - 1)
				var r_prev: int = maxi(r - 1, 0)
				var r_next: int = mini(r + 1, rows - 1)
				var du: Vector3 = (grid[r] as PackedVector3Array)[c_next] - (grid[r] as PackedVector3Array)[c_prev]
				var dv: Vector3 = (grid[r_next] as PackedVector3Array)[c] - (grid[r_prev] as PackedVector3Array)[c]
				n = du.cross(dv)
				var p: Vector3 = (grid[r] as PackedVector3Array)[c]
				if n.length_squared() < 1e-14:
					n = (p - centre) if centre.is_finite() else (facing if facing != Vector3.ZERO else Vector3.UP)
				n = n.normalized()
				if orient.is_valid():
					if n.dot(orient.call(r, c)) < 0.0:
						n = -n
				elif centre.is_finite():
					if n.dot(p - centre) < 0.0:
						n = -n
				elif facing != Vector3.ZERO and n.dot(facing) < 0.0:
					n = -n
			normals.append(n)
	for r: int in rows:
		for c: int in cols:
			var p: Vector3 = (grid[r] as PackedVector3Array)[c]
			_vertex(tool, p, normals[r * cols + c], Vector2(float(c) / float(cols - 1), float(r) / float(rows - 1)), colour)
	for r: int in rows - 1:
		for c: int in cols - 1:
			var i00: int = base + r * cols + c
			var i01: int = i00 + 1
			var i10: int = i00 + cols
			var i11: int = i10 + 1
			_indexed_triangle(tool, grid, cols, base, i00, i10, i11, normals)
			_indexed_triangle(tool, grid, cols, base, i00, i11, i01, normals)
	_counts[key] = base + rows * cols


func _indexed_triangle(tool: SurfaceTool, grid: Array, cols: int, base: int, a: int, b: int, c: int, normals: Array[Vector3]) -> void:
	var pa: Vector3 = _grid_point(grid, cols, a - base)
	var pb: Vector3 = _grid_point(grid, cols, b - base)
	var pc: Vector3 = _grid_point(grid, cols, c - base)
	var face: Vector3 = (pc - pa).cross(pb - pa)
	if face.length_squared() < 1e-16:
		return
	var expected: Vector3 = normals[a - base] + normals[b - base] + normals[c - base]
	if face.dot(expected) < 0.0:
		tool.add_index(a)
		tool.add_index(c)
		tool.add_index(b)
	else:
		tool.add_index(a)
		tool.add_index(b)
		tool.add_index(c)


func _grid_point(grid: Array, cols: int, index: int) -> Vector3:
	@warning_ignore("integer_division")
	var r: int = index / cols
	return (grid[r] as PackedVector3Array)[index % cols]
