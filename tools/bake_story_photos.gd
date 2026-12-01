extends Node

## Bakes the North Trail's redesigned Polaroids from the game's own camp and tower (`tests/fig_clearing_test.tscn`: the camp, its props, the signal tower, the night) with people made of the project's rigged
## basic model and hands built here (the model's hands are mittens), lit as an instant camera lights things: a flash at the lens with a fast falloff, the fire's warm spill, the cold night behind.
## The pictures then get the film's look and the cream frame the other prints have (`photo_house.png`'s frame, as `bake_last_photographs.gd` does).
##
##   photo_evening.png        Photo 1, "Affection": Juliana by the fire, laughing, her open hand up toward the lens.
##   photo_sophia_0412.png    Photo 2, "Unease": Juliana asleep, her hand open on the pillow, the train ticket (TREM 0412) slipping from her fingers.
##   photo_sophia_altered.png altered B's: the same bedroll, nobody in it; the pillow bare, no ticket.
##   photo_tower.png          Photo 3, "Horror": the cabin's east window from inside; an open hand flat on the glass from outside, as high as a face, and something below the sill holding its wrist.
##
## Run it with a renderer (not --headless), the window square:
##   Godot --path . res://tools/bake_story_photos.tscn --resolution 1024x1024 -- save [only=evening,sophia,altered,tower]
## Without `save` the prints go to `out=<folder>` only. `scout` renders overview views of the set and prints where things are. Then `--headless --import`.

const SET: String = "res://tests/fig_clearing_test.tscn"
const MODEL: String = "res://assets/models/characters/basic_model/basic_model_rigged.tscn"
const PREFIX: String = "mixamorig_"
const FRAME_SOURCE: String = "res://assets/textures/photos/photo_house.png"
const OUT_DIRECTORY: String = "res://assets/textures/photos/"

## The figure's colours by the part of the body each vertex mostly follows (its strongest bone): skin, the sweater, the trousers, the boots.
const BODY_SHADER: String = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 skin = vec3(0.62, 0.43, 0.33);
uniform vec3 top = vec3(0.32, 0.36, 0.26);
uniform vec3 legs = vec3(0.13, 0.14, 0.17);
uniform vec3 boots = vec3(0.09, 0.07, 0.06);
uniform float roughness_value = 0.8;
varying float part;
void vertex() {
	uint best = BONE_INDICES.x;
	float w = BONE_WEIGHTS.x;
	if (BONE_WEIGHTS.y > w) { best = BONE_INDICES.y; w = BONE_WEIGHTS.y; }
	if (BONE_WEIGHTS.z > w) { best = BONE_INDICES.z; w = BONE_WEIGHTS.z; }
	if (BONE_WEIGHTS.w > w) { best = BONE_INDICES.w; }
	// 4 neck, 5 head, 6 head top, 13 and 14 the hands: skin. 15 to 18 the legs. 19 and up the feet.
	if (best == 4u || best == 5u || best == 6u || best == 13u || best == 14u) { part = 0.0; }
	else if (best >= 19u) { part = 3.0; }
	else if (best >= 15u) { part = 2.0; }
	else { part = 1.0; }
}
void fragment() {
	vec3 c = part < 0.5 ? skin : (part < 1.5 ? top : (part < 2.5 ? legs : boots));
	ALBEDO = c;
	ROUGHNESS = roughness_value;
}
"""

var _save: bool = false
var _out: String = ""
var _only: PackedStringArray = []
var _set: Node3D = null
var _camera: Camera3D = null
var _frame: Image = null
var _picture: Rect2i = Rect2i()
var _skin: StandardMaterial3D = null
var _ticket_image: Image = null


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "save":
			_save = true
		elif arg.begins_with("out="):
			_out = arg.substr(4)
		elif arg.begins_with("only="):
			_only = arg.substr(5).split(",")
	_frame = Image.load_from_file(ProjectSettings.globalize_path(FRAME_SOURCE))
	_frame.convert(Image.FORMAT_RGBA8)
	_picture = _find_picture(_frame)
	_skin = StandardMaterial3D.new()
	_skin.albedo_color = Color(0.62, 0.43, 0.33)
	_skin.roughness = 0.7
	await _load_set()
	if OS.get_cmdline_user_args().has("scout"):
		await _scout()
	else:
		_ticket_image = await _draw_ticket()
		await _shoot_all()
	get_tree().quit()


# ============================================================
# THE SET
# ============================================================

func _load_set() -> void:
	SaveManager.save_directory = "res://.godot/zz_m3/save_bake"
	_set = (load(SET) as PackedScene).instantiate() as Node3D
	add_child(_set)
	for name: String in ["Player", "PlayTestSetup"]:
		var n: Node = _set.get_node_or_null(name)
		if n != null:
			n.queue_free()
	_camera = Camera3D.new()
	_camera.fov = 58.0
	_camera.near = 0.02
	add_child(_camera)
	_camera.make_current()
	for i: int in 20:
		await get_tree().process_frame


func _scout() -> void:
	var camp: Node3D = _set.get_node("FigClearing") as Node3D
	for path: String in ["Scenery/Campfire", "Scenery/CampTable", "Scenery/Tent", "Scenery/Tent2", "Props/PhotoAlbum", "Props/CassetteRecorder"]:
		var n: Node3D = camp.get_node_or_null(path) as Node3D
		print("AT ", path, " ", camp.to_local(n.global_position) if n != null else "-")
	var dressing: Node3D = camp.get_node_or_null("CampDressing") as Node3D
	if dressing != null:
		for child: Node in dressing.get_children():
			if child is Node3D:
				print("DRESSING ", child.name, " ", camp.to_local((child as Node3D).global_position))
		var bedrolls: Node3D = dressing.find_child("Bedrolls", true, false) as Node3D
		if bedrolls != null:
			for child: Node in bedrolls.find_children("*", "Node3D", true, false):
				print("  BEDROLL ", str(bedrolls.get_path_to(child)), " ", camp.to_local((child as Node3D).global_position))
	var tower: Node3D = _set.find_child("SignalTower", true, false) as Node3D
	print("TOWER at ", tower.global_position if tower != null else "-")
	var views: Array = [[Vector3(0.0, 9.0, 6.0), Vector3(0.0, 0.0, -0.5)], [Vector3(-3.0, 2.0, 1.5), Vector3(-1.25, 0.2, -1.1)], [Vector3(2.0, 1.6, 2.5), Vector3(0.0, 0.3, 0.0)]]
	for i: int in views.size():
		_camera.global_position = camp.to_global(views[i][0])
		_camera.look_at(camp.to_global(views[i][1]), Vector3.UP)
		for k: int in 4:
			await get_tree().process_frame
		var img: Image = get_viewport().get_texture().get_image()
		img.save_jpg("%s/scout_%d.jpg" % [_out if _out != "" else "res://.godot/zz_m3", i], 0.85)
		print("SCOUT ", i)


# ============================================================
# THE FILM, THE FRAME
# ============================================================

## The vignette, the grain, the lifted blacks and a slight green-brown cast of the other prints (as `bake_last_photographs.gd`), and the flash's hot centre falling off toward the corners.
func _film_look(image: Image, number: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11 + number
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


## The bounds of the picture inside the cream frame (as `bake_last_photographs.gd`).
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


## A square picture put into the cream frame and saved (to the photographs' folder with `save`, else to `out`).
func _save_print(image: Image, file_name: String) -> void:
	var print_image: Image = _frame.duplicate()
	image.resize(_picture.size.x, _picture.size.y, Image.INTERPOLATE_LANCZOS)
	print_image.blit_rect(image, Rect2i(Vector2i.ZERO, _picture.size), _picture.position)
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
	print("saved ", directory.path_join(file_name), " ", print_image.save_png(directory.path_join(file_name)))


## (The ticket's face, as `bake_photo_clues.gd` draws it.)
func _draw_ticket() -> Image:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(560, 300)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var paper: ColorRect = ColorRect.new()
	paper.color = Color(0.88, 0.84, 0.71)
	paper.size = Vector2(Vector2i(560, 300))
	viewport.add_child(paper)
	var stripe: ColorRect = ColorRect.new()
	stripe.color = Color(0.46, 0.15, 0.13)
	stripe.position = Vector2(0.0, 22.0)
	stripe.size = Vector2(Vector2i(560, 300).x, 26.0)
	viewport.add_child(stripe)
	var font: SystemFont = SystemFont.new()
	font.font_names = PackedStringArray(["Courier New", "Consolas", "DejaVu Sans Mono", "monospace"])
	font.font_weight = 700
	_text(viewport, "PASSAGEM · TREM", Vector2(36.0, 66.0), 34, font, Color(0.16, 0.13, 0.1))
	_text(viewport, "0412", Vector2(36.0, 104.0), 150, font, Color(0.1, 0.08, 0.07))
	# A dashed tear line near the right edge.
	for i: int in 12:
		var dash: ColorRect = ColorRect.new()
		dash.color = Color(0.5, 0.45, 0.36)
		dash.position = Vector2(470.0, 62.0 + 20.0 * float(i))
		dash.size = Vector2(3.0, 10.0)
		viewport.add_child(dash)
	for i: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = viewport.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	viewport.queue_free()
	return img


func _text(parent: Node, text: String, at: Vector2, size: int, font: Font, color: Color) -> void:
	var label: Label = Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	parent.add_child(label)


# ============================================================
# THE SHOTS
# ============================================================

func _wanted(id: String) -> bool:
	return _only.is_empty() or _only.has(id)


func _shoot_all() -> void:
	if _wanted("evening"):
		await _shot_evening()
	if _wanted("sophia"):
		await _shot_asleep(false)
	if _wanted("altered"):
		await _shot_asleep(true)
	if _wanted("tower"):
		await _shot_window()
	if _wanted("station"):
		_paint_station()


## Photo 1, "Affection". By the fire, close: Juliana on a log facing the lens, turned a little away as she laughs, her open hand thrown up toward the lens over half her face (the flash makes it soft and
## pale); her hair, her jaw and her smile at the edge of the hand, the enamel cup in her other hand; the fire behind her shoulder. Sophia's picture: the one she kept because Juliana was happy in it.
func _shot_evening() -> void:
	var camp: Node3D = _camp()
	var fire: Vector3 = camp.to_global(Vector3(0.96, 0.0, 2.76))
	var u: Vector3 = Vector3(-0.8, 0.0, -0.6).normalized()
	var seat: Vector3 = fire + u * 1.15
	var things: Array[Node] = []
	var cam_dir: Vector3 = u.rotated(Vector3.UP, deg_to_rad(-22.0))
	# (The model faces -Z: turned to the lens, then a little away as she laughs.)
	var facing_yaw: float = atan2(cam_dir.x, cam_dir.z) + deg_to_rad(24.0)
	things.append(_log(seat + Vector3(0.0, 0.17, 0.0), 1.3, 0.17, facing_yaw + PI * 0.5))
	var person: Node3D = _person({"top": Vector3(0.11, 0.13, 0.1), "legs": Vector3(0.07, 0.08, 0.1), "skin": Vector3(0.6, 0.42, 0.33)}, {
		"Spine": Vector3(10.0, 0.0, 0.0), "Spine1": Vector3(6.0, 0.0, 0.0), "Spine2": Vector3(2.0, 0.0, 0.0),
		"Neck": Vector3(-6.0, -6.0, 0.0), "Head": Vector3(-16.0, -14.0, 10.0),
		"LeftUpLeg": Vector3(-88.0, 0.0, -6.0), "RightUpLeg": Vector3(-84.0, 0.0, 8.0), "LeftLeg": Vector3(92.0, 0.0, 0.0), "RightLeg": Vector3(86.0, 0.0, 0.0),
		"LeftArm": Vector3(40.0, 0.0, -58.0), "LeftForeArm": Vector3(0.0, -70.0, 0.0),
		"RightArm": Vector3(0.0, 0.0, 62.0), "RightForeArm": Vector3(0.0, 10.0, 0.0),
	}, true)
	person.global_transform = Transform3D(Basis(Vector3.UP, facing_yaw), seat + Vector3(0.0, 0.34 + 0.45, 0.0))
	things.append(person)
	var head: Vector3 = _bone_world(person, "Head") + Vector3(0.0, 0.07, 0.0)
	var eye: Vector3 = head + cam_dir * 0.78 + Vector3(0.0, -0.06, 0.0)
	_place_camera(eye, head + Vector3(0.0, -0.07, 0.0) - cam_dir.cross(Vector3.UP) * 0.04, 50.0)
	# The hand: between the lens and her face, over its left half (her right hand), palm to the lens, the fingers apart; the sleeve back toward her shoulder.
	var side: Vector3 = cam_dir.cross(Vector3.UP).normalized()
	var hand_at: Vector3 = head + cam_dir * 0.22 - side * 0.085 + Vector3(0.0, -0.06, 0.0)
	var hand: Node3D = _open_hand(0.22, 0.12, _skin_mat(Color(0.66, 0.47, 0.37)))
	hand.global_transform = Transform3D(_facing(hand_at, eye, deg_to_rad(14.0)), hand_at)
	things.append(hand)
	things.append(_sleeve(_bone_world(person, "RightShoulder") + Vector3(0.0, -0.1, 0.0) + cam_dir * 0.05, hand_at - hand.global_basis.y * 0.015, 0.042, Vector3(0.2, 0.24, 0.17)))
	things.append(_cup(_bone_world(person, "LeftHand") + Vector3(0.0, -0.02, 0.0)))
	things.append(_flash(0.75))
	things.append(_warm(fire + Vector3(0.0, 0.5, 0.0), 3.2, 4.0))
	things.append(_ember_glow(fire + Vector3(0.0, 0.3, 0.0)))
	things.append(_warm(head - cam_dir * 0.55 + side * 0.35 + Vector3(0.0, 0.05, 0.0), 2.2, 1.5))
	await _expose("photo_evening.png", 1)
	_clear(things)


## Photo 2, "Unease", and altered B's. From over Juliana's bedroll, before Sophia goes up the tower: Juliana asleep in her bag on her side, turned away (her hair on the pillow); one hand out on the
## pillow by her face, open, palm up, the train ticket slipping from her fingers (TREM 0412, the flash catching it). Altered: the same picture with nobody in the bag, the bag flat, the pillow bare.
func _shot_asleep(empty: bool) -> void:
	var camp: Node3D = _camp()
	var roll: Node3D = camp.find_child("Bedrolls", true, false).get_node("Juliana") as Node3D
	roll.visible = false
	var things: Array[Node] = []
	var frame: Transform3D = roll.global_transform
	things.append(_box_at(frame, Vector3(0.6, 0.025, 1.85), Vector3(0.0, 0.0125, 0.0), Color(0.42, 0.24, 0.1)))
	var pillow_at: Vector3 = Vector3(0.0, 0.06, -1.85 * 0.5 + 0.16)
	things.append(_box_at(frame, Vector3(0.36, 0.07, 0.2), pillow_at, Color(0.5, 0.47, 0.4), Vector3(0.0, -8.0, 0.0)))
	if empty:
		things.append(_box_at(frame, Vector3(0.56, 0.05, 1.35), Vector3(0.0, 0.05, 0.22), Color(0.1, 0.2, 0.14)))
		things.append(_box_at(frame, Vector3(0.56, 0.02, 0.12), Vector3(0.0, 0.085, -0.43), Color(0.42, 0.4, 0.3)))
	else:
		things.append(_capsule_at(frame, 0.16, 1.45, Vector3(0.03, 0.14, 0.2), Vector3(90.0, 0.0, 0.0), Color(0.1, 0.2, 0.14), Vector3(1.3, 1.0, 0.85)))
		things.append(_box_at(frame, Vector3(0.46, 0.025, 0.06), Vector3(0.03, 0.2, -0.47), Color(0.42, 0.4, 0.3), Vector3(-25.0, 0.0, 0.0)))
		# Her head on the pillow, on its side, turned away: hair.
		things.append(_hair_head(frame * (pillow_at + Vector3(-0.03, 0.12, 0.04)), frame.basis * Basis(Vector3.FORWARD, deg_to_rad(-80.0)) * Basis(Vector3.UP, deg_to_rad(160.0)), 0.085, false))
		# The hand: out at the pillow's near edge, open, palm up, the forearm back into the bag.
		var hand_at: Vector3 = frame * (pillow_at + Vector3(0.2, 0.05, 0.12))
		var palm_up: Basis = frame.basis * Basis(Vector3.UP, deg_to_rad(-70.0)) * Basis(Vector3.RIGHT, deg_to_rad(-90.0))
		var hand: Node3D = _open_hand(0.2, 0.35, _skin_mat(Color(0.66, 0.47, 0.37)))
		hand.global_transform = Transform3D(palm_up, hand_at)
		things.append(hand)
		things.append(_sleeve(frame * (pillow_at + Vector3(0.12, 0.1, 0.42)), hand_at - palm_up.y * 0.015, 0.036, Vector3(0.16, 0.16, 0.17)))
		var ticket: Node3D = _ticket_card()
		ticket.global_transform = Transform3D(palm_up * Basis(Vector3.BACK, deg_to_rad(102.0)) * Basis(Vector3.RIGHT, deg_to_rad(34.0)), hand_at + palm_up.y * 0.1 + palm_up.z * 0.02 - palm_up.x * 0.045)
		things.append(ticket)
	var aim: Vector3 = frame * (pillow_at + Vector3(0.1, 0.06, 0.12))
	if OS.get_cmdline_user_args().has("near"):
		for n: Node in _set.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = n as MeshInstance3D
			if m.is_visible_in_tree() and m.global_position.distance_to(aim) < 1.2 and not things.has(m):
				print("NEAR ", m.get_path(), " ", m.global_position.distance_to(aim), " ", m.get_aabb().size)
	var eye: Vector3 = aim + frame.basis * Vector3(0.12, 0.0, 0.42) + Vector3(0.0, 0.62, 0.0)
	_place_camera(eye, aim, 48.0)
	things.append(_flash(1.25))
	await _expose("photo_sophia_altered.png" if empty else "photo_sophia_0412.png", 3 if empty else 2)
	_clear(things)
	roll.visible = true


## Photo 3, "Horror". The signal tower's cabin, the east window from inside, as she stood to photograph the house: on the other side of the glass, as high as a face (the cabin is high over the forest),
## an open hand pressed flat, the fingers spread as in Photo 1, palm to the lens; under it, just above the sill, something dark has the wrist. The flash on the frame; the night behind.
func _shot_window() -> void:
	var tower: Node3D = _set.find_child("SignalTower", true, false) as Node3D
	var things: Array[Node] = []
	var forward: Vector3 = (tower.global_basis * Vector3.FORWARD).normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var eye: Vector3 = tower.to_global(Vector3(-0.72, SignalTowerBuilder.BASE_HEIGHT + 1.55, -1.15 + 0.55))
	var space: PhysicsDirectSpaceState3D = tower.get_world_3d().direct_space_state
	var glass: Vector3 = eye + forward * 1.2
	for k: int in 20:
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + forward * 4.0 + Vector3(0.0, -0.3, 0.0)))
		if not hit.is_empty():
			glass = hit["position"] as Vector3
			break
		await get_tree().physics_frame
	var plane: float = (glass - eye).dot(forward)
	print("WINDOW at ", plane, " m")
	eye = eye + forward * maxf(plane - 0.85, 0.0)
	var hand_at: Vector3 = eye + forward * 0.95 + right * -0.06 + Vector3(0.0, -0.04, 0.0)
	var hand: Node3D = _open_hand(0.24, 0.02, _skin_mat(Color(0.55, 0.45, 0.4)))
	hand.global_transform = Transform3D(_facing(hand_at, eye, deg_to_rad(10.0)), hand_at)
	hand.scale = Vector3.ONE * 1.05
	things.append(hand)
	var wrist: Vector3 = hand_at - hand.global_basis.y * 0.012
	things.append(_sleeve(wrist + Vector3(0.06, -0.42, 0.0) + forward * 0.16, wrist, 0.042, Vector3(0.52, 0.43, 0.38), true))
	# Something under it has the wrist: a darker hand from below, the fingers round it.
	var grip_at: Vector3 = wrist + Vector3(0.07, -0.1, 0.0) + forward * 0.02
	var grip: Node3D = _open_hand(0.05, 0.95, _skin_mat(Color(0.16, 0.15, 0.15)))
	grip.global_transform = Transform3D(_facing(grip_at, eye, deg_to_rad(100.0)), grip_at)
	grip.scale = Vector3.ONE * 1.45
	things.append(grip)
	things.append(_sleeve(grip_at + right * 0.18 + Vector3(0.0, -0.45, 0.0) + forward * 0.1, grip_at, 0.033, Vector3(0.05, 0.05, 0.06), true))
	_place_camera(eye, hand_at + Vector3(0.0, -0.08, 0.0) + right * 0.04, 56.0)
	things.append(_flash(1.3))
	await _expose("photo_tower.png", 4)
	_clear(things)


# ============================================================
# MAKING THINGS
# ============================================================

func _camp() -> Node3D:
	return _set.get_node("FigClearing") as Node3D


## The rigged basic model posed by bone angles (degrees), coloured by the body shader, with hair (long: down the back).
func _person(colours: Dictionary, angles: Dictionary, long_hair: bool) -> Node3D:
	var model: Node3D = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(model)
	var skeleton: Skeleton3D = model.get_node("Skeleton3D") as Skeleton3D
	var body: MeshInstance3D = skeleton.get_node("Body") as MeshInstance3D
	var shader: Shader = Shader.new()
	shader.code = BODY_SHADER
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	for key: String in colours:
		material.set_shader_parameter(key, colours[key])
	body.material_override = material
	skeleton.reset_bone_poses()
	for bone_name: String in angles:
		var bone: int = skeleton.find_bone(PREFIX + bone_name)
		if bone < 0:
			continue
		var d: Vector3 = angles[bone_name] as Vector3
		skeleton.set_bone_pose_rotation(bone, Basis.from_euler(Vector3(deg_to_rad(d.x), deg_to_rad(d.y), deg_to_rad(d.z))).get_rotation_quaternion())
	var attach: BoneAttachment3D = BoneAttachment3D.new()
	attach.bone_name = PREFIX + "Head"
	skeleton.add_child(attach)
	var hair: MeshInstance3D = MeshInstance3D.new()
	var cap: SphereMesh = SphereMesh.new()
	cap.radius = 0.118
	cap.height = 0.24
	hair.mesh = cap
	hair.material_override = _plain(Color(0.12, 0.08, 0.055), 0.55)
	attach.add_child(hair)
	hair.position = Vector3(0.0, 0.12, -0.035)
	hair.scale = Vector3(1.02, 0.92, 1.1)
	if long_hair:
		# Long hair falling either side of the face, over the shoulders.
		for side: float in [-1.0, 1.0]:
			var lock: MeshInstance3D = MeshInstance3D.new()
			var strand: CapsuleMesh = CapsuleMesh.new()
			strand.radius = 0.05
			strand.height = 0.34
			lock.mesh = strand
			lock.material_override = hair.material_override
			attach.add_child(lock)
			lock.position = Vector3(side * 0.095, 0.0, 0.0)
			lock.rotation_degrees = Vector3(8.0, 0.0, side * -6.0)
			lock.scale = Vector3(0.75, 1.0, 1.0)
		var fall: MeshInstance3D = MeshInstance3D.new()
		var capsule: CapsuleMesh = CapsuleMesh.new()
		capsule.radius = 0.1
		capsule.height = 0.36
		fall.mesh = capsule
		fall.material_override = hair.material_override
		attach.add_child(fall)
		fall.position = Vector3(0.0, -0.02, -0.08)
		fall.scale = Vector3(1.05, 1.0, 0.55)
	return model


func _bone_world(person: Node3D, bone_name: String) -> Vector3:
	var skeleton: Skeleton3D = person.get_node("Skeleton3D") as Skeleton3D
	var bone: int = skeleton.find_bone(PREFIX + bone_name)
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


## An open hand (the wrist at the origin, the fingers along +Y, the palm facing +Z): a soft palm, four fingers and a thumb, `spread` (0 to 1) apart, `curl` (0 open, 1 closed) bent at two joints.
func _open_hand(spread: float, curl: float, skin: Material) -> Node3D:
	var hand: Node3D = Node3D.new()
	hand.name = "Hand"
	add_child(hand)
	_capsule(hand, 0.043, 0.1, Vector3(0.0, 0.05, 0.0), Vector3.ZERO, skin, Vector3(1.0, 1.0, 0.42))
	var lengths: Array[float] = [0.072, 0.082, 0.078, 0.064]
	for i: int in 4:
		var x: float = -0.03 + 0.02 * float(i)
		var finger: Node3D = Node3D.new()
		hand.add_child(finger)
		finger.position = Vector3(x, 0.095, 0.0)
		finger.rotation = Vector3(0.0, 0.0, deg_to_rad((float(i) - 1.5) * -9.0 * spread * 2.0))
		var first: float = lengths[i] * 0.55
		var joint: Node3D = Node3D.new()
		finger.add_child(joint)
		joint.rotation = Vector3(deg_to_rad(curl * 60.0), 0.0, 0.0)
		_capsule(joint, 0.0095, first + 0.019, Vector3(0.0, first * 0.5, 0.0), Vector3.ZERO, skin)
		var tip: Node3D = Node3D.new()
		joint.add_child(tip)
		tip.position = Vector3(0.0, first, 0.0)
		tip.rotation = Vector3(deg_to_rad(curl * 75.0), 0.0, 0.0)
		_capsule(tip, 0.0088, lengths[i] - first + 0.018, Vector3(0.0, (lengths[i] - first) * 0.5, 0.0), Vector3.ZERO, skin)
	var thumb: Node3D = Node3D.new()
	hand.add_child(thumb)
	thumb.position = Vector3(0.038, 0.03, 0.006)
	thumb.rotation = Vector3(deg_to_rad(curl * 40.0), 0.0, deg_to_rad(-38.0 - 20.0 * spread))
	_capsule(thumb, 0.011, 0.07, Vector3(0.0, 0.032, 0.0), Vector3.ZERO, skin)
	return hand


## A sleeve (or a bare arm, `bare`) from `from` to `to`.
func _sleeve(from: Vector3, to: Vector3, radius: float, colour: Vector3, bare: bool = false) -> Node3D:
	var arm: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius * 0.85
	mesh.bottom_radius = radius
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 14
	arm.mesh = mesh
	arm.material_override = _plain(Color(colour.x, colour.y, colour.z), 0.85 if not bare else 0.7)
	add_child(arm)
	var up: Vector3 = (to - from).normalized()
	var axis: Vector3 = Vector3.UP.cross(up)
	var turn: Basis = Basis(axis.normalized(), Vector3.UP.angle_to(up)) if axis.length() > 0.0001 else Basis.IDENTITY
	arm.global_transform = Transform3D(turn, (from + to) * 0.5)
	return arm


## A basis for a hand at `at` whose palm (+Z) faces `toward`, the fingers up, turned `roll` about the palm's normal.
func _facing(at: Vector3, toward: Vector3, roll: float) -> Basis:
	var z: Vector3 = (toward - at).normalized()
	var x: Vector3 = Vector3.UP.cross(z).normalized()
	var y: Vector3 = z.cross(x).normalized()
	return Basis(x, y, z) * Basis(Vector3.BACK, roll)


## A head lying on the pillow seen from behind: hair over a skull, a little of the ear's skin.
func _hair_head(at: Vector3, basis: Basis, radius: float, with_fall: bool = true) -> Node3D:
	var head: Node3D = Node3D.new()
	add_child(head)
	head.global_transform = Transform3D(basis, at)
	var skull: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	skull.mesh = sphere
	skull.material_override = _skin_mat(Color(0.62, 0.44, 0.35))
	head.add_child(skull)
	skull.scale = Vector3(0.8, 0.95, 0.85)
	if not with_fall:
		var spread: MeshInstance3D = MeshInstance3D.new()
		var flat: CapsuleMesh = CapsuleMesh.new()
		flat.radius = radius * 0.9
		flat.height = radius * 3.4
		spread.mesh = flat
		spread.material_override = _plain(Color(0.12, 0.08, 0.055), 0.55)
		head.add_child(spread)
		spread.position = Vector3(0.0, -radius * 0.2, -radius * 0.7)
		spread.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		spread.scale = Vector3(0.45, 0.8, 1.0)
	var hair: MeshInstance3D = MeshInstance3D.new()
	var cap: SphereMesh = SphereMesh.new()
	cap.radius = radius * 1.12
	cap.height = radius * 2.3
	hair.mesh = cap
	hair.material_override = _plain(Color(0.12, 0.08, 0.055), 0.55)
	head.add_child(hair)
	hair.position = Vector3(0.0, 0.015, -0.02)
	if not with_fall:
		return head
	var fall: MeshInstance3D = MeshInstance3D.new()
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = radius * 3.6
	fall.mesh = capsule
	fall.material_override = hair.material_override
	head.add_child(fall)
	fall.position = Vector3(0.0, -radius * 0.9, -radius * 0.55)
	fall.scale = Vector3(1.15, 1.0, 0.5)
	return head


## The train ticket as a card in the world (the same face as the wagon's: a cream paper, a maroon band, PASSAGEM · TREM and the number large).
func _ticket_card() -> Node3D:
	var card: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.115, 0.062)
	card.mesh = quad
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(_ticket_image)
	material.roughness = 0.85
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	card.material_override = material
	add_child(card)
	return card


func _cup(at: Vector3) -> Node3D:
	var cup: Node3D = Node3D.new()
	add_child(cup)
	cup.global_position = at
	var body: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.042
	mesh.bottom_radius = 0.036
	mesh.height = 0.085
	body.mesh = mesh
	body.material_override = _plain(Color(0.2, 0.36, 0.55), 0.35)
	cup.add_child(body)
	var rim: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.038
	torus.outer_radius = 0.045
	rim.mesh = torus
	rim.material_override = _plain(Color(0.85, 0.85, 0.82), 0.3)
	cup.add_child(rim)
	rim.position = Vector3(0.0, 0.043, 0.0)
	return cup


func _log(at: Vector3, length: float, radius: float, yaw: float) -> Node3D:
	var log_mesh: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 1.05
	mesh.height = length
	log_mesh.mesh = mesh
	log_mesh.material_override = _plain(Color(0.33, 0.22, 0.14), 0.95)
	add_child(log_mesh)
	log_mesh.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI * 0.5), at)
	return log_mesh


func _box_at(frame: Transform3D, size: Vector3, at: Vector3, colour: Color, degrees: Vector3 = Vector3.ZERO) -> Node3D:
	var box: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	box.material_override = _plain(colour, 0.95)
	add_child(box)
	box.global_transform = frame * Transform3D(Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))), at)
	return box


func _capsule_at(frame: Transform3D, radius: float, height: float, at: Vector3, degrees: Vector3, colour: Color, scale: Vector3 = Vector3.ONE) -> Node3D:
	var node: Node3D = Node3D.new()
	add_child(node)
	node.global_transform = frame
	_capsule(node, radius, height, at, degrees, _plain(colour, 0.9), scale)
	return node


func _capsule(parent: Node3D, radius: float, height: float, at: Vector3, degrees: Vector3, material: Material, scale: Vector3 = Vector3.ONE) -> void:
	var piece: MeshInstance3D = MeshInstance3D.new()
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.0)
	mesh.radial_segments = 16
	mesh.rings = 6
	piece.mesh = mesh
	piece.material_override = material
	parent.add_child(piece)
	piece.position = at
	piece.rotation_degrees = degrees
	piece.scale = scale


func _plain(colour: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = roughness
	return material


func _skin_mat(colour: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = _plain(colour, 0.6)
	material.rim_enabled = true
	material.rim = 0.25
	return material


# ============================================================
# LIGHT, EXPOSURE
# ============================================================

func _place_camera(eye: Vector3, target: Vector3, fov: float) -> void:
	_camera.global_position = eye
	_camera.look_at(target, Vector3.UP)
	_camera.fov = fov


## The instant camera's flash: a wide spot at the lens with a fast falloff.
func _flash(energy: float) -> Light3D:
	var flash: SpotLight3D = SpotLight3D.new()
	flash.light_color = Color(1.0, 0.97, 0.92)
	flash.light_energy = energy
	flash.spot_range = 7.0
	flash.spot_attenuation = 1.6
	flash.spot_angle = 50.0
	flash.spot_angle_attenuation = 0.8
	flash.shadow_enabled = true
	flash.light_volumetric_fog_energy = 0.0
	add_child(flash)
	flash.global_transform = _camera.global_transform.translated_local(Vector3(0.05, 0.06, 0.0))
	return flash


func _warm(at: Vector3, energy: float, reach: float) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.3)
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	add_child(light)
	light.global_position = at
	return light


## Renders the frame, gives it the film's look and frames it.
func _expose(file_name: String, number: int) -> void:
	for i: int in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var side: int = mini(image.get_width(), image.get_height())
	image = image.get_region(Rect2i((image.get_width() - side) / 2, (image.get_height() - side) / 2, side, side))
	if _out != "":
		image.save_png(_out.path_join("raw_" + file_name))
	_film_look(image, number)
	_save_print(image, file_name)


func _clear(things: Array[Node]) -> void:
	for node: Node in things:
		if is_instance_valid(node):
			node.queue_free()
	await get_tree().process_frame


## The fire seen behind her: a soft warm glow (a billboard, blurred by the picture's distance), and the embers' light on the ground round it.
func _ember_glow(at: Vector3) -> Node3D:
	var glow: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	glow.mesh = quad
	var image: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in 64:
		for x: int in 64:
			var d: float = Vector2(float(x) - 31.5, float(y) - 31.5).length() / 32.0
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 0.62, 0.28, a * a * a))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.albedo_color = Color(1.4, 1.1, 0.9, 1.0)
	glow.material_override = material
	add_child(glow)
	glow.global_position = at
	return glow


# ============================================================
# THE STATION (a painted print)
# ============================================================

## "Juli at the station" (the album's third fixed print, `photo_memory_3.png`, painted flat like the others): the same picture, but she has turned her head back over her shoulder to the lens (her cheek a
## crescent at the edge of her hair) and put her open hand up at it, playful, the fingers apart: the first time the gesture is seen, and the most ordinary. Written to `photo_memory_3_turned.png` (the original
## stays: `bake_altered_memories.gd` paints the empty bench from it).
func _paint_station() -> void:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(OUT_DIRECTORY + "photo_memory_3.png"))
	image.convert(Image.FORMAT_RGBA8)
	var hair: Color = image.get_pixel(500, 456)
	var top: Color = image.get_pixel(500, 600)
	var skin: Color = Color(0.86, 0.66, 0.52)
	var skin_shade: Color = Color(0.74, 0.54, 0.42)
	# The cheek, turned toward the lens: a crescent of skin at the right of the hair.
	_ellipse(image, Vector2(538.0, 470.0), Vector2(60.0, 70.0), 0.0, skin_shade)
	_ellipse(image, Vector2(534.0, 466.0), Vector2(55.0, 66.0), 0.0, skin)
	_ellipse(image, Vector2(486.0, 452.0), Vector2(76.0, 84.0), 0.0, hair)
	# The arm raised from her right shoulder, the sleeve, to the hand by her face.
	_capsule_2d(image, Vector2(598.0, 548.0), Vector2(646.0, 438.0), 25.0, top)
	_capsule_2d(image, Vector2(646.0, 438.0), Vector2(654.0, 412.0), 15.0, skin_shade)
	# The open hand, palm to the lens, the fingers apart.
	var palm: Vector2 = Vector2(660.0, 376.0)
	var finger_ends: Array[Vector2] = [Vector2(-34.0, -66.0), Vector2(-10.0, -80.0), Vector2(14.0, -78.0), Vector2(36.0, -62.0)]
	var finger_roots: Array[Vector2] = [Vector2(-24.0, -24.0), Vector2(-8.0, -30.0), Vector2(8.0, -30.0), Vector2(23.0, -24.0)]
	for i: int in 4:
		_capsule_2d(image, palm + finger_roots[i], palm + finger_ends[i], 9.5, skin)
	_capsule_2d(image, palm + Vector2(-26.0, 10.0), palm + Vector2(-58.0, -14.0), 10.5, skin)
	_ellipse(image, palm, Vector2(33.0, 37.0), 0.0, skin)
	# A little shade under the fingers' roots and a line of the palm, in the print's flat way.
	_capsule_2d(image, palm + Vector2(-18.0, -6.0), palm + Vector2(16.0, -10.0), 2.2, skin_shade)
	_regrain(image, Rect2i(400, 280, 330, 290), 41)
	image.save_png(ProjectSettings.globalize_path(OUT_DIRECTORY + "photo_memory_3_turned.png") if _save else _out.path_join("photo_memory_3_turned.png"))
	print("saved photo_memory_3_turned.png")


func _ellipse(image: Image, centre: Vector2, radii: Vector2, _turn: float, colour: Color) -> void:
	for y: int in range(int(centre.y - radii.y) - 1, int(centre.y + radii.y) + 2):
		for x: int in range(int(centre.x - radii.x) - 1, int(centre.x + radii.x) + 2):
			var d: float = pow((float(x) - centre.x) / radii.x, 2.0) + pow((float(y) - centre.y) / radii.y, 2.0)
			if d <= 1.0:
				var edge: float = clampf((1.0 - d) * radii.x * 0.5, 0.0, 1.0)
				image.set_pixel(x, y, image.get_pixel(x, y).lerp(colour, edge))


func _capsule_2d(image: Image, a: Vector2, b: Vector2, radius: float, colour: Color) -> void:
	var lo: Vector2 = Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * (radius + 2.0)
	var hi: Vector2 = Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * (radius + 2.0)
	for y: int in range(int(lo.y), int(hi.y)):
		for x: int in range(int(lo.x), int(hi.x)):
			var p: Vector2 = Vector2(float(x), float(y))
			var t: float = clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)
			var d: float = p.distance_to(a.lerp(b, t))
			if d <= radius + 0.5:
				image.set_pixel(x, y, image.get_pixel(x, y).lerp(colour, clampf(radius + 0.5 - d, 0.0, 1.0)))


## The print's grain over painted parts.
func _regrain(image: Image, area: Rect2i, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var g: float = rng.randfn(0.0, 0.012)
			var c: Color = image.get_pixel(x, y)
			image.set_pixel(x, y, Color(c.r + g, c.g + g, c.b + g, c.a).clamp())
