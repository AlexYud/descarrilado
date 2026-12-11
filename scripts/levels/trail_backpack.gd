extends Interactable
class_name TrailBackpack

## A backpack someone left by the overlook's approach (`trail_encounters.tscn`), a step off the trail on its south side: a faded red daypack lying on its back against the bushes,
## its front panel zipped shut. Nothing points at it (no glow, no mark of its own, no objective); it can be walked past.
##
## **Opened** (the hand: `PROMPT_OPEN`), its panel folds over onto the ground and shows what is inside: a rolled-up sweater, a dented water bottle, a wrapper, and on top a photograph
## (an `Inspectable`, read like any other: `ITEM_TRAIL_PHOTO_NAME`, no words of Juliana's). The photograph (`tools/bake_trail_photograph.gd`) is this stretch of trail by day, taken
## from beside the backpack: the tree a dozen metres up the trail, and half behind it someone standing with their back turned. Nobody is there. The first time the photograph is
## lowered, a faint rustle of leaves comes from the foot of that tree (`rustle_on_first_lower`), and nothing more.
## **Not in every game.** Whether this game has it, and whether it closes itself once, is the forest director's (`ForestDirector.backpack`, from the game's seed); without it, nothing of
## it is here at all (no mesh, no collision, nothing to use).
## **Closed again.** In a game where it does: once she has opened it and walked `reclose_distance` away with it out of her view, it is shut again as it was (no sound, nothing seen); the
## photograph is still inside. Once.
## **Kept.** Its record (`puzzles/trail_backpack`): found (seen from close by), open, opened, the photograph seen, closed again. Nothing respawns or plays twice; the photograph can be
## looked at again whenever it is open.
## **Cheap.** A dozen small meshes; it looks at her four times a second only while something is still to come (found, closed again), and never once all of it has happened.

const STATE_SECTION: StringName = &"puzzles"
const KEY_STATE: StringName = &"trail_backpack"
## The photograph's inspect id (`PlayerInspectController`'s `inspect_opened` / `inspect_closed`).
const PHOTO_ID: String = "trail_backpack_photo"
const DEFAULT_PHOTO: String = "res://assets/textures/photos/photo_trail_backpack.png"
const POLL_SECONDS: float = 0.25
## The pack lying on its back: width (x), its thickness (y), its length (z), in metres; its panel's hinge is along its +Z end.
const PACK_SIZE: Vector3 = Vector3(0.32, 0.155, 0.46)
## A 10 x 15 cm print.
const PHOTO_SIZE: Vector2 = Vector2(0.152, 0.102)
## Folded right over: past upside down until its far edge meets the ground (the hinge is the pack's thickness up, the panel about 45 cm long).
const PANEL_OPEN_DEGREES: float = 200.0

const FABRIC_SHADER: String = """
shader_type spatial;
render_mode cull_back;
// (Its blue kept at nothing: the torch's cool light and AgX grey a warm colour, and a faded red reads pink-grey by it.)
uniform vec3 colour : source_color = vec3(0.4, 0.065, 0.0);
uniform vec3 dirt : source_color = vec3(0.17, 0.12, 0.07);
uniform float faded = 0.0;
uniform float ground_y = 0.0;
varying vec3 local_position;
varying vec3 world_normal;
float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
void vertex() {
	local_position = VERTEX;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	// Nylon left out for a while: sun-faded where it faces up, grimed toward the ground, stained in patches, the weave a fine flicker.
	float blotch = noise(local_position * 14.0) * 0.65 + noise(local_position * 41.0) * 0.35;
	float weave = noise(local_position * 420.0);
	vec3 c = colour * (0.82 + 0.3 * blotch) * (0.94 + 0.08 * weave);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * 1.25, faded * smoothstep(0.2, 0.9, world_normal.y));
	float low = 1.0 - smoothstep(0.0, 0.07, local_position.y - ground_y);
	c = mix(c, dirt, clamp(low * 0.75 + smoothstep(0.62, 0.9, blotch) * 0.35, 0.0, 0.85));
	ALBEDO = c;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
}
"""

## The photograph's print (`tools/bake_trail_photograph.gd`; `DEFAULT_PHOTO` when unset).
@export var photo_texture: Texture2D
## Where the tree its photograph shows stands (x, z), and where behind it the person stood: the rustle comes from there.
@export var rustle_at: Vector2 = Vector2(125.8, 12.1)
@export var rustle_on_first_lower: bool = true
@export var rustle_volume_db: float = -9.0
## It closes again (if this game's does) once she is this far from it (metres) and it is out of her view (more than `unseen_degrees` from where she looks).
@export var reclose_distance: float = 9.0
@export var unseen_degrees: float = 75.0
## Found: she has been this near it (metres) looking toward it (within `seen_degrees`).
@export var found_distance: float = 6.0
@export var seen_degrees: float = 35.0

## Whether this game has it (`ForestDirector.backpack`), and whether it will close itself once.
var present: bool = false
var recloses: bool = false
var is_open: bool = false
## Its record: `found`, `open`, `opened`, `photo_seen`, `reclosed`.
var record: Dictionary = {}

var _director: ForestDirector = null
var _model: Node3D = null
var _panel: Node3D = null
var _contents: Node3D = null
var _photo: Inspectable = null
var _pack_shapes: Array[CollisionShape3D] = []
var _photo_shape: CollisionShape3D = null
var _player: Node3D = null
var _inspect: PlayerInspectController = null
var _poll: float = 0.0
var _rustle: AudioStreamPlayer3D = null
var _panel_tween: Tween = null

## The rustle's placeholder sound, made on a worker thread before it can be wanted (it takes some 20 ms to make).
static var _rustle_stream: AudioStream = null
static var _rustle_task: int = -1


func _init() -> void:
	prompt_text = "PROMPT_OPEN"
	icon_kind = &"hand"


func _ready() -> void:
	set_process(false)
	if Engine.is_editor_hint():
		return
	_build()
	_director = get_node_or_null(^"../ForestDirector") as ForestDirector
	if _director == null:
		_director = get_tree().get_first_node_in_group(ForestDirector.GROUP) as ForestDirector
	if _director != null and not _director.reloaded.is_connected(refresh):
		_director.reloaded.connect(refresh)
	refresh()


func _exit_tree() -> void:
	if _inspect != null and is_instance_valid(_inspect) and _inspect.inspect_closed.is_connected(_on_inspect_closed):
		_inspect.inspect_closed.disconnect(_on_inspect_closed)
	# (A worker's task is always waited for: never left running past the scene.)
	if _rustle_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_rustle_task)
		_rustle_task = -1


## Asks the director again whether this game has it, and reads its record (a scene began, a game was started or loaded).
func refresh() -> void:
	var bag: Dictionary = _director.backpack() if _director != null else {"present": false, "recloses": false}
	present = bool(bag["present"])
	recloses = bool(bag["recloses"])
	var stored: Variant = SaveManager.get_state_value(STATE_SECTION, KEY_STATE, null) if SaveManager.has_active_game() else null
	record = {"found": false, "open": false, "opened": false, "photo_seen": false, "reclosed": false}
	if stored is Dictionary:
		for key: String in record.keys():
			record[key] = bool((stored as Dictionary).get(key, false))
	is_open = present and bool(record["open"])
	_show_state(false)
	_poll = POLL_SECONDS
	if present and rustle_on_first_lower and not bool(record["photo_seen"]) and _rustle_stream == null and _rustle_task < 0:
		_rustle_task = WorkerThreadPool.add_task(func() -> void: TrailBackpack._rustle_stream = PlaceholderAudio.make_leaf_rustle(0.8, 4409), false, "Backpack rustle")
	set_process(present and _still_to_come())


func can_interact(_player_node: Node) -> bool:
	return present and not is_open


func interact(_player_node: Node) -> void:
	if not can_interact(_player_node):
		return
	is_open = true
	record["open"] = true
	record["opened"] = true
	record["found"] = true
	_store()
	_show_state(true)
	set_process(_still_to_come())


func _process(delta: float) -> void:
	_poll += delta
	if _poll < POLL_SECONDS:
		return
	_poll = 0.0
	if not present:
		set_process(false)
		return
	var player: Node3D = _find_player()
	if player == null:
		return
	_hook_inspect(player)
	var camera: Camera3D = get_viewport().get_camera_3d()
	var to_pack: Vector3 = global_position - (camera.global_position if camera != null else player.global_position)
	var flat_distance: float = Vector2(to_pack.x, to_pack.z).length()
	var looking: float = rad_to_deg((-camera.global_basis.z).angle_to(to_pack)) if camera != null else 180.0
	if not bool(record["found"]) and flat_distance <= found_distance and looking <= seen_degrees and TrailEncounter.player_is_free(player):
		record["found"] = true
		_store()
	if is_open and recloses and not bool(record["reclosed"]) and flat_distance >= reclose_distance and looking >= unseen_degrees:
		# Out of her sight, far enough: shut again as it was found, without a sound.
		is_open = false
		record["open"] = false
		record["reclosed"] = true
		_store()
		_show_state(false)
	if not _still_to_come():
		set_process(false)


## Something still waits for her: to be found, or (open, in a game where it does) to close again; or the photograph's first lowering to be listened for.
func _still_to_come() -> bool:
	if not present:
		return false
	if not bool(record["found"]) or not bool(record["photo_seen"]):
		return true
	return recloses and not bool(record["reclosed"]) and bool(record["opened"])


func _find_player() -> Node3D:
	if _player == null or not is_instance_valid(_player) or not _player.is_inside_tree():
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
	return _player


func _hook_inspect(player: Node) -> void:
	if _inspect != null and is_instance_valid(_inspect):
		return
	_inspect = player.get("inspect_controller") as PlayerInspectController
	if _inspect != null and not _inspect.inspect_closed.is_connected(_on_inspect_closed):
		_inspect.inspect_closed.connect(_on_inspect_closed)


## The photograph put down: the first time, the leaves at the tree's foot stir once, quietly (and nothing more).
func _on_inspect_closed(inspect_id: String) -> void:
	if inspect_id != PHOTO_ID or bool(record["photo_seen"]):
		return
	record["photo_seen"] = true
	record["found"] = true
	_store()
	if rustle_on_first_lower:
		_rustle_once()
	set_process(_still_to_come())


func _rustle_once() -> void:
	if _rustle_task >= 0:
		# (Made long since, as a rule: the scene loaded before she could get here.)
		WorkerThreadPool.wait_for_task_completion(_rustle_task)
		_rustle_task = -1
	if _rustle_stream == null:
		return
	if _rustle != null and is_instance_valid(_rustle):
		_rustle.queue_free()
	_rustle = AudioStreamPlayer3D.new()
	_rustle.name = "TreeRustle"
	_rustle.stream = _rustle_stream
	_rustle.volume_db = rustle_volume_db
	_rustle.unit_size = 3.0
	_rustle.max_distance = 30.0
	_rustle.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(_rustle)
	_rustle.global_position = Vector3(rustle_at.x, _ground_at(rustle_at) + 0.35, rustle_at.y)
	_rustle.finished.connect(_rustle.queue_free)
	_rustle.play()


func _store() -> void:
	if SaveManager.has_active_game():
		SaveManager.set_state_value(STATE_SECTION, KEY_STATE, record.duplicate())


func _ground_at(point: Vector2) -> float:
	var node: Node = get_parent()
	while node != null:
		for child: Node in node.get_children():
			if child is Terrain3D and (child as Terrain3D).data != null:
				var height: float = (child as Terrain3D).data.get_height(Vector3(point.x, 0.0, point.y))
				return global_position.y if is_nan(height) else height
		node = node.get_parent()
	return global_position.y


# ============================================================
# WHAT IS SEEN
# ============================================================

## Shown or not (this game's), open or shut; `animate` folds the panel over (else it is put straight where it belongs).
func _show_state(animate: bool) -> void:
	visible = present
	_model.visible = present
	for shape: CollisionShape3D in _pack_shapes:
		shape.set_deferred("disabled", not present or (is_open and shape.get_parent() is Area3D))
	_photo_shape.set_deferred("disabled", not present or not is_open)
	_contents.visible = present and is_open
	var angle: float = deg_to_rad(PANEL_OPEN_DEGREES) if is_open else 0.0
	if _panel_tween != null and _panel_tween.is_valid():
		_panel_tween.kill()
	if animate and present:
		_panel_tween = create_tween()
		_panel_tween.tween_property(_panel, "rotation:x", angle, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_panel.rotation.x = angle


# ============================================================
# THE BACKPACK
# ============================================================

## The pack (its origin on the ground at the middle of its back, its length along Z, its panel hinged at +Z), what is in it, and what she aims at.
func _build() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)
	var shell: ShaderMaterial = ShaderMaterial.new()
	shell.shader = Shader.new()
	shell.shader.code = FABRIC_SHADER
	shell.set_shader_parameter(&"faded", 0.12)
	var lining: StandardMaterial3D = _plain(Color(0.11, 0.11, 0.12), 0.9)
	# The straps' webbing a dark grey and the zip's tape near black: both still read in the torch's light against the red.
	var webbing: StandardMaterial3D = _plain(Color(0.15, 0.15, 0.16), 0.75)
	var zip_tape: StandardMaterial3D = _plain(Color(0.035, 0.035, 0.04), 0.6)
	var plastic: StandardMaterial3D = _plain(Color(0.3, 0.3, 0.31), 0.45)
	var half: Vector2 = Vector2(PACK_SIZE.x, PACK_SIZE.z) * 0.5
	var h: float = PACK_SIZE.y

	# The body: a soft, open-topped tub of fabric (its rim where the panel zips on), the lining inside.
	var body_mesh: ArrayMesh = ArrayMesh.new()
	_ring_surface(body_mesh, half, [[0.0, 0.8], [0.012, 0.93], [0.035, 0.985], [0.08, 1.03], [0.125, 1.0], [h - 0.007, 0.975], [h, 0.95]], shell, false, true, false)
	_ring_surface(body_mesh, half, [[h, 0.95], [h - 0.007, 0.915], [h - 0.055, 0.9], [h - 0.095, 0.88]], lining, true, false, true)
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	body.mesh = body_mesh
	_model.add_child(body)
	# The zip all round where the panel meets the body (a dark line just proud of the seam when it is shut; on the rim when it is open). Both its sides drawn: a thin band.
	zip_tape.cull_mode = BaseMaterial3D.CULL_DISABLED
	var zip_mesh: ArrayMesh = ArrayMesh.new()
	_ring_surface(zip_mesh, half, [[h - 0.008, 0.985], [h + 0.004, 0.996], [h + 0.004, 0.972], [h - 0.008, 0.962]], zip_tape, false, false, false)
	var zip: MeshInstance3D = MeshInstance3D.new()
	zip.mesh = zip_mesh
	_model.add_child(zip)
	# The haul loop at its top end, and a compression strap down each side.
	var loop_mesh: TorusMesh = TorusMesh.new()
	loop_mesh.inner_radius = 0.016
	loop_mesh.outer_radius = 0.024
	loop_mesh.rings = 12
	loop_mesh.ring_segments = 6
	var loop: MeshInstance3D = MeshInstance3D.new()
	loop.mesh = loop_mesh
	loop.material_override = webbing
	loop.position = Vector3(0.0, h * 0.62, -half.y * 0.98)
	loop.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	loop.scale = Vector3(1.0, 1.0, 1.4)
	_model.add_child(loop)
	for side: float in [-1.0, 1.0]:
		for along: float in [-0.09, 0.1]:
			_box(_model, Vector3(side * (half.x * 1.03 + 0.001), h * 0.52, along), Vector3(0.005, h * 0.72, 0.02), webbing, Vector3.ZERO)

	# The front panel, on its hinge at the pack's bottom end: zipped shut over the rim, or folded right over onto the ground (lining up). Its pocket on top, the pocket's own zip
	# across it, and the main zip's two pulls at the top corners.
	_panel = Node3D.new()
	_panel.name = "Panel"
	_panel.position = Vector3(0.0, h, half.y * 0.95)
	_model.add_child(_panel)
	var panel_shape: ArrayMesh = ArrayMesh.new()
	_ring_surface(panel_shape, half * 0.99, [[0.0, 1.0], [0.012, 1.0], [0.022, 0.95]], shell, false, false, true, 0.012)
	_cap_surface(panel_shape, half * 0.99, 0.0, 1.0, lining, false)
	var panel_mesh: MeshInstance3D = MeshInstance3D.new()
	panel_mesh.mesh = panel_shape
	panel_mesh.position = Vector3(0.0, 0.0, -half.y * 0.95)
	_panel.add_child(panel_mesh)
	var pocket_shape: ArrayMesh = ArrayMesh.new()
	_ring_surface(pocket_shape, Vector2(0.11, 0.1), [[0.0, 1.0], [0.018, 1.02], [0.03, 0.94]], shell, false, false, true, 0.012)
	var pocket: MeshInstance3D = MeshInstance3D.new()
	pocket.mesh = pocket_shape
	pocket.position = Vector3(0.0, 0.02, -half.y * 0.95 + 0.1)
	_panel.add_child(pocket)
	_box(_panel, Vector3(0.0, 0.0535, -half.y * 0.95 + 0.06), Vector3(0.19, 0.004, 0.007), zip_tape, Vector3(-4.0, 0.0, 0.0))
	_box(_panel, Vector3(0.07, 0.056, -half.y * 0.95 + 0.072), Vector3(0.012, 0.004, 0.026), plastic, Vector3(0.0, 8.0, 0.0))
	for side: float in [-1.0, 1.0]:
		_box(_panel, Vector3(side * 0.105, 0.016, -half.y * 0.95 - half.y * 0.9), Vector3(0.012, 0.004, 0.03), plastic, Vector3(0.0, side * 25.0, 0.0))

	# A shoulder strap pulled out from under it and lying on the ground beside it, its buckle.
	var strap_points: Array[Vector3] = [Vector3(half.x - 0.02, 0.006, -0.12), Vector3(half.x + 0.06, 0.006, -0.07), Vector3(half.x + 0.1, 0.006, 0.01),
		Vector3(half.x + 0.09, 0.006, 0.1), Vector3(half.x + 0.04, 0.006, 0.17)]
	for i: int in range(strap_points.size() - 1):
		var a: Vector3 = strap_points[i]
		var b: Vector3 = strap_points[i + 1]
		var piece: MeshInstance3D = _box(_model, (a + b) * 0.5, Vector3(0.055, 0.012, a.distance_to(b) + 0.012), webbing, Vector3.ZERO)
		piece.rotation.y = atan2(b.x - a.x, b.z - a.z)
	_box(_model, strap_points[strap_points.size() - 1] + Vector3(-0.02, 0.004, 0.03), Vector3(0.045, 0.014, 0.034), plastic, Vector3(0.0, -35.0, 0.0))

	# Inside: a sweater, a water bottle, a wrapper, and the photograph on top.
	_contents = Node3D.new()
	_contents.name = "Contents"
	add_child(_contents)
	var knit: StandardMaterial3D = _plain(Color(0.09, 0.17, 0.07), 0.95)
	_ball(_contents, Vector3(-0.03, 0.095, -0.07), Vector3(0.12, 0.045, 0.1), knit, Vector3(0.0, 15.0, 0.0))
	_ball(_contents, Vector3(0.05, 0.09, 0.05), Vector3(0.085, 0.04, 0.08), knit, Vector3(0.0, -20.0, 0.0))
	var bottle: MeshInstance3D = MeshInstance3D.new()
	var cylinder: CylinderMesh = CylinderMesh.new()
	cylinder.top_radius = 0.034
	cylinder.bottom_radius = 0.034
	cylinder.height = 0.2
	cylinder.radial_segments = 16
	bottle.mesh = cylinder
	var metal: StandardMaterial3D = _plain(Color(0.55, 0.56, 0.57), 0.38)
	metal.metallic = 0.85
	bottle.material_override = metal
	bottle.position = Vector3(0.075, 0.1, 0.12)
	bottle.rotation_degrees = Vector3(0.0, 70.0, 86.0)
	bottle.scale = Vector3(1.0, 1.0, 0.9)
	_contents.add_child(bottle)
	_box(bottle, Vector3(0.0, 0.112, 0.0), Vector3(0.05, 0.025, 0.05), _plain(Color(0.07, 0.07, 0.08), 0.6), Vector3.ZERO)
	_box(_contents, Vector3(-0.085, 0.118, 0.1), Vector3(0.065, 0.004, 0.1), _plain(Color(0.62, 0.36, 0.06), 0.45), Vector3(6.0, -28.0, 4.0))

	_photo = Inspectable.new()
	_photo.name = "Photograph"
	_photo.inspect_name = "ITEM_TRAIL_PHOTO_NAME"
	_photo.inspect_description = ""
	_photo.prompt_text = "PROMPT_INSPECT"
	_photo.position = Vector3(-0.02, 0.146, -0.05)
	_photo.rotation_degrees = Vector3(0.0, 12.0, 0.0)
	_contents.add_child(_photo)
	var visual: Node3D = Node3D.new()
	visual.name = "Visual"
	# Lying face up: its face is the card's +Z, turned up to +Y.
	visual.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	visual.set_meta(&"inspect_id", PHOTO_ID)
	visual.set_meta(&"inspect_back_normal", Vector3(0.0, 0.0, -1.0))
	# Looked at like any flat print or paper of the game (`photo.tscn`): shown large, tilted a little, turned over to its blank back.
	visual.set_meta(&"inspect_mode", "read")
	_photo.add_child(visual)
	var card: MeshInstance3D = MeshInstance3D.new()
	card.name = "Card"
	var card_box: BoxMesh = BoxMesh.new()
	card_box.size = Vector3(PHOTO_SIZE.x, PHOTO_SIZE.y, 0.0015)
	card.mesh = card_box
	card.material_override = _plain(Color(0.9, 0.89, 0.86), 0.85)
	visual.add_child(card)
	var face: MeshInstance3D = MeshInstance3D.new()
	face.name = "Face"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = PHOTO_SIZE
	face.mesh = quad
	var print_material: StandardMaterial3D = StandardMaterial3D.new()
	var texture: Texture2D = photo_texture
	if texture == null and ResourceLoader.exists(DEFAULT_PHOTO):
		texture = load(DEFAULT_PHOTO) as Texture2D
	print_material.albedo_texture = texture
	# A matte print: a glossy one held up in the inspect view's light shows a white glare over the middle of the picture (where the tree and the figure are).
	print_material.roughness = 0.85
	print_material.metallic_specular = 0.2
	face.material_override = print_material
	face.position = Vector3(0.0, 0.0, 0.0008)
	visual.add_child(face)
	var photo_area: Area3D = Area3D.new()
	photo_area.name = "InteractArea"
	_photo.add_child(photo_area)
	_photo_shape = CollisionShape3D.new()
	var photo_box: BoxShape3D = BoxShape3D.new()
	photo_box.size = Vector3(PHOTO_SIZE.x + 0.02, 0.03, PHOTO_SIZE.y + 0.02)
	_photo_shape.shape = photo_box
	photo_area.add_child(_photo_shape)

	# What she aims at while it is shut, and a low body so she does not walk through it (below the photograph, so that the open pack never hides it from her aim).
	var area: Area3D = Area3D.new()
	area.name = "InteractArea"
	add_child(area)
	var area_shape: CollisionShape3D = CollisionShape3D.new()
	var area_box: BoxShape3D = BoxShape3D.new()
	area_box.size = Vector3(PACK_SIZE.x + 0.08, h + 0.08, PACK_SIZE.z + 0.06)
	area_shape.shape = area_box
	area_shape.position = Vector3(0.0, (h + 0.08) * 0.5, 0.0)
	area.add_child(area_shape)
	_pack_shapes.append(area_shape)
	var solid: StaticBody3D = StaticBody3D.new()
	solid.name = "Solid"
	add_child(solid)
	var solid_shape: CollisionShape3D = CollisionShape3D.new()
	var solid_box: BoxShape3D = BoxShape3D.new()
	solid_box.size = Vector3(PACK_SIZE.x, 0.1, PACK_SIZE.z)
	solid_shape.shape = solid_box
	solid_shape.position = Vector3(0.0, 0.05, 0.0)
	solid.add_child(solid_shape)
	_pack_shapes.append(solid_shape)


func _plain(colour: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = roughness
	return material


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material, degrees: Vector3) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation_degrees = degrees
	parent.add_child(node)
	return node


func _ball(parent: Node3D, at: Vector3, radii: Vector3, material: Material, degrees: Vector3) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation_degrees = degrees
	node.scale = radii * 2.0
	parent.add_child(node)
	return node


const RING_SEGMENTS: int = 40


## A soft shape round a rounded rectangle (`half`: its half width (x) and half length (z)): a wall through rings, each `[y, scale]` (in order: up for an outside, down for a lining
## (`facing_in`)); `cap_first` closes the first ring flat, `cap_last` the last one (its middle raised by `dome`). One surface, of `material`.
func _ring_surface(mesh: ArrayMesh, half: Vector2, rings: Array, material: Material, facing_in: bool, cap_first: bool, cap_last: bool, dome: float = 0.0) -> void:
	var vertices: PackedVector3Array = PackedVector3Array()
	for ring: Array in rings:
		for i: int in RING_SEGMENTS:
			var p: Vector2 = _contour(half, i) * float(ring[1])
			vertices.append(Vector3(p.x, float(ring[0]), p.y))
	var triangles: Array[PackedInt32Array] = []
	for r: int in range(rings.size() - 1):
		for i: int in RING_SEGMENTS:
			var j: int = (i + 1) % RING_SEGMENTS
			triangles.append(PackedInt32Array([r * RING_SEGMENTS + i, (r + 1) * RING_SEGMENTS + i, r * RING_SEGMENTS + j]))
			triangles.append(PackedInt32Array([r * RING_SEGMENTS + j, (r + 1) * RING_SEGMENTS + i, (r + 1) * RING_SEGMENTS + j]))
	if cap_first:
		var centre: int = vertices.size()
		vertices.append(Vector3(0.0, float(rings[0][0]), 0.0))
		for i: int in RING_SEGMENTS:
			triangles.append(PackedInt32Array([centre, i, (i + 1) % RING_SEGMENTS]))
	if cap_last:
		var last: int = (rings.size() - 1) * RING_SEGMENTS
		var top: int = vertices.size()
		vertices.append(Vector3(0.0, float(rings[rings.size() - 1][0]) + dome, 0.0))
		for i: int in RING_SEGMENTS:
			triangles.append(PackedInt32Array([top, last + (i + 1) % RING_SEGMENTS, last + i]))
	# Which way round the faces go is worked out from the first wall face (it must face away from the middle, or toward it for a lining): the caps follow the same rule, so the
	# engine's winding convention never matters.
	var first: PackedInt32Array = triangles[0]
	var normal: Vector3 = (vertices[first[0]] - vertices[first[2]]).cross(vertices[first[0]] - vertices[first[1]])
	var outward: Vector3 = Vector3(vertices[first[0]].x, 0.0, vertices[first[0]].z)
	_commit(mesh, vertices, triangles, (normal.dot(outward) < 0.0) != facing_in, material)


## A flat rounded rectangle at height `y` (its size `shrink` of `half`), facing up or down.
func _cap_surface(mesh: ArrayMesh, half: Vector2, y: float, shrink: float, material: Material, facing_up: bool) -> void:
	var vertices: PackedVector3Array = PackedVector3Array()
	for i: int in RING_SEGMENTS:
		var p: Vector2 = _contour(half, i) * shrink
		vertices.append(Vector3(p.x, y, p.y))
	vertices.append(Vector3(0.0, y, 0.0))
	var triangles: Array[PackedInt32Array] = []
	for i: int in RING_SEGMENTS:
		triangles.append(PackedInt32Array([RING_SEGMENTS, i, (i + 1) % RING_SEGMENTS]))
	var first: PackedInt32Array = triangles[0]
	var normal: Vector3 = (vertices[first[0]] - vertices[first[2]]).cross(vertices[first[0]] - vertices[first[1]])
	_commit(mesh, vertices, triangles, (normal.y > 0.0) != facing_up, material)


func _commit(mesh: ArrayMesh, vertices: PackedVector3Array, triangles: Array[PackedInt32Array], flip: bool, material: Material) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex: Vector3 in vertices:
		tool.add_vertex(vertex)
	for triangle: PackedInt32Array in triangles:
		tool.add_index(triangle[0])
		tool.add_index(triangle[2] if flip else triangle[1])
		tool.add_index(triangle[1] if flip else triangle[2])
	tool.generate_normals()
	tool.set_material(material)
	tool.commit(mesh)


## The pack's outline, point `index` of `RING_SEGMENTS`: a superellipse, square-ish (exponent 4) at its bottom end (+Z), rounder (exponent 2.6) at its top end (-Z), domed as a
## pack's top is (the two halves meet at its sides, where both are at full width).
func _contour(half: Vector2, index: int) -> Vector2:
	var angle: float = TAU * float(index) / float(RING_SEGMENTS)
	var c: float = cos(angle)
	var s: float = sin(angle)
	var power: float = 0.5 if s >= 0.0 else 0.77
	return Vector2(half.x * signf(c) * pow(absf(c), power), half.y * signf(s) * pow(absf(s), power))
