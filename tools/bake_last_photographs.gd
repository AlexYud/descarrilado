extends Node

## Bakes the two photographs the signal tower's camera prints ("The Last Photographs", `TowerCameraSequence`) into `assets/textures/photos/`:
##
##   photo_last_1.png   the mysterious house at night with its lights on, as the tower's viewfinder shows it (the real `DistantHouse`, from the tower, through a long lens).
##   photo_last_2.png   the same house from the same place, and now someone is in the lit window: standing back in the room to the left of the
##                      window, the head bowed (`DistantHouse.FIGURE_*`; re-baked 2026-12-09 and 2026-12-10 when the figure changed: only this one, the first is unchanged).
##
## They are rendered from a small 3D scene (a viewport of their own) and then given the film's look (the vignette, the grain, the lifted blacks) so that they sit with the others, and put into the
## cream frame of `photo_house.png` (the frame is taken from it, the authored photographs are never written). Run it again when the figure or the rooms change:
##   Godot --path . res://tools/bake_last_photographs.tscn -- save          (needs a renderer: not --headless)
## then `--headless --import`. Without `save` the pictures are written to the folder given by `-- out=<folder>` only (to look at them).

const MODEL: String = "res://assets/models/characters/basic_model/basic_model_rigged.tscn"
const PREFIX: String = "mixamorig_"
const SOURCE: String = "res://assets/textures/photos/photo_house.png"
const OUT_DIRECTORY: String = "res://assets/textures/photos/"
## The picture's size in the print (square).
const SIZE: int = 920
## How far from the house, in its plan's metres, the print is taken (the sky and the ground are scaled with it), and how much larger the sky's backdrop is than it was.
const CAMERA_DISTANCE: float = 130.0
const SKY_SCALE: float = 3.2

const CLOTH_TOP: Color = Color(0.016, 0.05, 0.028)
const CLOTH_LEGS: Color = Color(0.012, 0.014, 0.02)
const SKIN: Color = Color(0.16, 0.09, 0.065)
const HAIR: Color = Color(0.03, 0.022, 0.018)

var _frame: Image = null
var _picture: Rect2i = Rect2i()
var _out: String = ""
var _save: bool = false
## A debug view of the figure alone (`-- view=side|front|back|top`): the camera goes round it and a plain light is added.
var _view: String = ""
var _only: int = 0


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument == "save":
			_save = true
		elif argument.begins_with("out="):
			_out = argument.trim_prefix("out=")
		elif argument.begins_with("view="):
			_view = argument.trim_prefix("view=")
		elif argument.begins_with("only="):
			_only = int(argument.trim_prefix("only="))
	_frame = Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	_frame.convert(Image.FORMAT_RGBA8)
	_picture = _find_picture(_frame)
	print("picture rect: ", _picture)
	if _only == 0 or _only == 1:
		await _house_photo(0)
		await _house_photo(1)
	get_tree().quit(0)


# ============================================================
# THE HOUSE
# ============================================================

## Photographs 1 and 2: the house itself (the same `DistantHouse` the tower looks at, so that the prints match what the viewfinder showed), from the tower's upper floor through a long lens: the house small and dark among its trees under a
## dark sky with a paler mist at the horizon, its two warm windows the one thing lit. With `with_person` someone stands in the focal window (a black silhouette).
func _house_photo(mode: int) -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var world: Node3D = Node3D.new()
	viewport.add_child(world)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.01, 0.014, 0.02)
	environment.glow_enabled = true
	environment.glow_intensity = 0.9
	environment.glow_bloom = 0.2
	environment.glow_hdr_threshold = 0.9
	var camera: Camera3D = Camera3D.new()
	camera.environment = environment
	camera.fov = 15.0
	camera.far = 900.0
	world.add_child(camera)
	# The sky: dark at the top, a paler mist along the horizon, a trace of cloud; and the ground, black, under it.
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	noise.seed = 8
	var sky: Image = Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y: int in 256:
		var v: float = float(y) / 255.0
		for x: int in 256:
			var base: Color = Color(0.05, 0.065, 0.085).lerp(Color(0.26, 0.3, 0.33), smoothstep(0.05, 0.64, v))
			var cloud: float = noise.get_noise_2d(float(x), float(y) * 1.6) * 0.5 + 0.5
			var colour: Color = base * (0.7 + 0.6 * cloud)
			colour = colour.lerp(Color(0.012, 0.016, 0.018), smoothstep(0.7, 0.76, v))
			sky.set_pixel(x, y, Color(colour.r, colour.g, colour.b, 1.0))
	var backdrop: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(130.0, 90.0)
	backdrop.mesh = quad
	var sky_material: StandardMaterial3D = StandardMaterial3D.new()
	sky_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_material.albedo_texture = ImageTexture.create_from_image(sky)
	backdrop.material_override = sky_material
	world.add_child(backdrop)
	backdrop.position = Vector3(0.0, 19.0 * SKY_SCALE, -60.0 * SKY_SCALE - 40.0)
	backdrop.scale = Vector3.ONE * SKY_SCALE
	var black: StandardMaterial3D = StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.012, 0.016, 0.018)
	_box(world, Vector3(1400.0, 0.1, 700.0), Vector3(0.0, -45.0, -100.0), black)
	var house: DistantHouse = DistantHouse.new()
	world.add_child(house)
	house.build()
	house.set_figure(mode == 1)
	# 0: both windows lit; 1: the same with someone in the focal one.
	house.set_windows([1.0 if mode != 2 else 0.0, 1.0])
	# From the tower, along the same line as the viewfinder: the house is now 150 m off at 1.55 times its plan (it was 85 m at 1.4), so it is 63 % of the size it was; the print is taken at `CAMERA_DISTANCE` of its plan (it was 85), the same share nearer than the viewfinder, with the same elevation.
	camera.position = Vector3(0.9 * CAMERA_DISTANCE / 85.0, 3.4 + 1.2 * CAMERA_DISTANCE / 85.0, CAMERA_DISTANCE)
	camera.look_at(Vector3(0.6, 8.0, 0.0), Vector3.UP)
	for i: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = viewport.get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	viewport.queue_free()
	_film_look(picture, 1 + mode)
	_save_picture(picture, ["photo_last_1.png", "photo_last_2.png"][mode], true)

# ============================================================
# MATERIALS AND PRIMITIVES
# ============================================================

func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material, rotation_degrees: Vector3 = Vector3.ZERO) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	parent.add_child(node)
	node.position = at
	node.rotation_degrees = rotation_degrees


# ============================================================
# THE FILM'S LOOK AND THE FRAME
# ============================================================

## The vignette, the grain, the lifted blacks and a slight green-brown cast of the others, and a flat dark border.
func _film_look(image: Image, number: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5 + number
	var size: float = float(image.get_width())
	for y: int in image.get_height():
		for x: int in image.get_width():
			var c: Color = image.get_pixel(x, y)
			var dx: float = (float(x) / size - 0.5) * 2.0
			var dy: float = (float(y) / size - 0.5) * 2.0
			var vignette: float = 1.0 - 0.5 * clampf(dx * dx + dy * dy - 0.25, 0.0, 1.0)
			var grain: float = rng.randfn(0.0, 0.022)
			var lum: float = c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			var toned: Color = c.lerp(Color(lum, lum, lum), 0.22)
			var out: Color = Color(
				toned.r * vignette * 1.03 + 0.018 + grain,
				toned.g * vignette * 1.0 + 0.019 + grain,
				toned.b * vignette * 0.94 + 0.016 + grain,
				1.0
			)
			image.set_pixel(x, y, out.clamp())


## The bounds of the picture inside the cream frame, found from the dark edge of the authored photograph (the frame is the light cream round it).
func _find_picture(frame: Image) -> Rect2i:
	var mid_x: int = 200
	var mid_y: int = 300
	var left: int = 0
	var right: int = frame.get_width() - 1
	var top: int = 0
	var bottom: int = frame.get_height() - 1
	for x: int in range(mid_x, -1, -1):
		if _lum(frame.get_pixel(x, mid_y)) > 0.75:
			left = x + 1
			break
	for x: int in range(mid_x, frame.get_width()):
		if _lum(frame.get_pixel(x, mid_y)) > 0.75:
			right = x - 1
			break
	for y: int in range(mid_y, -1, -1):
		if _lum(frame.get_pixel(mid_x, y)) > 0.75:
			top = y + 1
			break
	for y: int in range(mid_y, frame.get_height()):
		if _lum(frame.get_pixel(mid_x, y)) > 0.75:
			bottom = y - 1
			break
	return Rect2i(left, top, right - left + 1, bottom - top + 1)


func _lum(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.59 + c.b * 0.11


## Saves a print: `image` is the whole print (the house, already in its frame) or, with `picture_only`, a square picture to be put into the frame.
func _save_picture(image: Image, file_name: String, picture_only: bool = false) -> void:
	var print_image: Image = image
	if picture_only:
		print_image = _frame.duplicate()
		image.resize(_picture.size.x, _picture.size.y, Image.INTERPOLATE_BILINEAR)
		print_image.blit_rect(image, Rect2i(Vector2i.ZERO, _picture.size), _picture.position)
		# The thin dark edge the others have round the picture.
		for x: int in range(_picture.position.x, _picture.position.x + _picture.size.x):
			print_image.set_pixel(x, _picture.position.y, Color(0.3, 0.29, 0.26))
			print_image.set_pixel(x, _picture.position.y + _picture.size.y - 1, Color(0.3, 0.29, 0.26))
		for y: int in range(_picture.position.y, _picture.position.y + _picture.size.y):
			print_image.set_pixel(_picture.position.x, y, Color(0.3, 0.29, 0.26))
			print_image.set_pixel(_picture.position.x + _picture.size.x - 1, y, Color(0.3, 0.29, 0.26))
	var directory: String = ProjectSettings.globalize_path(OUT_DIRECTORY) if _save else _out
	if directory == "":
		return

	DirAccess.make_dir_recursive_absolute(directory)
	var error: Error = print_image.save_png(directory.path_join(file_name))
	print("saved ", directory.path_join(file_name), " ", error)
