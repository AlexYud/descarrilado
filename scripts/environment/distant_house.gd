extends Node3D
class_name DistantHouse

## The mysterious house far off from the signal tower's cabin, the one Sophia came to look at ("are its lights on?"): a plain two storey house with a hipped roof and a chimney among dark trees, a long way off, seen from the
## tower's upper floor only as a silhouette a little paler than the dark and, in it, one or two small warm windows. Sophia's camera is aimed at it (`TowerCameraSequence`).
##
## Built at runtime from a few boxes and cones, lightweight and static (the forest round it is a few multimeshes, see `_forest`): every surface is unshaded and ignores the night's fog (the fog closes in at eleven metres, the house is far past that), so that its look is
## decided here and not by the weather. Its front (the windows and the door) faces +Z, which is where the tower is when the house is put at the tower's local -Z (`SignalTowerBuilder`). Nothing in it can be entered.
##
## **Seen from the cabin only.** Unshaded, fogless and with no draw distance (`_release_ranges`), it is drawn as it is wherever a far plane reaches it, so all of it (the house, its windows and their glow, the figure, the hill, the
## ridge, the swells, the forest belts, the haze and the mists: this node and everything under it) is shown only while the player's eyes are in the tower's upper cabin, and hidden everywhere else (`_show_from_cabin`). The
## Overlook lengthens the far plane to 1500 m for its town, 104 m from the house and looking the same way: until 2026-12-09 the house and its forest stood over the town in the payphone's view. With no player in the scene
## at all (the photographs' bake, `tools/bake_last_photographs.gd`) it is shown.
##
## `windows` are the lit windows (index 0 the lower one at the left, 1 the focal one, upstairs a little right of the middle): `set_window_level` and `flicker_window` change how bright they are, and `set_figure` puts
## someone in the focal window's room (`FIGURE_*`: standing on its floor, back from the glass and to one side), for the second photograph: shown while it is aimed, and in its print.

const WALL_WIDTH: float = 10.0
## How much larger the focal window is than the rest.
const FOCAL_SCALE: float = 1.22
const WALL_DEPTH: float = 7.0
const STOREY: float = 3.0
## Where the focal window is on the front (upstairs, a little right of the middle).
const FOCAL_AT: Vector2 = Vector2(1.7, STOREY + 1.7)
## The room behind the focal window, in which the figure stands: the front wall `ROOM_WALL` thick, the room `ROOM_DEPTH` deep behind it and `ROOM_WIDTH` wide, from the upper floor to under the roof (`_body`).
## Its back wall is the window's light (the pane that `set_window_level` lights); the rest is the house's dark wall. From the tower (about 3 degrees off its front) only the lit back wall shows through the window.
const ROOM_WALL: float = 0.2
const ROOM_DEPTH: float = 1.6
const ROOM_WIDTH: float = 2.4
## The room's floor (house plan, the upper storey's).
const ROOM_FLOOR: float = STOREY + 0.05
## The figure in it: someone standing in the room, on its floor (`ROOM_FLOOR`), about life size in the house's plan (`FIGURE_SCALE`, 1.74 m: the whole house is drawn larger, `SignalTowerBuilder.HOUSE_SCALE`),
## `FIGURE_DEPTH` behind the glass, `FIGURE_SIDE` toward the window's left and turned `FIGURE_TURN` degrees toward the tower, still, the head a little bowed and to one side (`SilhouetteFigure` pose
## `watching`). The wall under the sill hides it from the hips down, as it would hide anyone standing in that room: nothing is cut off in the open window. Not black but `FIGURE_TONE` of the window's
## light: a shape against the lit wall rather than a hole in it. It is drawn after the window's glow (`FIGURE_SORTING`, its place in the depth sort moved that far toward the eye: the glow stands in front of
## the window), so that the glow does not wash it out. With nobody there the window is as it was (the first photograph is not baked again).
## (2026-12-10: it was a head and shoulders cut off halfway down the window with a hand raised beside the head, high and in the middle: a bust floating in the light. Before 2026-12-09 it was 1.6 times life
## size and pressed to the glass.)
const FIGURE_SCALE: float = 0.95
const FIGURE_DEPTH: float = 1.1
const FIGURE_SIDE: float = -0.36
const FIGURE_TURN: float = 14.0
const FIGURE_TONE: float = 0.08
const FIGURE_SORTING: float = 2.5
const ROOF_RISE: float = 2.8
## The rise the house stands on (an ellipsoid hill, dark, its top the house's ground): how high it is above the ground round it and how wide (x and z radii). A house on a rise is seen over the trees of the nearer forest and has something to stand on.
const MOUND_HEIGHT: float = 45.0
const MOUND_RADII: Vector2 = Vector2(70.0, 52.0)
## Behind it a broad ridge rises (its top this high above the house's ground, its base this far down, its middle this far behind the house, its radii): the forest on it stands against the sky in layers.
const RIDGE_TOP: float = 9.0
const RIDGE_BASE: float = 50.0
const RIDGE_AT: float = -115.0
const RIDGE_RADII: Vector2 = Vector2(235.0, 95.0)

## The window lights (their glow), the lit panes, and the window's size.
@export var window_energy: float = 1.0
@export var wall_colour: Color = Color(0.105, 0.115, 0.14)
@export var roof_colour: Color = Color(0.06, 0.066, 0.082)
@export var tree_colour: Color = Color(0.018, 0.024, 0.028)
@export var mound_colour: Color = Color(0.034, 0.042, 0.05)
@export var light_colour: Color = Color(1.0, 0.74, 0.42)
## The two lit windows are not the same light: the focal one (upstairs) is the warmer-white and the stronger, the lower one a dimmer, redder lamp.
@export var window_tints: Array[Color] = [Color(0.95, 0.6, 0.32), Color(1.0, 0.77, 0.46)]
@export var window_gain: Array[float] = [0.7, 1.0]
## How wide a lit window's halo is (metres, before the house's own scale) and how strong it is at the full level.
@export var glow_size: float = 5.2
@export var glow_alpha: float = 0.5
## The faint paler band of sky behind the house (peak colour and strength): what its roofline and the trees against it are seen against.
@export var haze_colour: Color = Color(0.17, 0.22, 0.24, 0.5)
## The forest round the house (`_forest`): its seed, and how many trees in all (the layers share them by their own weights). Every tree is an instance of one of a few shared meshes: nothing here is a node of its own.
@export var forest_seed: int = 77
@export var forest_trees: int = 330
## The colour the far layers go to (the air between): a blue-grey, a little paler than the dark trees and a little darker than the sky's haze, so that each layer behind is paler than the one before (unshaded, fog off: the look is decided here).
@export var air_colour: Color = Color(0.095, 0.135, 0.16)
## The soft bands of mist between the layers: their strength (0 for none).
@export var mist_alpha: float = 0.5

## The lit windows' glow nodes and panes, by index, and the figure in the focal window.
var glows: Array[MeshInstance3D] = []
var panes: Array[MeshInstance3D] = []
var window_points: Array[Vector3] = []
var figure: SilhouetteFigure = null

var _levels: Array[float] = [0.0, 0.0]
var _fade: Tween = null
var _pane_material: StandardMaterial3D = null
var _glow_materials: Array[StandardMaterial3D] = []
var _built: bool = false
var _zone_clock: float = 0.0
var _view_camera: Camera3D = null
var _saved_far: float = 0.0
## The player, their movement controller and their eyes (the head's camera), kept once found (`_find_eyes`).
var _player: Node = null
var _movement: Object = null
var _eyes: Camera3D = null

## The tower's upper cabin (tower-local box): while the player's eyes are in it the camera's render distance is lengthened so that the house, far past the night's short one, is drawn (nowhere else is it), and the house is shown.
const CABIN_MIN: Vector3 = Vector3(-2.4, 2.8, -2.4)
const CABIN_MAX: Vector3 = Vector3(2.4, 6.5, 2.4)
## The house is shown as her eyes come into the cabin's box and hidden only once they are this far outside it (metres, every side): her head's sway in the doorway does not flicker it.
const CABIN_LEAVE_MARGIN: float = 0.3
## How far the camera sees while in the cabin with the viewfinder's lens: the house is 150 m off and its forest goes 150 m beyond it (the cabin only: nowhere else is the night's draw distance changed). With the normal lens the cabin sees `cabin_far_wide`: the far plane is what makes the terrain draw its far plants, so it is only as far as the lens that needs it.
@export var cabin_far_wide: float = 220.0
@export var cabin_far: float = 320.0


func _ready() -> void:
	build()
	_show_from_cabin()
	_release_ranges.call_deferred()


func _enter_tree() -> void:
	# Decided again as each frame is about to be drawn, after everything that can move her in that frame (scripts, deferred calls, timers, tweens): no frame is drawn with the house shown outside the cabin.
	if not RenderingServer.frame_pre_draw.is_connected(_show_from_cabin):
		RenderingServer.frame_pre_draw.connect(_show_from_cabin)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_show_from_cabin):
		RenderingServer.frame_pre_draw.disconnect(_show_from_cabin)
	_give_back_distance()


func _process(delta: float) -> void:
	_show_from_cabin()
	_set_far_by_lens()
	_zone_clock += delta
	if _zone_clock < 0.2:
		return

	_zone_clock = 0.0
	_watch_player()


## While the player's eyes are in the cabin the far plane follows the lens: the normal one sees `cabin_far_wide`, the viewfinder's (30 degrees) `cabin_far` (between the two, in between, as the lens is raised).
func _set_far_by_lens() -> void:
	if _view_camera == null or not is_instance_valid(_view_camera):
		return

	var lens: float = float(_movement.get("scripted_fov")) if _movement != null and is_instance_valid(_movement) else 0.0
	if lens <= 0.0:
		lens = 75.0
	_view_camera.far = lerpf(cabin_far_wide, cabin_far, smoothstep(62.0, 40.0, lens))



## The scene's render-distance profile limits every mesh to sixty metres; this house is meant to be seen from far off, so it is let go of that limit (a few frames in, after the profile has been applied).
func _release_ranges() -> void:
	for i: int in 3:
		await get_tree().process_frame
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).visibility_range_end = 0.0


func _watch_player() -> void:
	var camera: Camera3D = _find_eyes()
	var frame: Node3D = get_parent() as Node3D
	if camera == null or frame == null:
		return

	if _in_cabin(camera):
		if _view_camera != camera:
			_give_back_distance()
			_view_camera = camera
			_saved_far = camera.far
		camera.set_meta(&"keep_far", true)
		camera.far = maxf(cabin_far_wide, camera.near + 1.0)
	elif _view_camera == camera:
		_give_back_distance()


func _give_back_distance() -> void:
	if _view_camera != null and is_instance_valid(_view_camera):
		_view_camera.remove_meta(&"keep_far")
		_view_camera.far = _saved_far
	_view_camera = null


## Shows the house (this node and everything under it) while the player's eyes are in the cabin and hides it everywhere else (`CABIN_LEAVE_MARGIN`); with no player in the scene it stays shown. On `_ready`, every frame,
## and as each frame is about to be drawn: a box test on a kept camera, the node's visibility set only when it changes.
func _show_from_cabin() -> void:
	var eyes: Camera3D = _find_eyes()
	var shown: bool = true
	if _player != null:
		shown = eyes != null and _in_cabin(eyes, CABIN_LEAVE_MARGIN if visible else 0.0)
	if shown != visible:
		visible = shown


## The player's eyes (the head's camera), kept once found: the "player" group is looked in again only while there is no player (or once it is gone).
func _find_eyes() -> Camera3D:
	if _player != null and not is_instance_valid(_player):
		_player = null
		_movement = null
		_eyes = null
	if _player == null and is_inside_tree():
		_player = get_tree().get_first_node_in_group(&"player")
	if _player != null and (_eyes == null or not is_instance_valid(_eyes)):
		_movement = _player.get("movement_controller") as Object
		_eyes = _movement.get("camera") as Camera3D if _movement != null else null
	return _eyes


## Whether a camera is in the tower's upper cabin (`CABIN_MIN`..`CABIN_MAX`, in the tower's own space: the house's parent), the box grown by `margin` on every side.
func _in_cabin(camera: Camera3D, margin: float = 0.0) -> bool:
	var frame: Node3D = get_parent() as Node3D
	if camera == null or frame == null or not camera.is_inside_tree():
		return false

	var local: Vector3 = frame.to_local(camera.global_position)
	return local.x > CABIN_MIN.x - margin and local.x < CABIN_MAX.x + margin and local.y > CABIN_MIN.y - margin and local.y < CABIN_MAX.y + margin and local.z > CABIN_MIN.z - margin and local.z < CABIN_MAX.z + margin


## Makes the house (once).
func build() -> void:
	if _built:
		return

	_built = true
	var wall: StandardMaterial3D = _unlit(wall_colour)
	var roof: StandardMaterial3D = _unlit(roof_colour)
	roof.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trim: StandardMaterial3D = _unlit(wall_colour * 1.5)
	var dark_glass: StandardMaterial3D = _unlit(Color(0.02, 0.024, 0.03))
	var door_material: StandardMaterial3D = _unlit(Color(0.03, 0.028, 0.03))
	var half_w: float = WALL_WIDTH * 0.5
	_mound()

	_body(wall)
	# The hipped roof: a four-sided pyramid-ish prism (a squashed pyramid with a ridge), an overhang of half a metre.
	var roof_mesh: MeshInstance3D = MeshInstance3D.new()
	roof_mesh.name = "Roof"
	roof_mesh.mesh = _hipped_roof(WALL_WIDTH + 1.0, WALL_DEPTH + 1.0, ROOF_RISE, 3.4)
	roof_mesh.material_override = roof
	roof_mesh.position = Vector3(0.0, STOREY * 2.0, 0.0)
	add_child(roof_mesh)
	_box(Vector3(0.9, 3.2, 0.9), Vector3(2.6, STOREY * 2.0 + 2.6, -0.8), wall)
	_box(Vector3(1.1, 0.25, 1.1), Vector3(2.6, STOREY * 2.0 + 4.3, -0.8), roof)
	# A porch roof over the door, and the door.
	_box(Vector3(2.6, 0.2, 1.4), Vector3(0.0, 2.6, WALL_DEPTH * 0.5 + 0.6), roof)
	_box(Vector3(1.1, 2.2, 0.12), Vector3(0.0, 1.1, WALL_DEPTH * 0.5 + 0.03), door_material)
	_box(Vector3(0.18, 2.6, 0.18), Vector3(-1.2, 1.3, WALL_DEPTH * 0.5 + 1.2), trim)
	_box(Vector3(0.18, 2.6, 0.18), Vector3(1.2, 1.3, WALL_DEPTH * 0.5 + 1.2), trim)

	# The windows on the front: four dark ones and the two lit (index 0 downstairs at the left, 1 upstairs a little right of the middle).
	var front: float = WALL_DEPTH * 0.5 + 0.04
	var lit: Array = [[-3.2, 1.7], [FOCAL_AT.x, FOCAL_AT.y]]
	for row: int in 2:
		var y: float = 1.7 + float(row) * STOREY
		for x: float in [-3.2, -1.7 + 0.0, 1.7, 3.2]:
			var lit_here: bool = false
			for entry: Array in lit:
				if is_equal_approx(float(entry[0]), x) and is_equal_approx(float(entry[1]), y):
					lit_here = true
			if lit_here:
				continue
			if row == 0 and absf(x) < 2.0:
				continue
			_window(x, y, front, dark_glass, trim)

	_pane_material = _unlit(light_colour)
	_pane_material.albedo_color = light_colour
	for entry: Array in lit:
		var x: float = float(entry[0])
		var y: float = float(entry[1])
		# The focal window (upstairs) is a little larger than the others (the eye goes to it, and the figure in it is readable at a long distance), and open onto its room.
		if is_equal_approx(y, FOCAL_AT.y):
			_room_window(x, y, front, trim, FOCAL_SCALE)
		else:
			_window(x, y, front, _pane_material, trim)
		window_points.append(Vector3(x, y, front))
		var glow: MeshInstance3D = _glow(Vector3(x, y, front + 0.2))
		glows.append(glow)

	_forest()
	_haze()

	# The figure that stands in the focal window's room (shown only for the second photograph): the project's rigged model as a dark silhouette, standing on the room's floor back from the glass, to one side
	# of the window and turned a little toward the tower (`FIGURE_*`); the wall under the sill hides its legs.
	figure = SilhouetteFigure.new()
	figure.name = "Figure"
	figure.pose = &"watching"
	figure.visible = false
	add_child(figure)
	figure.build()
	var window: Vector3 = window_points[1]
	figure.scale = Vector3.ONE * FIGURE_SCALE
	figure.position = Vector3(window.x + FIGURE_SIDE, ROOM_FLOOR + SilhouetteFigure.FEET_BELOW * FIGURE_SCALE, window.z - FIGURE_DEPTH)
	figure.rotation_degrees.y = FIGURE_TURN
	var tint: Color = window_tints[1] if window_tints.size() > 1 else light_colour
	figure.set_base_colour(tint * window_energy * FIGURE_TONE)
	figure.body.sorting_offset = FIGURE_SORTING
	# Dark when first seen: the house is found by its shape alone, and its windows come on when it is looked at.
	set_window_level(0, 0.0)
	set_window_level(1, 0.0)


## How bright a lit window is (0 to 1 and over): its pane and its glow, in that window's own colour and strength (`window_tints`, `window_gain`).
func set_window_level(index: int, level: float) -> void:
	if index < 0 or index >= glows.size():
		return

	_levels[index] = level
	var tint: Color = window_tints[index] if index < window_tints.size() else light_colour
	var gain: float = window_gain[index] if index < window_gain.size() else 1.0
	var lit_amount: float = clampf(level, 0.0, 1.5)
	var pane_colour: Color = Color(0.02, 0.024, 0.03).lerp(tint * window_energy * gain, minf(lit_amount, 1.0)) * maxf(lit_amount, 1.0)
	var pane: MeshInstance3D = panes[index] if index < panes.size() else null
	if pane != null:
		(pane.material_override as StandardMaterial3D).albedo_color = Color(pane_colour.r, pane_colour.g, pane_colour.b, 1.0)
	var glow_material: StandardMaterial3D = glows[index].material_override as StandardMaterial3D
	glow_material.albedo_color = Color(tint.r, tint.g, tint.b, clampf(level, 0.0, 1.5) * glow_alpha * gain * window_energy)


func get_window_level(index: int) -> float:
	return _levels[index] if index >= 0 and index < _levels.size() else 0.0


## The window flickers, once, briefly (down and back, twice over about a third of a second): something drew near it.
func flicker_window(index: int) -> void:
	if index < 0 or index >= glows.size() or not is_inside_tree():
		return

	var base: float = _levels[index]
	for step: Array in [[0.25, 0.07], [base, 0.06], [0.1, 0.09], [base, 0.0]]:
		set_window_level(index, float(step[0]))
		if float(step[1]) > 0.0:
			await get_tree().create_timer(float(step[1]), false).timeout
			if not is_inside_tree():
				return


## Someone stands in the focal window's room, motionless, looking out at the tower.
func set_figure(shown: bool) -> void:
	if figure != null:
		figure.visible = shown


## The windows come on (both of them) or go out, over `seconds` (0: at once).
func set_lights(on: bool, seconds: float = 0.0) -> void:
	set_windows([1.0 if on else 0.0, 1.0 if on else 0.0], seconds)


## Each window to its own level, over `seconds`.
func set_windows(levels: Array, seconds: float = 0.0) -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()

	var from: Array[float] = [_levels[0], _levels[1]]
	if seconds <= 0.0 or not is_inside_tree():
		set_window_level(0, float(levels[0]))
		set_window_level(1, float(levels[1]))
		return

	_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade.tween_method(
		func(t: float) -> void:
			set_window_level(0, lerpf(from[0], float(levels[0]), t))
			set_window_level(1, lerpf(from[1], float(levels[1]), t)),
		0.0, 1.0, seconds
	)


## Whether any window is lit.
func is_lit() -> bool:
	return _levels[0] > 0.5 or _levels[1] > 0.5


## Where the focal window is in the world.
func get_window_world(index: int = 1) -> Vector3:
	return to_global(window_points[clampi(index, 0, window_points.size() - 1)])


# ============================================================
# PARTS
# ============================================================

func _unlit(colour: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.albedo_color = colour
	return material


func _box(size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## A window: a frame a little larger than the pane and the pane in front of it.
func _window(x: float, y: float, front: float, pane_material: Material, trim: Material, size: float = 1.0) -> void:
	_box(Vector3(1.25, 1.65, 0.06) * Vector3(size, size, 1.0), Vector3(x, y, front - 0.01), trim)
	var pane: MeshInstance3D = _box(Vector3(1.0, 1.4, 0.05) * Vector3(size, size, 1.0), Vector3(x, y, front + 0.02), pane_material)
	if pane_material == _pane_material:
		# (Each lit pane has a material of its own so that the two can differ.)
		pane.material_override = _unlit(light_colour)
		panes.append(pane)


## The house's walls: one block but for the room behind the focal window (`ROOM_*`): the block behind the room, the blocks beside, under and over it, and the room's front wall round the window's opening. All one
## flat colour, so that none of the parts is seen as a part.
func _body(wall: Material) -> void:
	var half_w: float = WALL_WIDTH * 0.5
	var face: float = WALL_DEPTH * 0.5
	var top: float = STOREY * 2.0
	var hole: Vector2 = Vector2(1.0, 1.4) * FOCAL_SCALE
	var room_x: Vector2 = Vector2(FOCAL_AT.x - ROOM_WIDTH * 0.5, FOCAL_AT.x + ROOM_WIDTH * 0.5)
	var room_y: Vector2 = Vector2(ROOM_FLOOR, top - 0.25)
	var room_z: Vector2 = Vector2(face - ROOM_WALL - ROOM_DEPTH, face - ROOM_WALL)
	var hole_x: Vector2 = Vector2(FOCAL_AT.x - hole.x * 0.5, FOCAL_AT.x + hole.x * 0.5)
	var hole_y: Vector2 = Vector2(FOCAL_AT.y - hole.y * 0.5, FOCAL_AT.y + hole.y * 0.5)
	_block(Vector3(-half_w, 0.0, -face), Vector3(half_w, top, room_z.x), wall)
	_block(Vector3(-half_w, 0.0, room_z.x), Vector3(room_x.x, top, face), wall)
	_block(Vector3(room_x.y, 0.0, room_z.x), Vector3(half_w, top, face), wall)
	_block(Vector3(room_x.x, 0.0, room_z.x), Vector3(room_x.y, room_y.x, face), wall)
	_block(Vector3(room_x.x, room_y.y, room_z.x), Vector3(room_x.y, top, face), wall)
	_block(Vector3(room_x.x, room_y.x, room_z.y), Vector3(hole_x.x, room_y.y, face), wall)
	_block(Vector3(hole_x.y, room_y.x, room_z.y), Vector3(room_x.y, room_y.y, face), wall)
	_block(Vector3(hole_x.x, room_y.x, room_z.y), Vector3(hole_x.y, hole_y.x, face), wall)
	_block(Vector3(hole_x.x, hole_y.y, room_z.y), Vector3(hole_x.y, room_y.y, face), wall)


## A box from its lowest corner to its highest.
func _block(low: Vector3, high: Vector3, material: Material) -> MeshInstance3D:
	return _box(high - low, (low + high) * 0.5, material)


## The focal window: the same frame as the others' with the middle open onto the room behind it (`_body`), and the room's back wall lit as the window's pane (it is in `panes`).
func _room_window(x: float, y: float, front: float, trim: Material, size: float) -> void:
	var hole: Vector2 = Vector2(1.0, 1.4) * size
	var outer: Vector2 = Vector2(1.25, 1.65) * size
	var side: float = (outer.x - hole.x) * 0.5
	var rail: float = (outer.y - hole.y) * 0.5
	_box(Vector3(side, outer.y, 0.06), Vector3(x - (hole.x + side) * 0.5, y, front - 0.01), trim)
	_box(Vector3(side, outer.y, 0.06), Vector3(x + (hole.x + side) * 0.5, y, front - 0.01), trim)
	_box(Vector3(hole.x, rail, 0.06), Vector3(x, y - (hole.y + rail) * 0.5, front - 0.01), trim)
	_box(Vector3(hole.x, rail, 0.06), Vector3(x, y + (hole.y + rail) * 0.5, front - 0.01), trim)
	var face: float = WALL_DEPTH * 0.5
	var floor_y: float = ROOM_FLOOR
	var ceiling_y: float = STOREY * 2.0 - 0.25
	var back: MeshInstance3D = _box(Vector3(ROOM_WIDTH, ceiling_y - floor_y, 0.02), Vector3(x, (floor_y + ceiling_y) * 0.5, face - ROOM_WALL - ROOM_DEPTH + 0.011), _unlit(light_colour))
	back.name = "RoomLight"
	panes.append(back)


## The paler band of sky behind the house: one large, soft, depth-tested quad well behind it and as high as its roof, so that the roofline, the chimney and the trees round it stand against something a little less black than the
## sky (and the trees in front of it still cut it). Unlit, no fog: a faint fog-lit haze over the far valley, and nothing a player could point at.
func _haze() -> void:
	var size: int = 128
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y: int in size:
		for x: int in size:
			var nx: float = ((float(x) + 0.5) / float(size) - 0.5) * 2.0
			var ny: float = ((float(y) + 0.5) / float(size) - 0.5) * 2.0
			var d: float = Vector2(nx * 0.8, ny * 1.1).length()
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a * (3.0 - 2.0 * a)))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.albedo_color = haze_colour
	material.render_priority = -3
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = "Haze"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(110.0, 46.0)
	node.mesh = quad
	node.material_override = material
	node.position = Vector3(0.0, STOREY * 2.0 + 2.0, -34.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## The hill under the house: a half ellipsoid whose top is the house's ground (y 0); the colour is a little paler than the dark sky so that it reads as land. Behind it the ridge (a broad one, seen over it) and a few low swells round the house
## (the ground is not a plate): all one colour and unshaded, the ridge a step toward the air.
func _mound() -> void:
	_ellipsoid("Rise", Vector3(0.0, -MOUND_HEIGHT, 0.0), Vector3(MOUND_RADII.x, MOUND_HEIGHT, MOUND_RADII.y), mound_colour)
	_ellipsoid("Ridge", Vector3(0.0, -RIDGE_BASE, RIDGE_AT), Vector3(RIDGE_RADII.x, RIDGE_TOP + RIDGE_BASE, RIDGE_RADII.y), mound_colour.lerp(air_colour, 0.35))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = forest_seed + 5
	for i: int in 7:
		var angle: float = rng.randf_range(0.0, TAU)
		var radius: float = rng.randf_range(10.0, 30.0)
		var at: Vector3 = Vector3(cos(angle) * radius * 1.3, 0.0, sin(angle) * radius * 0.8)
		var height: float = rng.randf_range(0.8, 2.4)
		_ellipsoid("Swell%d" % i, Vector3(at.x, _ground_at(at.x, at.z) - height * 0.3, at.z), Vector3(rng.randf_range(5.0, 11.0), height, rng.randf_range(4.0, 9.0)), mound_colour * rng.randf_range(0.92, 1.12))


func _ellipsoid(node_name: String, at: Vector3, radii: Vector3, colour: Color) -> void:
	var hill: MeshInstance3D = MeshInstance3D.new()
	hill.name = node_name
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	hill.mesh = sphere
	hill.material_override = _unlit(colour)
	hill.scale = radii
	hill.position = at
	hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hill)


## The height of the rise's surface under a point of the plan (y 0 on its top, falling away toward its edge).
func _mound_height_at(at: Vector3) -> float:
	return _ground_at(at.x, at.z)


## The ground under a point of the plan: the rise, or, behind the house, the ridge, whichever is higher.
func _ground_at(x: float, z: float) -> float:
	var d: float = sqrt(pow(x / MOUND_RADII.x, 2.0) + pow(z / MOUND_RADII.y, 2.0))
	var rise: float = -MOUND_HEIGHT + MOUND_HEIGHT * sqrt(maxf(1.0 - d * d, 0.0))
	var e: float = sqrt(pow(x / RIDGE_RADII.x, 2.0) + pow((z - RIDGE_AT) / RIDGE_RADII.y, 2.0))
	var ridge: float = -RIDGE_BASE + (RIDGE_TOP + RIDGE_BASE) * sqrt(maxf(1.0 - e * e, 0.0))
	return maxf(rise, ridge)


# ============================================================
# THE FOREST ROUND THE HOUSE
# ============================================================

## A small, isolated house almost swallowed by the woods, seen from far off: not rows of the same tree but layers. Each layer is a band of the plan (behind the house and to its sides, nearer and farther), with its own trees of irregular
## height, lean and shape (stacked cones, a few rounded crowns, a few dead snags), clustered in groves by a noise and thinned where it is open, and its own colour: the nearer the layer the darker, each one behind it a step toward the air,
## so that the far ones stand pale against the sky and the near ones dark against them (this is the atmosphere: fog is off here, the colour does it), with soft bands of mist between. The house has a clearing of an uneven edge round it with
## undergrowth at its rim, and a lane before its front kept low so that the front and the windows are seen. All of it is a handful of multimeshes (the cones, the trunks, the crowns, the shrubs of each layer), unshaded, no shadows.
const LAYERS: Array = [
	# [name, z from, z to, half width, weight, mix toward the air, height min, height max, openness (0 dense, 1 thin)]
	["Near", -22.0, 28.0, 50.0, 0.22, 0.0, 6.0, 15.0, 0.45],
	["Flanks", -40.0, 48.0, 95.0, 0.26, 0.2, 8.0, 20.0, 0.4],
	["Back", -62.0, -26.0, 115.0, 0.26, 0.42, 12.0, 26.0, 0.3],
	["Far", -102.0, -60.0, 140.0, 0.26, 0.68, 14.0, 30.0, 0.25],
]


func _forest() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = forest_seed
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = forest_seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.045
	var edge: FastNoiseLite = FastNoiseLite.new()
	edge.seed = forest_seed + 1
	edge.frequency = 0.9
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 6
	cone.rings = 1
	cone.cap_bottom = false
	var trunk: CylinderMesh = CylinderMesh.new()
	trunk.top_radius = 0.55
	trunk.bottom_radius = 1.0
	trunk.height = 1.0
	trunk.radial_segments = 4
	trunk.rings = 1
	trunk.cap_top = false
	trunk.cap_bottom = false
	var crown: SphereMesh = SphereMesh.new()
	crown.radius = 1.0
	crown.height = 2.0
	crown.radial_segments = 7
	crown.rings = 4
	for layer: Array in LAYERS:
		var colour: Color = tree_colour.lerp(air_colour, float(layer[5]))
		var cones: Array[Transform3D] = []
		var trunks: Array[Transform3D] = []
		var crowns: Array[Transform3D] = []
		var shrubs: Array[Transform3D] = []
		var want: int = int(float(forest_trees) * float(layer[4]))
		var tries: int = 0
		var placed: int = 0
		while placed < want and tries < want * 14:
			tries += 1
			var x: float = rng.randf_range(-float(layer[3]), float(layer[3]))
			var z: float = rng.randf_range(float(layer[1]), float(layer[2]))
			# Groves: the noise decides where the wood is thick (and the layer's own openness how much of it is left open).
			var n: float = noise.get_noise_2d(x + float(layer[1]) * 3.0, z) * 0.5 + 0.5
			if n < float(layer[8]) + rng.randf_range(-0.1, 0.1):
				continue
			# The clearing round the house (an uneven edge) and the lane before its front.
			var distance: float = Vector2(x * 0.8, z).length()
			var angle: float = atan2(z, x)
			var clearing: float = 13.0 + 5.0 * edge.get_noise_1d(angle * 3.0)
			var height: float = rng.randf_range(float(layer[6]), float(layer[7])) * (0.55 if distance < clearing + 8.0 else 1.0)
			if distance < clearing:
				continue
			if z > -3.0 and absf(x) < 13.0 + z * 0.06:
				continue
			var ground: float = _ground_at(x, z)
			var kind: float = rng.randf()
			var basis: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.09, 0.09), rng.randf() * TAU, rng.randf_range(-0.09, 0.09)))
			var radius: float = height * rng.randf_range(0.17, 0.27)
			if kind < 0.62:
				# A conifer: a trunk and three cones, each a little off the one under it.
				trunks.append(Transform3D(basis.scaled(Vector3(radius * 0.22, height * 0.5, radius * 0.22)), Vector3(x, ground + height * 0.25, z)))
				for i: int in 3:
					var off: Vector3 = Vector3(rng.randf_range(-0.12, 0.12) * radius, 0.0, rng.randf_range(-0.12, 0.12) * radius)
					var base_y: float = ground + height * (0.2 + 0.21 * float(i))
					var spread: float = radius * (1.0 - 0.26 * float(i))
					cones.append(Transform3D(basis.scaled(Vector3(spread * rng.randf_range(0.85, 1.2), height * 0.46, spread * rng.randf_range(0.85, 1.2))), Vector3(x, base_y + height * 0.23, z) + off))
			elif kind < 0.86:
				# A rounded tree: a short trunk under an uneven crown of two overlapping ovals.
				trunks.append(Transform3D(basis.scaled(Vector3(radius * 0.2, height * 0.55, radius * 0.2)), Vector3(x, ground + height * 0.27, z)))
				var rx: float = radius * rng.randf_range(1.05, 1.55)
				crowns.append(Transform3D(basis.scaled(Vector3(rx, height * 0.3, rx * rng.randf_range(0.8, 1.2))), Vector3(x, ground + height * 0.68, z)))
				crowns.append(Transform3D(basis.scaled(Vector3(rx * 0.7, height * 0.22, rx * 0.8)), Vector3(x + rng.randf_range(-0.6, 0.6) * rx, ground + height * 0.86, z + rng.randf_range(-0.5, 0.5) * rx)))
			else:
				# A snag: a thin dead trunk, leaning, and a stub of a branch.
				var snag: Basis = Basis.from_euler(Vector3(rng.randf_range(-0.16, 0.16), rng.randf() * TAU, rng.randf_range(-0.16, 0.16)))
				trunks.append(Transform3D(snag.scaled(Vector3(radius * 0.18, height * 0.85, radius * 0.18)), Vector3(x, ground + height * 0.42, z)))
				trunks.append(Transform3D((snag * Basis(Vector3.BACK, 1.1)).scaled(Vector3(radius * 0.08, height * 0.22, radius * 0.08)), Vector3(x + radius * 0.2, ground + height * 0.62, z)))
			placed += 1
		# The shrubs at the clearing's rim (the near layer only): the undergrowth that makes the house sit in the wood.
		if str(layer[0]) == "Near":
			for i: int in 70:
				var a: float = rng.randf_range(0.0, TAU)
				var rim: float = rng.randf_range(10.0, 26.0)
				var sx: float = cos(a) * rim * 1.25
				var sz: float = sin(a) * rim * 0.85
				if sz > -3.0 and absf(sx) < 11.0:
					continue
				var w: float = rng.randf_range(1.0, 3.2)
				shrubs.append(Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, 0.0)).scaled(Vector3(w, w * rng.randf_range(0.45, 0.8), w * rng.randf_range(0.8, 1.3))), Vector3(sx, _ground_at(sx, sz) + w * 0.2, sz)))
		var material: StandardMaterial3D = _unlit(colour)
		_instances("%sCones" % layer[0], cone, cones, material)
		_instances("%sTrunks" % layer[0], trunk, trunks, material)
		_instances("%sCrowns" % layer[0], crown, crowns, material)
		_instances("%sShrubs" % layer[0], crown, shrubs, _unlit(tree_colour * 1.35))
	_clearing()
	# Soft bands of mist between the layers: [z, height, strength, lift, width].
	for band: Array in [[-16.0, 32.0, 0.55, 14.0, 70.0], [-45.0, 22.0, 0.62, 14.0, 140.0], [-80.0, 26.0, 0.7, 15.0, 200.0]]:
		_mist(float(band[0]), float(band[1]), float(band[2]), float(band[3]), float(band[4]))
	# Low mist before the house, below its windows: it veils the foot of the house and the rise, and leaves the windows clear.
	_mist(22.0, 3.0, 0.22, 1.2, 60.0)


## One multimesh of the transforms given (nothing if none).
func _instances(node_name: String, mesh: Mesh, transforms: Array[Transform3D], material: Material) -> void:
	if transforms.is_empty():
		return

	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i: int in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = multimesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## The ground round the house: a pale, uneven patch (trodden, open) a little lighter than the rise, its edge broken by noise, lying on the top of it.
func _clearing() -> void:
	var size: int = 128
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = forest_seed + 2
	noise.frequency = 0.06
	for y: int in size:
		for x: int in size:
			var nx: float = ((float(x) + 0.5) / float(size) - 0.5) * 2.0
			var ny: float = ((float(y) + 0.5) / float(size) - 0.5) * 2.0
			var d: float = Vector2(nx * 0.95, ny * 1.15).length() + noise.get_noise_2d(float(x), float(y)) * 0.28
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a * 0.9))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.albedo_color = mound_colour * 1.55
	material.render_priority = -2
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = "Clearing"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(46.0, 40.0)
	quad.orientation = PlaneMesh.FACE_Y
	node.mesh = quad
	node.material_override = material
	node.position = Vector3(0.0, 0.05, 6.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## A soft band of mist standing in the plan at `z` (upright, facing the tower), `height` tall (half of it each side of `lift` over the house's ground), `width` wide, in the air's colour: a pale veil that the layers behind stand in.
func _mist(z: float, height: float, strength: float, lift: float, width: float) -> void:
	var size: Vector2i = Vector2i(128, 64)
	var image: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y: int in size.y:
		var v: float = (float(y) + 0.5) / float(size.y)
		var vertical: float = exp(-pow((v - 0.5) * 2.6, 2.0))
		for x: int in size.x:
			var u: float = ((float(x) + 0.5) / float(size.x) - 0.5) * 2.0
			var horizontal: float = clampf(1.0 - pow(absf(u), 3.0), 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, vertical * horizontal))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.albedo_color = Color(air_colour.r * 1.5, air_colour.g * 1.5, air_colour.b * 1.45, strength * mist_alpha)
	material.render_priority = -1
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = "Mist%d" % int(absf(z))
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(width, height)
	node.mesh = quad
	node.material_override = material
	node.position = Vector3(0.0, lift, z)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## A soft warm halo round a lit window: a camera-facing quad with a radial fade, added to what is behind it.
func _glow(at: Vector3) -> MeshInstance3D:
	var size: int = 64
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(float(x) - 31.5, float(y) - 31.5).length() / 32.0
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.disable_fog = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.albedo_color = Color(light_colour.r, light_colour.g, light_colour.b, glow_alpha)
	material.no_depth_test = false
	var node: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(glow_size, glow_size)
	node.mesh = quad
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_glow_materials.append(material)
	return node


## A hipped roof's mesh: a box-footed prism with a ridge `ridge` long, `rise` high.
func _hipped_roof(width: float, depth: float, rise: float, ridge: float) -> ArrayMesh:
	var hw: float = width * 0.5
	var hd: float = depth * 0.5
	var hr: float = ridge * 0.5
	var corners: Array[Vector3] = [Vector3(-hw, 0.0, -hd), Vector3(hw, 0.0, -hd), Vector3(hw, 0.0, hd), Vector3(-hw, 0.0, hd)]
	var top_left: Vector3 = Vector3(-hr, rise, 0.0)
	var top_right: Vector3 = Vector3(hr, rise, 0.0)
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# (Front, back, left and right slopes; the ridge runs along x.)
	var triangles: Array = [
		[corners[3], corners[2], top_right], [corners[3], top_right, top_left],
		[corners[1], corners[0], top_left], [corners[1], top_left, top_right],
		[corners[0], corners[3], top_left],
		[corners[2], corners[1], top_right],
	]
	for tri: Array in triangles:
		for point: Vector3 in tri:
			surface.add_vertex(point)
	surface.generate_normals()
	return surface.commit()
