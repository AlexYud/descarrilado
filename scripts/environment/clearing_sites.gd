extends Node3D
class_name ClearingSites

## The North Trail's two camp sites (A near the gate, B the old clearing farther on, toward the signal tower) and the ONE fig tree camp that stands at one of them.
##
## There is a single camp scene (`Scenery/FigClearing`: its scenery, its dressing, its story) and it is never copied: it is put at a site. Both sites were built in the terrain to carry it
## (`tools/build_two_clearings.gd`): site A is site B's ground, its plants and the first metres of its ways in and out, turned and set down on the upland, so that the camp looks the same at either.
## Where the camp is not, the site is in its FOREST state, prepared once and only switched here:
##   - its floor painted back to the forest floor round it, except a trail through the middle (a handful of the terrain's control cells, the same kind of paint the altered camp uses),
##   - the forest's own plants grown over the floor (the terrain's meshes and the wind's materials, as MultiMeshes: no instancer edit while the game is played),
##   - the forest's invisible walls along that trail instead of round the camp's floor.
## Everything comes from `clearing_sites.json`, written by the build tool.
##
## The story (milestone 2 of the two-clearing North Trail; `story_layout()` reads it from the saved flags, so a loaded game is always put back the same way):
##   A  the camp stands at A (`story_site`), B is forest. Photo 1, Photo 2 and the J & S lockbox (0412) with the tower's key are at the camp.
##   B  once Sophia's photograph has been read (`fig_departure_done`) AND the tower's key has been taken (`collectibles/brass_signal_key`), the player who leaves A along the
##      trail toward the tower is watched (`_watch_the_switch`): inside the stretch of the A to B trail from which neither camp can be seen (measured at standing eye height, Low and Ultra,
##      `SWITCH_MIN_FROM_A`/`SWITCH_MIN_FROM_B`, within `SWITCH_LATERAL` of the trail), coming from A's side, the camp moves to B and is altered, in one frame (`switch_to_b`:
##      `fig_camp_altered` saved first). A is forest from then on. Nothing else (no fade, no barrier, no prompt) is involved.
##   C  after the tower's cinematic Juliana wakes at B under the black (`FigTowerWakeUp` calls `follow_story()` before it moves her): the camp is at B, as it was, for good; A stays forest.
##      A player who went to the tower another way (by the shed) and never walked the A to B trail finds the camp at B only then: B was never seen altered, and that is allowed.
## The developer console's `campsite` command previews any layout without saving anything (and the story's switch waits while a preview is on).
## For a playtest of the walk between them, `preview_both` (console: `campsite both`) shows both clearings at once: the camp itself at A and a look-only, script-free copy of it at B, altered.
##
## This node must come BEFORE the camp in the scene: the camp is put at its site before any of the camp's own scripts start.

signal layout_changed(site: StringName)

const DATA_PATH: String = "res://scenes/environment/clearing_sites.json"
const SITES: Array[StringName] = [&"a", &"b"]
## How high the eyes are over the ground, for the views this node gives (`entrance_view`).
const EYE_HEIGHT: float = 1.52

@export var camp_path: NodePath = ^"../FigClearing"
## The site the camp stands at when the North Trail begins (before the switch, `story_layout`).
@export var story_site: StringName = &"a"

var camp: Node3D = null
## The site the camp stands at now (empty while a preview shows both sites as forest).
var camp_site: StringName = &""
var frames: Dictionary = {}
## True while the developer preview has changed the layout.
var preview_active: bool = false

var _data: Dictionary = {}
var _fill: Dictionary = {}
var _walls: Dictionary = {}
var _forest: Dictionary = {}
var _painted_forest: Dictionary = {}
var _terrain: Terrain3D = null
## True once the control maps have been sent to the GPU whole (`_send_control`).
var _sent_control: bool = false
var _camp_hidden_at: Transform3D = Transform3D.IDENTITY

## False while a build tool loads the level to edit and save the terrain (`scripts/tools/align_ground_leaves`, `snap_vegetation`): the floors' paint of the forest states is the running game's, never saved into the terrain.
static var paint_terrain: bool = true


func _ready() -> void:
	if Engine.is_editor_hint():
		return

	add_to_group(GROUP)
	camp = get_node_or_null(camp_path) as Node3D
	if not _load():
		return

	_build_walls()
	_load_leg()
	set_layout(story_layout())
	_build_fill.call_deferred()


func _load() -> bool:
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("ClearingSites: %s is missing (run tools/build_two_clearings.tscn)." % DATA_PATH)
		return false

	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not parsed is Dictionary:
		push_warning("ClearingSites: %s could not be read." % DATA_PATH)
		return false

	_data = parsed
	for site: StringName in SITES:
		var s: Dictionary = _data["sites"][String(site)]
		var o: Array = s["origin"]
		frames[site] = Transform3D(Basis(Vector3.UP, deg_to_rad(float(s["yaw_degrees"]))), Vector3(o[0], o[1], o[2]))
		_forest[site] = false
	return true


# ============================================================
# LAYOUT
# ============================================================

## Puts the camp at a site (`a` or `b`) and shows the other as forest; an empty site shows both as forest (the camp is taken out of the world).
func set_layout(site: StringName) -> void:
	if frames.is_empty():
		return

	for s: StringName in SITES:
		_set_forest(s, s != site)
	if camp != null:
		if site == &"":
			_hide_camp()
		else:
			_show_camp(frames[site])
	camp_site = site
	_paint_when_ready()
	layout_changed.emit(site)


func site_frame(site: StringName) -> Transform3D:
	return frames.get(site, Transform3D.IDENTITY)


## Where a player coming along the North Trail first stands looking into a site (on its way in, 13 m out), at standing eye height, looking at the middle.
func entrance_view(site: StringName) -> Transform3D:
	var frame: Transform3D = site_frame(site)
	var at_local: Array = _data["entrance_local"]["in"]
	var at: Vector3 = frame * Vector3(float(at_local[0]), 0.0, float(at_local[1]))
	at.y = _ground(at) + EYE_HEIGHT
	var middle: Vector3 = frame.origin + Vector3(0.0, 1.2, 0.0)
	return Transform3D(Basis.looking_at(middle - at, Vector3.UP), at)


func is_forest(site: StringName) -> bool:
	return bool(_forest.get(site, false))


func _show_camp(frame: Transform3D) -> void:
	camp.global_transform = frame
	camp.visible = true
	camp.process_mode = Node.PROCESS_MODE_INHERIT


## Out of the world: hidden, still, and its solids far under the ground (only the developer preview does this).
func _hide_camp() -> void:
	camp.visible = false
	camp.process_mode = Node.PROCESS_MODE_DISABLED
	camp.global_position = Vector3(camp.global_position.x, -500.0, camp.global_position.z)


func _set_forest(site: StringName, on: bool) -> void:
	_forest[site] = on
	var fill: Node3D = _fill.get(site) as Node3D
	if fill != null:
		fill.visible = on
	var walls: Dictionary = _walls.get(site, {})
	if walls.has("camp"):
		(walls["camp"] as CollisionShape3D).set_deferred("disabled", on)
	if walls.has("forest"):
		(walls["forest"] as CollisionShape3D).set_deferred("disabled", not on)


# ============================================================
# THE STORY: A, THEN THE ALTERED CAMP AT B, THEN THE CAMP AT B (see the top of the file)
# ============================================================

## Raised once, in the frame the camp moves from A to B and is altered (state B).
signal camp_switched

const GROUP: StringName = &"clearing_sites"
const STATE_SECTION: StringName = &"puzzles"
const KEY_DEPARTURE_DONE: StringName = &"fig_departure_done"
const KEY_CAMP_ALTERED: StringName = &"fig_camp_altered"
const KEY_LOOP_DONE: StringName = &"fig_loop_done"
const KEY_TOWER_DONE: StringName = &"fig_tower_cinematic_done"
const KEY_WAKE_DONE: StringName = &"fig_tower_wake_done"
## The tower's key (an inventory id; `collectibles/<id>` is saved when it is taken, and stays so after the door has used it up).
const KEY_ITEM_ID: StringName = &"brass_signal_key"
## The switch window, measured along the trail from A's exit to B's mouth at standing eye height on Low and Ultra, flashlight on and off, looking straight at each camp, on the
## trail's middle and a metre to each side (`res://.godot/zz_m2/visibility.gd`, 2026-11-27): A was last seen 28.3 m from its middle (Ultra), B first 24.1 m short of its middle (Ultra);
## Low sees less. From where the player is at least this far from A's middle and this far from B's, no pixel of either camp changes when it is taken away (about 3 m of the trail's length).
const SWITCH_MIN_FROM_A: float = 29.0
const SWITCH_MIN_FROM_B: float = 25.5
## The player has to be on the trail itself (this far from its middle line at most): its banks are the forest's own walls, so it cannot be left there.
const SWITCH_LATERAL: float = 3.5
## A player within this many metres of a site's middle is on that site's side of the trail (the switch needs the player to have come from A's).
const SIDE_RADIUS: float = 18.0

## The trail from A's exit to B's mouth (the walk line's points between the two floors, x and z).
var _leg: PackedVector2Array = PackedVector2Array()
## True while the player last stood on A's side of the trail (see `SIDE_RADIUS`); unknown (-1) until the first frame.
var _came_from_a: int = -1
var _player: Node3D = null


## Where the story puts the camp: at B (`&"b"`) once it has been altered (state B) or the tower has been played (state C, and the wake-up), else at `story_site` (state A).
static func story_layout_for_flags() -> StringName:
	for key: StringName in [KEY_CAMP_ALTERED, KEY_LOOP_DONE, KEY_TOWER_DONE, KEY_WAKE_DONE]:
		if bool(SaveManager.get_state_value(STATE_SECTION, key, false)):
			return &"b"
	return &""


func story_layout() -> StringName:
	var site: StringName = story_layout_for_flags()
	return site if site != &"" else story_site


## True once the story has what it needs to let A go: Sophia's photograph read and the tower's key taken.
static func ready_to_leave_a() -> bool:
	return bool(SaveManager.get_state_value(STATE_SECTION, KEY_DEPARTURE_DONE, false)) and bool(SaveManager.get_state_value(&"collectibles", KEY_ITEM_ID, false))


## One line for the developer console: which state the story is in and what the switch still waits for.
func story_summary() -> String:
	var state: String = "A (the camp at A)"
	if bool(SaveManager.get_state_value(STATE_SECTION, KEY_TOWER_DONE, false)) or bool(SaveManager.get_state_value(STATE_SECTION, KEY_WAKE_DONE, false)):
		state = "C (the camp at B, as it was)"
	elif story_layout_for_flags() == &"b":
		state = "B (the altered camp at B)"
	var photo: bool = bool(SaveManager.get_state_value(STATE_SECTION, KEY_DEPARTURE_DONE, false))
	var key: bool = bool(SaveManager.get_state_value(&"collectibles", KEY_ITEM_ID, false))
	return "%s; Photo 2 read %s, tower key taken %s" % [state, "yes" if photo else "no", "yes" if key else "no"]


## Puts the camp where the story says (the wake-up calls it under the black, before it moves Juliana). Nothing while a developer preview is on.
func follow_story() -> void:
	if frames.is_empty() or preview_active:
		return

	var site: StringName = story_layout()
	if site != camp_site:
		set_layout(site)


## State B: the camp leaves A for B and is altered, in this frame, saved first. Idempotent (and nothing while a developer preview is on).
## It is made where neither camp can be seen, so the altered camp's costly new things, which cannot be seen from there, are built in the frames after this one, a piece in each, so that no frame of the
## walk is long (`AlteredClearing.alter_now`; the switch was a single frame of 76 to 106 ms on an RX 580 at Low, 2026-12-02). The camp's place, the forest's plants and walls, the floors' paint, the save
## and everything taken away from the camp change in this frame.
func switch_to_b() -> void:
	if frames.is_empty() or preview_active or camp_site == &"b":
		return

	SaveManager.set_state_value(STATE_SECTION, KEY_CAMP_ALTERED, true)
	set_layout(&"b")
	var change: AlteredClearing = _altered()
	if change != null:
		change.alter_now(true)
	camp_switched.emit()


func _physics_process(_delta: float) -> void:
	_watch_the_switch()


## Every physics frame while the camp is at A and the story allows it: the player's place against the window (a few distance checks; the trail's line only when they pass).
func _watch_the_switch() -> void:
	if camp_site != story_site or preview_active or _leg.size() < 2:
		return

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Node3D
		if _player == null:
			return

	var at: Vector2 = Vector2(_player.global_position.x, _player.global_position.z)
	var from_a: float = at.distance_to(_site_xz(&"a"))
	var from_b: float = at.distance_to(_site_xz(&"b"))
	if _came_from_a == -1:
		_came_from_a = 1 if from_a < from_b else 0
	if from_a < SIDE_RADIUS:
		_came_from_a = 1
	elif from_b < SIDE_RADIUS:
		_came_from_a = 0

	if _came_from_a != 1 or from_a < SWITCH_MIN_FROM_A or from_b < SWITCH_MIN_FROM_B:
		return
	if story_layout_for_flags() != &"" or not ready_to_leave_a():
		return
	if _distance_to_leg(at) > SWITCH_LATERAL:
		return

	switch_to_b()


func _site_xz(site: StringName) -> Vector2:
	var origin: Vector3 = site_frame(site).origin
	return Vector2(origin.x, origin.z)


## The A to B trail out of the walk line: from the last of its points on A's floor to the first on B's.
func _load_leg() -> void:
	_leg.clear()
	var flat: Array = (_data.get("route", {}) as Dictionary).get("walk", [])
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(0, flat.size() - 1, 2):
		points.append(Vector2(float(flat[i]), float(flat[i + 1])))
	var a: Vector2 = _site_xz(&"a")
	var b: Vector2 = _site_xz(&"b")
	var last_a: int = -1
	for i: int in points.size():
		if points[i].distance_to(a) < 10.0:
			last_a = i
	if last_a < 0:
		return
	for i: int in range(last_a, points.size()):
		_leg.append(points[i])
		if points[i].distance_to(b) < 10.0:
			break


func _distance_to_leg(at: Vector2) -> float:
	var best: float = INF
	for i: int in range(1, _leg.size()):
		best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, _leg[i - 1], _leg[i])))
	return best


# ============================================================
# DEVELOPER PREVIEW (nothing is saved)
# ============================================================

## The camp at a site, as it is or altered (Sophia's things gone, the page, the weak fire), or both sites as forest (`site` empty). Writes nothing to the save.
func preview(site: StringName, altered: bool = false) -> void:
	_free_replica()
	var change: AlteredClearing = _altered()
	if change != null and change.is_applied:
		change.revert()
	preview_active = true
	set_layout(site)
	if altered and change != null and site != &"":
		change.apply()


## Back to the layout the story has.
func preview_reset() -> void:
	_free_replica()
	var change: AlteredClearing = _altered()
	if change != null and change.is_applied and not AlteredClearing.is_altered_state():
		change.revert()
	preview_active = false
	set_layout(story_layout())
	if change != null and not change.is_applied and AlteredClearing.is_altered_state():
		change.apply()


func _altered() -> AlteredClearing:
	if camp == null:
		return null
	var sequence: FigClearingSequence = camp as FigClearingSequence
	if sequence == null or sequence.dressing == null:
		return null
	return sequence.dressing.get_node_or_null("AlteredClearing") as AlteredClearing


# ============================================================
# DEVELOPER PREVIEW OF BOTH CLEARINGS AT ONCE (a playtest of the walk from A to B; nothing is saved)
# ============================================================

## The script-free copy of the camp standing at B while `preview_both` is on (null otherwise).
var replica: Node3D = null
## [world position, control value before] of every ground point the copy's altered ground painted, to give back.
var _replica_ground: Array = []
## The kinds of node the copy is made of: what is seen and what is solid; nothing that runs, plays a sound or can be used.
const REPLICA_VISUALS: Array[String] = ["MeshInstance3D", "MultiMeshInstance3D", "Label3D", "Sprite3D", "Decal", "GPUParticles3D", "CPUParticles3D", "OmniLight3D", "SpotLight3D", "FogVolume"]
const REPLICA_SKIPPED_PROPERTIES: Array[String] = ["script", "transform", "global_transform", "rotation", "rotation_degrees", "quaternion", "basis", "scale", "position", "skeleton", "skin", "visibility_parent", "owner", "unique_name_in_owner"]
const CAMPFIRE_SCENE: String = "res://scenes/objects/campfire_fire.tscn"


## Both clearings at their places at once, for a playtest of the walk between them: the camp itself stays at A as the story has it (as it is, with all it does), and site B shows a COPY of it that is
## only there to be seen and bumped into: its meshes, lights, particles and solids, with none of the camp's scripts, nothing that can be used or picked up, no album and no recorder. With `altered_b`
## the copy is the second clearing: Sophia's tent, bedroll, jacket and cup, the thermos, the lockbox and two of the three logs gone, the page "ELA SUMIU." where the album stood, the weaker fire and lantern,
## the pale pressed ground where her tent and bedroll stood (as `AlteredClearing` makes them). Writes nothing to the save; `preview`, `preview_reset` (and `campsite reset`) take the copy away.
func preview_both(altered_b: bool = true) -> void:
	var change: AlteredClearing = _altered()
	if change != null and change.is_applied:
		change.revert()
	_free_replica()
	preview_active = true
	set_layout(&"a")
	_set_forest(&"b", false)
	_paint_when_ready()
	_build_replica(&"b", altered_b)


func _build_replica(site: StringName, altered: bool) -> void:
	var sequence: FigClearingSequence = camp as FigClearingSequence
	if sequence == null:
		return
	var props: FigClearingProps = sequence.dressing
	# The copy is the camp moved from where it stands to the other site.
	var move: Transform3D = frames[site] * camp.global_transform.affine_inverse()
	replica = Node3D.new()
	replica.name = "PreviewCamp_%s" % String(site).to_upper()
	add_child(replica)
	replica.global_transform = Transform3D.IDENTITY

	var skip: Array[Node] = [sequence.fire]
	var scenery: Node = sequence.get_node_or_null("Scenery")
	if altered:
		skip.append_array([sequence.album, sequence.recorder])
		if scenery != null:
			skip.append(scenery.get_node_or_null(AlteredClearing.SOPHIA_TENT))
		if props != null:
			skip.append_array([props.jacket, props.cup, props.thermos, props.lockbox])
			if props.sleeping_area != null:
				skip.append(props.sleeping_area.get_node_or_null("Sophia"))
			for i: int in props.seats.size():
				if i != AlteredClearing.KEPT_SEAT_INDEX:
					skip.append(props.seats[i])
	var copies: Dictionary = {}
	_copy_into_replica(camp, move, skip, copies)

	# The fire: a fire of its own (the same scene and settings as the camp's), burning as weakly as the altered camp's.
	if sequence.fire != null:
		var fire: CampfireFire = (load(CAMPFIRE_SCENE) as PackedScene).instantiate() as CampfireFire
		for property: Dictionary in sequence.fire.get_property_list():
			if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(property["usage"]) & PROPERTY_USAGE_STORAGE:
				fire.set(property["name"], sequence.fire.get(property["name"]))
		replica.add_child(fire)
		fire.global_transform = move * sequence.fire.global_transform
		fire.set_baseline(AlteredClearing.FIRE_BASELINE if altered else sequence.fire.baseline)

	if not altered or props == null:
		return
	# The lantern burns lower.
	if props.lantern_light != null and copies.has(props.lantern_light):
		var light: OmniLight3D = copies[props.lantern_light] as OmniLight3D
		light.light_energy *= AlteredClearing.LANTERN_LEVEL / maxf(props.lantern_level, 0.01)
	# The page where the album stood (only its paper and writing: the page itself, which can be picked up and read, is the camp's and is made by `AlteredClearing` in the story).
	var top: MeshInstance3D = scenery.get_node_or_null("CampTable/TableTop") as MeshInstance3D if scenery != null else null
	if sequence.album != null and top != null:
		var note: ElaNote = ElaNote.new()
		replica.add_child(note)
		var surface: float = (top.global_transform * Vector3(0.0, top.get_aabb().end.y, 0.0)).y
		var at: Transform3D = Transform3D(Basis(Vector3.UP, sequence.album.global_rotation.y + deg_to_rad(7.0)) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(sequence.album.global_position.x, surface + 0.0009, sequence.album.global_position.z))
		note.global_transform = move * at
		var visual: Node3D = note.get_node_or_null("Visual") as Node3D
		if visual != null:
			visual.reparent(replica, true)
			for key: StringName in visual.get_meta_list():
				visual.remove_meta(key)
		replica.remove_child(note)
		note.free()
	# The ground where her tent and bedroll stood.
	var change: AlteredClearing = _altered()
	_terrain = _find_terrain()
	if change != null and _terrain != null and _terrain.data != null:
		var tent: Node3D = scenery.get_node_or_null(AlteredClearing.SOPHIA_TENT) as Node3D if scenery != null else null
		var roll: Node3D = props.sleeping_area.get_node_or_null("Sophia") as Node3D if props.sleeping_area != null else null
		if tent != null:
			_wear_replica_ground(move * tent.global_transform, change.tent_half_size, change.tent_patch_blend, change.ground_id)
		if roll != null:
			_wear_replica_ground(move * roll.global_transform, change.bedroll_half_size, change.bedroll_patch_blend, change.ground_id)
		_terrain.data.update_maps(Terrain3DRegion.TYPE_CONTROL, true, false)


## Copies what is seen and what is solid under `node` (not the nodes in `skip`, nor what is hidden) into the replica, each where `move` puts it.
func _copy_into_replica(node: Node, move: Transform3D, skip: Array[Node], copies: Dictionary) -> void:
	for child: Node in node.get_children():
		if child in skip:
			continue
		if child is Node3D and not (child as Node3D).visible:
			continue
		if child is Area3D or child is AudioStreamPlayer3D or child is Camera3D:
			continue
		if child.get_class() in REPLICA_VISUALS:
			var copy: Node3D = ClassDB.instantiate(child.get_class()) as Node3D
			for property: Dictionary in child.get_property_list():
				var name: String = property["name"]
				if not int(property["usage"]) & PROPERTY_USAGE_STORAGE or name in REPLICA_SKIPPED_PROPERTIES or name.begins_with("metadata/"):
					continue
				copy.set(name, child.get(name))
			copy.name = child.name
			replica.add_child(copy)
			copy.global_transform = move * (child as Node3D).global_transform
			copies[child] = copy
		elif child is StaticBody3D:
			var body: StaticBody3D = StaticBody3D.new()
			body.collision_layer = (child as StaticBody3D).collision_layer
			body.collision_mask = 0
			replica.add_child(body)
			body.global_transform = move * (child as Node3D).global_transform
			for shape: Node in child.get_children():
				if shape is CollisionShape3D and not (shape as CollisionShape3D).disabled:
					var s: CollisionShape3D = CollisionShape3D.new()
					s.shape = (shape as CollisionShape3D).shape
					body.add_child(s)
					s.global_transform = move * (shape as CollisionShape3D).global_transform
		_copy_into_replica(child, move, skip, copies)


## The pale pressed ground of a footprint (`half` metres each way in `frame`), as `AlteredClearing` wears it, remembering what was there.
func _wear_replica_ground(frame: Transform3D, half: Vector2, blend: float, ground_id: int) -> void:
	var data: Terrain3DData = _terrain.data
	var step: float = 0.3
	var soft: float = 0.35
	var ix: int = int(ceil((half.x + soft) / step))
	var iz: int = int(ceil((half.y + soft) / step))
	for i: int in range(-ix, ix + 1):
		for j: int in range(-iz, iz + 1):
			var local: Vector2 = Vector2(float(i), float(j)) * step
			var out: Vector2 = Vector2(maxf(absf(local.x) - half.x, 0.0), maxf(absf(local.y) - half.y, 0.0))
			var weight: float = 1.0 - smoothstep(0.0, soft, out.length())
			if weight <= 0.05:
				continue
			var world: Vector3 = frame * Vector3(local.x, 0.0, local.y)
			if is_nan(data.get_height(world)):
				continue
			_replica_ground.append([world, data.get_control(world)])
			data.set_control_auto(world, false)
			if weight > 0.55:
				data.set_control_base_id(world, ground_id)
				data.set_control_overlay_id(world, 1)
				data.set_control_blend(world, blend)
			else:
				data.set_control_blend(world, minf(data.get_texture_id(world).z, 0.25))


func _free_replica() -> void:
	if replica != null and is_instance_valid(replica):
		replica.queue_free()
	replica = null
	if _replica_ground.is_empty() or _terrain == null or _terrain.data == null:
		_replica_ground.clear()
		return
	for i: int in range(_replica_ground.size() - 1, -1, -1):
		_terrain.data.set_control(_replica_ground[i][0] as Vector3, int(_replica_ground[i][1]))
	_replica_ground.clear()
	_terrain.data.update_maps(Terrain3DRegion.TYPE_CONTROL, true, false)


# ============================================================
# THE FOREST STATES
# ============================================================

func _build_walls() -> void:
	var walls: Dictionary = _data.get("walls", {})
	for site: StringName in SITES:
		var body: StaticBody3D = StaticBody3D.new()
		body.name = "Walls_%s" % String(site).to_upper()
		add_child(body)
		body.global_transform = Transform3D.IDENTITY
		var entry: Dictionary = {}
		for kind: String in ["camp", "forest"]:
			var flat: Array = walls.get(String(site), {}).get(kind, [])
			if flat.size() < 9:
				continue
			var faces: PackedVector3Array = PackedVector3Array()
			for i: int in range(0, flat.size() - 2, 3):
				faces.append(Vector3(flat[i], flat[i + 1], flat[i + 2]))
			var polygon: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
			polygon.backface_collision = true
			polygon.set_faces(faces)
			var shape: CollisionShape3D = CollisionShape3D.new()
			shape.name = kind.capitalize()
			shape.shape = polygon
			body.add_child(shape)
			entry[kind] = shape
		_walls[site] = entry


func _build_fill() -> void:
	_terrain = _find_terrain()
	if _terrain == null or _terrain.assets == null:
		return

	var wind: VegetationWind = null
	for node: Node in get_tree().root.find_children("*", "VegetationWind", true, false):
		wind = node as VegetationWind
	var by_id: Dictionary = {}
	for f: Array in _data.get("fill_local", []):
		var id: int = int(f[0])
		if not by_id.has(id):
			by_id[id] = []
		(by_id[id] as Array).append(f)
	for site: StringName in SITES:
		var root: Node3D = Node3D.new()
		root.name = "Forest_%s" % String(site).to_upper()
		add_child(root)
		root.global_transform = frames[site]
		for id: int in by_id:
			var asset: Terrain3DMeshAsset = _terrain.assets.get_mesh_asset(id)
			var mesh: Mesh = asset.get_mesh(0) if asset != null else null
			if mesh == null:
				continue
			var list: Array = by_id[id]
			var multimesh: MultiMesh = MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.use_colors = true
			multimesh.mesh = mesh
			multimesh.instance_count = list.size()
			for i: int in list.size():
				var v: Array = list[i]
				var basis: Basis = Basis(Vector3(v[1], v[2], v[3]), Vector3(v[4], v[5], v[6]), Vector3(v[7], v[8], v[9]))
				multimesh.set_instance_transform(i, Transform3D(basis, Vector3(v[10], v[11], v[12])))
				multimesh.set_instance_color(i, Color(v[13], v[14], v[15], v[16]))
			var plants: MultiMeshInstance3D = MultiMeshInstance3D.new()
			plants.name = "M%d" % id
			plants.multimesh = multimesh
			plants.cast_shadow = int(asset.get("cast_shadows")) as GeometryInstance3D.ShadowCastingSetting
			var override: Material = wind.asset_override_material(asset.name) if wind != null else null
			plants.material_override = override if override != null else asset.material_override
			var reach: float = float(asset.get("lod%d_range" % clampi(int(asset.get("last_lod")), 0, 9)))
			if reach > 0.0:
				plants.visibility_range_end = reach
			root.add_child(plants)
		root.visible = is_forest(site)
		_fill[site] = root


## The floors' paint follows the states (the terrain may not be ready yet when the game loads: it is waited for). After the first paint only the regions painted are sent to the GPU again
## (`_send_control`): the switch paints in the frame it is made, and all 323 regions took about 3 ms more.
func _paint_when_ready() -> void:
	if not paint_terrain:
		return
	for _try: int in 300:
		_terrain = _find_terrain()
		if _terrain != null and _terrain.data != null and _terrain.data.get_region_count() > 0:
			break
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if _terrain == null or _terrain.data == null:
		return

	var regions: Dictionary = {}
	for site: StringName in SITES:
		var want: bool = is_forest(site)
		if bool(_painted_forest.get(site, false)) == want:
			continue
		var cells: Array = _data["paint"].get(String(site), [])
		for i: int in range(0, cells.size() - 3, 4):
			var at: Vector3 = Vector3(cells[i], 0.0, cells[i + 1])
			_terrain.data.set_control(at, int(cells[i + 3] if want else cells[i + 2]))
			var region: Terrain3DRegion = _terrain.data.get_regionp(at)
			if region != null:
				regions[region] = true
		_painted_forest[site] = want
	if not regions.is_empty():
		_send_control(regions.keys())


## The terrain's control maps to the GPU: all of them the first time (a game being loaded), then only `regions` (marked edited for it, as the terrain's own editor does).
func _send_control(regions: Array) -> void:
	if not _sent_control:
		_sent_control = true
		_terrain.data.update_maps(Terrain3DRegion.TYPE_CONTROL, true, false)
		return

	var marked: Array[Terrain3DRegion] = []
	for region: Terrain3DRegion in regions:
		if not region.is_edited():
			region.set_edited(true)
			marked.append(region)
	_terrain.data.update_maps(Terrain3DRegion.TYPE_CONTROL, false, false)
	for region: Terrain3DRegion in marked:
		region.set_edited(false)


func _ground(at: Vector3) -> float:
	var terrain: Terrain3D = _find_terrain()
	if terrain == null or terrain.data == null:
		return at.y
	var height: float = terrain.data.get_height(at)
	return at.y if is_nan(height) else height


## The level's terrain: the one found before while it is still in the game (looking through the whole tree took about 4.5 ms, in the frame of the switch).
func _find_terrain() -> Terrain3D:
	if not is_inside_tree():
		return null
	if is_instance_valid(_terrain) and _terrain.is_inside_tree():
		return _terrain
	for node: Node in get_tree().root.find_children("*", "Terrain3D", true, false):
		return node as Terrain3D
	return null
