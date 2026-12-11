extends Node

## Bakes the photograph in the backpack by the overlook's approach (`TrailBackpack`): the real dream intro (its terrain, its plants, the landmark tree `trail_encounters.tscn` adds) on
## a hazy afternoon (a low sun through the canopy), seen from the trail's edge a step from where the backpack lies, the tree a dozen metres up the trail; and behind the tree, half hidden
## by its trunk and the ferns at its foot, someone standing with their back turned, still: the project's rigged basic model (`SilhouetteFigure`, the "watching" pose) in plain clothes
## (a grey top: a dark one is lost against the foliage). Nobody stands there in the game.
## The print: a 35 mm print's 3:2, a thin white border, the warm, slightly faded colour and grain of a cheap print (not the Polaroids' square cream frame, and by day, not by flash).
##
## Run it with a renderer (not --headless), at 1920x1080:
##   Godot --path . res://tools/bake_trail_photograph.tscn --resolution 1920x1080 -- save
## Without `save` the print goes to `out=<folder>` only (`nofig`: without the figure). Then `--headless --import`.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const SAVE_DIRECTORY: String = "res://.godot/bake_trail_photograph"
const OUT_PATH: String = "res://assets/textures/photos/photo_trail_backpack.png"

## Where it was taken from (x, z; the eye `EYE_HEIGHT` over the ground), and what it is aimed at: the landmark tree (`TREE`, as placed in `trail_encounters.tscn`), `AIM_HEIGHT` up its trunk,
## then turned `PAN_DEGREES` to the right; the lens `FOV` degrees high.
const CAMERA_AT: Vector2 = Vector2(136.4, 17.2)
const EYE_HEIGHT: float = 1.5
const TREE: Vector2 = Vector2(126.6, 11.95)
const AIM_HEIGHT: float = 1.2
const PAN_DEGREES: float = 6.0
const FOV: float = 34.0
## The figure: `BEHIND` metres past the trunk on the line from the camera, `SIDE` across it (+: the camera's right), turned `TURN_DEGREES` from facing straight away; life size.
const BEHIND: float = 0.7
const SIDE: float = -0.5
const TURN_DEGREES: float = -35.0
const FIGURE_SCALE: float = 0.96
## The print, in pixels: its size, and its white border.
const PRINT_SIZE: Vector2i = Vector2i(1200, 800)
const BORDER: int = 18

## The figure's colours by the body part its vertices mostly follow (its strongest bone): skin, hair, a grey top, dark trousers, boots.
const BODY_SHADER: String = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 skin = vec3(0.55, 0.4, 0.32);
uniform vec3 hair = vec3(0.05, 0.04, 0.035);
uniform vec3 top = vec3(0.3, 0.31, 0.32);
uniform vec3 legs = vec3(0.08, 0.08, 0.09);
uniform vec3 boots = vec3(0.05, 0.04, 0.035);
varying float part;
void vertex() {
	uint best = BONE_INDICES.x;
	float w = BONE_WEIGHTS.x;
	if (BONE_WEIGHTS.y > w) { best = BONE_INDICES.y; w = BONE_WEIGHTS.y; }
	if (BONE_WEIGHTS.z > w) { best = BONE_INDICES.z; w = BONE_WEIGHTS.z; }
	if (BONE_WEIGHTS.w > w) { best = BONE_INDICES.w; }
	// 5 and 6 the head: hair (it is seen from behind). 4 the neck, 13 and 14 the hands: skin. 15 to 18 the legs, 19 and up the feet.
	if (best == 5u || best == 6u) { part = 4.0; }
	else if (best == 4u || best == 13u || best == 14u) { part = 0.0; }
	else if (best >= 19u) { part = 3.0; }
	else if (best >= 15u) { part = 2.0; }
	else { part = 1.0; }
}
void fragment() {
	vec3 c = part < 0.5 ? skin : (part < 1.5 ? top : (part < 2.5 ? legs : (part < 3.5 ? boots : hair)));
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
"""

var _level: Node = null
var _terrain: Terrain3D = null
var _camera: Camera3D = null
var _sun: DirectionalLight3D = null


func _ready() -> void:
	var save: bool = OS.get_cmdline_user_args().has("save")
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.substr(4)
	GameSettings.set_text_locale("en", false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), true)
	SaveManager.save_directory = SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "bake", "SAVE_LOCATION_DREAM_INTRO")
	_level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(_level)
	for i: int in 30:
		await get_tree().process_frame
	_level.get_node("DreamIntroController").call("skip_opening")
	for i: int in 30:
		await get_tree().process_frame
	_terrain = _level.get_node("Terrain3D") as Terrain3D
	_set_the_scene()
	_aim()
	if not OS.get_cmdline_user_args().has("nofig"):
		_place_figure()
	var image: Image = await _capture()
	var print_image: Image = _print(image)
	if save:
		print("saved ", OUT_PATH, " ", print_image.save_png(ProjectSettings.globalize_path(OUT_PATH)))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		print("saved ", out.path_join("photo_trail_backpack.png"), " ", print_image.save_png(out.path_join("photo_trail_backpack.png")))
	SaveManager.delete_slot(1)
	get_tree().quit()


## The afternoon: no moon, no torch, no overlays, no backpack (it is the photographer's own), a soft sun and an overcast sky.
func _set_the_scene() -> void:
	var player: Node = get_tree().get_first_node_in_group(&"player")
	var light: Node = player.get("flashlight_controller") if player != null else null
	if light != null:
		light.call("turn_off")
	for layer: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var encounters: Node = _level.get_node_or_null("Scenery/TrailEncounters")
	var backpack: Node3D = encounters.get_node_or_null("Backpack") as Node3D if encounters != null else null
	if backpack != null:
		backpack.visible = false
	var moon: Node3D = _level.get_node_or_null("MoonLight") as Node3D
	if moon != null:
		moon.visible = false
	_camera = Camera3D.new()
	_camera.near = 0.05
	_camera.far = 60.0
	_camera.set_meta(&"keep_far", true)
	_camera.environment = _afternoon()
	_camera.attributes = CameraAttributesPractical.new()
	add_child(_camera)
	_camera.make_current()
	if _terrain.has_method("set_camera"):
		_terrain.call("set_camera", _camera)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color(1.0, 0.94, 0.84)
	_sun.light_energy = 2.2
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 70.0
	add_child(_sun)
	_sun.global_rotation_degrees = Vector3(-24.0, -112.0, 0.0)


func _afternoon() -> Environment:
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.5, 0.56, 0.62)
	sky_material.sky_horizon_color = Color(0.74, 0.76, 0.75)
	sky_material.ground_horizon_color = Color(0.5, 0.52, 0.5)
	sky_material.ground_bottom_color = Color(0.2, 0.21, 0.19)
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# (Filmic, not the game's AgX: a film's greens and its sunlit warmth; AgX greys a daylit forest flat.)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.4
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.69, 0.68)
	env.fog_density = 0.002
	env.fog_sky_affect = 0.4
	return env


func _ground(at: Vector2) -> float:
	return _terrain.data.get_height(Vector3(at.x, 0.0, at.y))


## The camera where the photograph was taken from, aimed at the tree.
func _aim() -> void:
	var eye: Vector3 = Vector3(CAMERA_AT.x, _ground(CAMERA_AT) + EYE_HEIGHT, CAMERA_AT.y)
	var tree: Vector3 = Vector3(TREE.x, _ground(TREE), TREE.y)
	_camera.global_position = eye
	_camera.look_at(tree + Vector3(0.0, AIM_HEIGHT, 0.0), Vector3.UP)
	_camera.global_rotate(Vector3.UP, deg_to_rad(PAN_DEGREES))
	_camera.fov = FOV


## The figure behind the tree (the project's rigged model, posed, in plain clothes).
func _place_figure() -> SilhouetteFigure:
	var eye: Vector3 = Vector3(CAMERA_AT.x, 0.0, CAMERA_AT.y)
	var tree: Vector3 = Vector3(TREE.x, _ground(TREE), TREE.y)
	var away: Vector3 = Vector3(tree.x - eye.x, 0.0, tree.z - eye.z).normalized()
	var right: Vector3 = away.cross(Vector3.UP).normalized()
	var at: Vector3 = tree + away * BEHIND + right * SIDE
	var figure: SilhouetteFigure = SilhouetteFigure.new()
	figure.pose = &"watching"
	add_child(figure)
	var shader: Shader = Shader.new()
	shader.code = BODY_SHADER
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	figure.body.material_override = material
	figure.body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# The model faces +Z: `looking_at` turns -Z to the point given, so it is given the way behind it.
	var facing: Vector3 = away.rotated(Vector3.UP, deg_to_rad(TURN_DEGREES))
	figure.global_transform = Transform3D(Basis.looking_at(-facing, Vector3.UP).scaled(Vector3.ONE * FIGURE_SCALE),
		Vector3(at.x, _ground(Vector2(at.x, at.z)) + SilhouetteFigure.FEET_BELOW * FIGURE_SCALE, at.z))
	print("figure at ", figure.global_position, " facing ", facing)
	return figure


## The picture as the camera sees it, cropped to the print's shape.
func _capture() -> Image:
	for i: int in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var inner: Vector2i = PRINT_SIZE - Vector2i(BORDER * 2, BORDER * 2)
	var height: int = image.get_height()
	var width: int = mini(image.get_width(), int(round(float(height) * float(inner.x) / float(inner.y))))
	@warning_ignore("integer_division")
	return image.get_region(Rect2i((image.get_width() - width) / 2, 0, width, height))


## The print: the picture at the print's size, given a cheap print's colour (a little faded, warm, its blacks lifted, a faint vignette and grain), in a thin white border.
func _print(picture: Image) -> Image:
	var inner: Vector2i = PRINT_SIZE - Vector2i(BORDER * 2, BORDER * 2)
	picture.resize(inner.x, inner.y, Image.INTERPOLATE_LANCZOS)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2611
	for y: int in inner.y:
		for x: int in inner.x:
			var c: Color = picture.get_pixel(x, y)
			var dx: float = (float(x) / inner.x - 0.5) * 2.0
			var dy: float = (float(y) / inner.y - 0.5) * 2.0
			var vignette: float = 1.0 - 0.22 * clampf(dx * dx * 0.8 + dy * dy - 0.35, 0.0, 1.0)
			var lum: float = c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			var faded: Color = c.lerp(Color(lum, lum, lum), 0.12)
			var grain: float = rng.randfn(0.0, 0.014)
			picture.set_pixel(x, y, Color(
				(faded.r * 1.06 * 0.9 + 0.045) * vignette + grain,
				(faded.g * 1.0 * 0.9 + 0.04) * vignette + grain,
				(faded.b * 0.86 * 0.9 + 0.035) * vignette + grain,
				1.0).clamp())
	var paper: Image = Image.create(PRINT_SIZE.x, PRINT_SIZE.y, false, Image.FORMAT_RGBA8)
	paper.fill(Color(0.93, 0.92, 0.88))
	paper.blit_rect(picture, Rect2i(Vector2i.ZERO, inner), Vector2i(BORDER, BORDER))
	# The paper's own slight unevenness, in the border.
	for y: int in PRINT_SIZE.y:
		for x: int in PRINT_SIZE.x:
			var inside: bool = x >= BORDER and x < PRINT_SIZE.x - BORDER and y >= BORDER and y < PRINT_SIZE.y - BORDER
			if inside:
				continue
			var c2: Color = paper.get_pixel(x, y)
			var n: float = rng.randfn(0.0, 0.006)
			paper.set_pixel(x, y, Color(c2.r + n, c2.g + n, c2.b + n, 1.0).clamp())
	return paper
