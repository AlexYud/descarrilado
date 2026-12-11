extends Node

## The backpack by the overlook's approach (`TrailBackpack`, in `trail_encounters.tscn`), in the real dream intro at night, used with the real interaction and inspect controllers.
## A game without it (`ForestDirector.backpack`): nothing seen, nothing to aim at, nothing listening. A game with it: there and shut, solid underfoot, aimed at it says "Open"; seen from
## a few metres it is found (not from afar, not with her back to it); opened, its panel folds over and what is in it shows, the photograph on top; the photograph is inspected like any
## other paper (read, the game held while it is up) and put back where it was; the first time it is lowered one quiet rustle comes from the foot of the tree in the photograph, and
## nothing else (no camera taken, nothing said, no other sound), and never again; it can be looked at again. Story steps change nothing. A save and a load keep all of it (found,
## open, the photograph seen). In a game where it closes itself: once she is far off with it out of her view, it is shut again silently, the photograph still inside, and only once;
## in one where it does not, it stays as she left it. The photograph is its own print (not one of Sophia's). Run it as a scene (it needs a renderer: not `--headless`); it quits by
## itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_trail_backpack_smoke"
## Where she stands: beside it (1.5 m), a few metres up the trail toward the tower (4.8 m), a long way up it (9.4 m), and further on with it behind her (10 m).
const BESIDE: Vector2 = Vector2(137.04, 16.77)
const NEARBY: Vector2 = Vector2(133.0, 15.4)
const FAR: Vector2 = Vector2(128.5, 13.6)
const GONE_ON: Vector2 = Vector2(128.0, 13.5)
const ON_TOWARD: Vector2 = Vector2(115.0, 9.0)

var test_failed: bool = false
var level: Node = null
var terrain: Terrain3D = null
var player: CharacterBody3D = null
var movement: PlayerMovementController = null
var interaction: PlayerInteractionController = null
var inspect: PlayerInspectController = null
var director: ForestDirector = null
var pack: TrailBackpack = null

var _closed_ids: Array[String] = []


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	# Heard by nobody (the sounds still play and finish).
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), true)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "trail_backpack_start", "SAVE_LOCATION_DREAM_INTRO")
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	for i: int in 30:
		await get_tree().process_frame
	level.get_node("DreamIntroController").call("skip_opening")
	for i: int in 30:
		await get_tree().process_frame
	await _run()
	if inspect != null and inspect.is_open():
		inspect.close()
	SaveManager.delete_slot(1)
	print("TRAIL_BACKPACK_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	terrain = level.get_node("Terrain3D") as Terrain3D
	player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	movement = player.get("movement_controller") as PlayerMovementController
	interaction = player.get("interaction_controller") as PlayerInteractionController
	inspect = player.get("inspect_controller") as PlayerInspectController
	movement.end_cutscene_camera_control()
	player.set("cutscene_frozen", false)
	var light: Node = player.get("flashlight_controller")
	if light != null and not bool(light.get("flashlight_on")):
		light.call("turn_on")
	director = level.get_node_or_null("Scenery/TrailEncounters/ForestDirector") as ForestDirector
	pack = level.get_node_or_null("Scenery/TrailEncounters/Backpack") as TrailBackpack
	_expect(director != null and pack != null, "the backpack and the director are in the dream intro")
	if director == null or pack == null:
		return
	inspect.inspect_closed.connect(func(id: String) -> void: _closed_ids.append(id))

	var absent: int = _seed_where(false, false)
	var closes: int = _seed_where(true, true)
	var stays: int = _seed_where(true, false)
	_expect(absent > 0 and closes > 0 and stays > 0, "seeds for each kind of game: without it (%d), with it closing itself (%d), with it staying open (%d)" % [absent, closes, stays])

	await _without_it(absent)
	await _with_it(closes)
	await _persistence(closes)
	await _closes_itself()
	await _stays_open(stays)


## The first seed from 1 whose game has the backpack `present`, closing itself or not (-1 if none).
func _seed_where(present: bool, recloses: bool) -> int:
	for seed_value: int in range(1, 500):
		var bag: Dictionary = ForestDirector.backpack_for(seed_value)
		if bool(bag["present"]) == present and bool(bag["recloses"]) == (recloses and present):
			return seed_value
	return -1


## A new game's backpack from `seed_value` (its record cleared), her well away from it with it behind her (so that nothing of it is found before the test looks).
func _start_game(seed_value: int) -> void:
	await _stand(GONE_ON)
	await _look_toward(ON_TOWARD, 0.0)
	SaveManager.set_state_value(&"puzzles", TrailBackpack.KEY_STATE, null)
	director.restart(seed_value)
	await _wait(0.3)


# ============================================================
# A GAME WITHOUT IT
# ============================================================

func _without_it(seed_value: int) -> void:
	await _start_game(seed_value)
	_expect(not pack.present and not pack.visible and not pack.is_visible_in_tree(), "a game without it: nothing there to see")
	var shapes_off: bool = true
	for shape: Node in pack.find_children("*", "CollisionShape3D", true, false):
		if not (shape as CollisionShape3D).disabled:
			shapes_off = false
	_expect(shapes_off, "nothing to aim at or bump into (every shape off)")
	await _stand(BESIDE)
	await _aim_at(pack.global_position + Vector3(0.0, 0.12, 0.0))
	await _wait(0.4)
	_expect(interaction.current_interactable != pack and not pack.can_interact(player), "aimed at its place from beside it: nothing to use")
	_expect(not pack.is_processing(), "and it looks for nothing")


# ============================================================
# A GAME WITH IT
# ============================================================

func _with_it(seed_value: int) -> void:
	await _start_game(seed_value)
	_expect(pack.present and pack.recloses and pack.is_visible_in_tree() and not pack.is_open, "a game with it: there, shut")
	var area: CollisionShape3D = pack.get_node("InteractArea").get_child(0) as CollisionShape3D
	var solid: CollisionShape3D = pack.get_node("Solid").get_child(0) as CollisionShape3D
	var photo: Inspectable = pack.get_node("Contents/Photograph") as Inspectable
	var photo_shape: CollisionShape3D = photo.get_node("InteractArea").get_child(0) as CollisionShape3D
	_expect(not area.disabled and not solid.disabled and photo_shape.disabled and not pack.get_node("Contents").visible, "shut: its own shapes on, the photograph's off and out of sight")
	var texture: Texture2D = pack.photo_texture
	_expect(texture != null and texture.resource_path == TrailBackpack.DEFAULT_PHOTO, "its photograph is its own print (%s)" % (texture.resource_path if texture != null else "none"))
	_expect(not texture.resource_path.contains("photo_last") and not texture.resource_path.contains("sophia"), "not one of Sophia's")
	_expect(pack.find_children("*", "OmniLight3D", true, false).is_empty() and pack.find_children("*", "SpotLight3D", true, false).is_empty(), "no light of its own: nothing glows")

	# Found: from a few metres, looking at it; not from afar, not with her back to it.
	await _stand(FAR)
	await _aim_at(pack.global_position)
	await _wait(0.7)
	_expect(not bool(pack.record["found"]), "seen from %.1f m: not found yet" % _flat_distance())
	# (Turned away before she is moved nearer: she never faces it on the way.)
	await _look_toward(ON_TOWARD, 0.0)
	await _stand(NEARBY)
	await _look_toward(ON_TOWARD, 0.0)
	await _wait(0.7)
	_expect(not bool(pack.record["found"]), "%.1f m from it with her back to it: not found" % _flat_distance())
	await _aim_at(pack.global_position)
	await _wait(0.7)
	_expect(bool(pack.record["found"]) and not bool(pack.record["opened"]), "%.1f m from it, looking at it: found" % _flat_distance())

	# Aimed at from beside it: "Open".
	await _stand(BESIDE)
	await _aim_at(pack.global_position + Vector3(0.0, 0.12, 0.0))
	await _wait(0.4)
	_expect(interaction.current_interactable == pack and interaction.interaction_prompt.text.contains("Open"), "aimed at from beside it: \"%s\"" % interaction.interaction_prompt.text)
	interaction.try_interact(player)
	await _wait(0.8)
	var record: Dictionary = pack.record
	_expect(pack.is_open and bool(record["open"]) and bool(record["opened"]), "opened (%s)" % str(record))
	var panel: Node3D = pack.get_node("Model/Panel") as Node3D
	_expect(absf(rad_to_deg(panel.rotation.x) - TrailBackpack.PANEL_OPEN_DEGREES) < 1.0 and pack.get_node("Contents").visible, "its panel folded over (%.0f degrees), what is inside showing" % rad_to_deg(panel.rotation.x))
	_expect(area.disabled and not solid.disabled and not photo_shape.disabled, "open: the photograph to aim at, the pack still solid")
	_expect(not pack.can_interact(player), "an open pack is not opened again")

	# The photograph: inspected like any other paper.
	await _aim_at(photo.global_position)
	await _wait(0.4)
	_expect(interaction.current_interactable == photo and interaction.interaction_prompt.text.contains("Inspect"), "aimed at the photograph: \"%s\"" % interaction.interaction_prompt.text)
	interaction.try_interact(player)
	await _wait(1.2)
	_expect(inspect.is_open() and inspect.blocks_gameplay() and inspect.get_item_title() == "Photograph", "held up: \"%s\", the game held" % inspect.get_item_title())
	var visual: Node3D = photo.get_node("Visual") as Node3D
	_expect(String(visual.get_meta("inspect_mode", "")) == "read", "read like the other papers")
	_expect(not TrailEncounter.player_is_free(player), "nothing of the forest's starts while it is up (she is not free)")
	var sounds_before: Array[int] = _sounds()

	# Put down: the first time, one quiet rustle from the foot of the tree in the photograph, and nothing else.
	var closed_before: int = _closed_ids.size()
	inspect.close()
	var rustle: AudioStreamPlayer3D = null
	var t: float = 0.0
	while t < 1.0 and rustle == null:
		await get_tree().process_frame
		t += get_process_delta_time()
		rustle = pack.get_node_or_null("TreeRustle") as AudioStreamPlayer3D
	_expect(_closed_ids.size() == closed_before + 1 and _closed_ids.back() == TrailBackpack.PHOTO_ID and bool(pack.record["photo_seen"]), "put down: the photograph seen (%s)" % str(_closed_ids))
	_expect(rustle != null, "a rustle, as it is lowered")
	if rustle != null:
		var at: Vector3 = rustle.global_position
		_expect(Vector2(at.x, at.z).distance_to(pack.rustle_at) < 0.05 and rustle.volume_db <= -6.0 and rustle.playing,
			"from the foot of the tree in the photograph (%.1f m away), quietly (%.0f dB)" % [Vector2(at.x, at.z).distance_to(Vector2(player.global_position.x, player.global_position.z)), rustle.volume_db])
	var landmark: Node3D = level.get_node("Scenery/TrailEncounters/LandmarkTree") as Node3D
	var tree_at: Vector2 = Vector2(landmark.global_position.x, landmark.global_position.z)
	_expect(tree_at.distance_to(pack.rustle_at) < 1.5, "that tree is the landmark tree standing there")
	# The photograph was taken from beside the pack, of that tree (its bake's own place and aim).
	var bake: Dictionary = (load("res://tools/bake_trail_photograph.gd") as GDScript).get_script_constant_map()
	var taken_from: Vector2 = bake["CAMERA_AT"]
	var taken_of: Vector2 = bake["TREE"]
	_expect(taken_from.distance_to(Vector2(pack.global_position.x, pack.global_position.z)) < 2.0 and taken_of.distance_to(tree_at) < 0.05,
		"the photograph was taken %.1f m from the pack, of that tree" % taken_from.distance_to(Vector2(pack.global_position.x, pack.global_position.z)))
	# And nobody is there: no figure (the human model the photograph's figure is) anywhere near that tree.
	var someone: Array[String] = []
	for node: Node in level.find_children("*", "", true, false):
		if not (node is Node3D) or not (node is SilhouetteFigure or node.scene_file_path == SilhouetteFigure.MODEL):
			continue
		var p: Vector3 = (node as Node3D).global_position
		if (node as Node3D).is_visible_in_tree() and Vector2(p.x, p.z).distance_to(tree_at) < 25.0:
			someone.append(String(node.get_path()))
	_expect(someone.is_empty(), "nobody is there: no figure within 25 m of that tree %s" % str(someone))
	_expect(not movement.cutscene_camera_controlled and not bool(player.get("view_locked")), "no camera taken, her view not held")
	var new_sounds: int = 0
	for id: int in _sounds():
		if not sounds_before.has(id) and (rustle == null or id != rustle.get_instance_id()):
			new_sounds += 1
	_expect(new_sounds == 0, "no other sound starts, no sting (%d)" % new_sounds)
	await _wait(1.2)
	_expect(TrailEncounter.player_is_free(player) and not inspect.is_open(), "the photograph down, she is free again")
	_expect(visual.visible and photo.is_inside_tree() and photo.get_parent() == pack.get_node("Contents"), "the photograph is back where it was")
	_expect(pack.get_node_or_null("TreeRustle") == null, "the rustle played once and is gone")

	# Looked at again: no second rustle.
	await _aim_at(photo.global_position)
	await _wait(0.4)
	interaction.try_interact(player)
	await _wait(1.0)
	_expect(inspect.is_open() and inspect.get_item_title() == "Photograph", "the photograph can be looked at again")
	inspect.close()
	var again: bool = false
	t = 0.0
	while t < 0.8:
		await get_tree().process_frame
		t += get_process_delta_time()
		again = again or pack.get_node_or_null("TreeRustle") != null
	_expect(not again and not inspect.is_open(), "put down again: no rustle the second time")

	# Story steps change nothing of it.
	var keys: Array = [[&"puzzles", ClearingSites.KEY_DEPARTURE_DONE], [&"puzzles", ClearingSites.KEY_CAMP_ALTERED], [&"collectibles", ClearingSites.KEY_ITEM_ID]]
	var kept: Array = []
	for key: Array in keys:
		kept.append(SaveManager.get_state_value(key[0], key[1], false))
		SaveManager.set_state_value(key[0], key[1], true)
	pack.refresh()
	_expect(pack.present and pack.is_open and bool(pack.record["photo_seen"]), "story steps taken: still there, still as she left it")
	for i: int in keys.size():
		SaveManager.set_state_value(keys[i][0], keys[i][1], kept[i])
	pack.refresh()


# ============================================================
# SAVE AND LOAD
# ============================================================

func _persistence(seed_value: int) -> void:
	_expect(SaveManager.save_active_game() == OK, "the game saves")
	SaveManager.load_slot(1)
	await _wait(0.3)
	var record: Dictionary = pack.record
	_expect(director.plan_seed() == seed_value and pack.present and pack.is_open and bool(record["found"]) and bool(record["opened"]) and bool(record["photo_seen"]) and not bool(record["reclosed"]),
		"after a load: there, open, found, the photograph seen (%s)" % str(record))
	var panel: Node3D = pack.get_node("Model/Panel") as Node3D
	_expect(absf(rad_to_deg(panel.rotation.x) - TrailBackpack.PANEL_OPEN_DEGREES) < 1.0 and pack.get_node("Contents").visible, "shown open at once (no fold played)")
	var photo: Inspectable = pack.get_node("Contents/Photograph") as Inspectable
	await _stand(BESIDE)
	await _aim_at(photo.global_position)
	await _wait(0.4)
	_expect(interaction.current_interactable == photo, "the photograph is there to look at after the load")


# ============================================================
# CLOSED AGAIN
# ============================================================

func _closes_itself() -> void:
	# Walked off up the trail with it behind her: shut again, silently.
	var sounds_before: Array[int] = _sounds()
	await _stand(GONE_ON)
	await _look_toward(ON_TOWARD, 5.0)
	await _wait(0.8)
	var record: Dictionary = pack.record
	_expect(not pack.is_open and bool(record["reclosed"]) and not bool(record["open"]), "%.1f m off with it behind her: shut again (%s)" % [_flat_distance(), str(record)])
	var panel: Node3D = pack.get_node("Model/Panel") as Node3D
	_expect(absf(panel.rotation.x) < 0.01 and not pack.get_node("Contents").visible, "as it was found: panel shut, nothing showing")
	var new_sounds: int = 0
	for id: int in _sounds():
		if not sounds_before.has(id):
			new_sounds += 1
	_expect(new_sounds == 0, "without a sound")
	_expect(not pack.is_processing(), "and it looks for nothing more")

	# Back again: opened again, the photograph still inside; walked off again, it stays open.
	await _stand(BESIDE)
	await _aim_at(pack.global_position + Vector3(0.0, 0.12, 0.0))
	await _wait(0.4)
	_expect(interaction.current_interactable == pack, "back beside it: it can be opened again")
	interaction.try_interact(player)
	await _wait(0.8)
	var photo: Inspectable = pack.get_node("Contents/Photograph") as Inspectable
	await _aim_at(photo.global_position)
	await _wait(0.4)
	_expect(pack.is_open and interaction.current_interactable == photo, "the photograph is still inside")
	await _stand(GONE_ON)
	await _look_toward(ON_TOWARD, 5.0)
	await _wait(0.8)
	_expect(pack.is_open and bool(pack.record["reclosed"]), "off again with it behind her: it stays open (it closes itself once)")


func _stays_open(seed_value: int) -> void:
	await _start_game(seed_value)
	_expect(pack.present and not pack.recloses and not pack.is_open, "a game where it does not close itself: there, shut")
	await _stand(BESIDE)
	await _aim_at(pack.global_position + Vector3(0.0, 0.12, 0.0))
	await _wait(0.4)
	interaction.try_interact(player)
	await _wait(0.8)
	await _stand(GONE_ON)
	await _look_toward(ON_TOWARD, 5.0)
	await _wait(0.8)
	_expect(pack.is_open and not bool(pack.record["reclosed"]), "opened, walked off with it behind her: still open")


# ============================================================
# HELPERS
# ============================================================

## What is playing now (by instance id) that a moment of the forest's could have started: the trail encounters' own sounds, and a horror hit anywhere (the forest's ambience,
## which comes and goes by itself, is left out).
func _sounds() -> Array[int]:
	var ids: Array[int] = []
	var encounters: Node = level.get_node("Scenery/TrailEncounters")
	for kind: String in ["AudioStreamPlayer3D", "AudioStreamPlayer"]:
		for node: Node in get_tree().root.find_children("*", kind, true, false):
			var playing: bool = bool(node.get("playing"))
			var stream: AudioStream = node.get("stream") as AudioStream
			var sting: bool = String(node.name).begins_with("HorrorHit") or (stream != null and stream == HorrorHitSound.stream())
			if playing and (encounters.is_ancestor_of(node) or sting):
				ids.append(node.get_instance_id())
	return ids


func _flat_distance() -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return Vector2(camera.global_position.x - pack.global_position.x, camera.global_position.z - pack.global_position.z).length()


func _stand(point: Vector2) -> void:
	var height: float = terrain.data.get_height(Vector3(point.x, 0.0, point.y))
	player.global_position = Vector3(point.x, height + 0.9, point.y)
	player.velocity = Vector3.ZERO
	await _wait(0.3)


## Turns her view onto `target` (her look's pitch: positive is down).
func _aim_at(target: Vector3) -> void:
	var eye: Vector3 = get_viewport().get_camera_3d().global_position
	var d: Vector3 = target - eye
	movement.look_yaw = -rad_to_deg(atan2(-d.x, -d.z) - player.global_rotation.y)
	movement.look_pitch = -rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length()))
	await _wait(0.2)


func _look_toward(point: Vector2, pitch: float) -> void:
	var eye: Vector3 = get_viewport().get_camera_3d().global_position
	var d: Vector2 = point - Vector2(eye.x, eye.z)
	movement.look_yaw = -rad_to_deg(atan2(-d.x, -d.y) - player.global_rotation.y)
	movement.look_pitch = pitch
	await _wait(0.2)


func _wait(seconds: float) -> void:
	var t: float = 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		test_failed = true
		push_error("TRAIL_BACKPACK_SMOKE_TEST: " + message)
		print("  FAILED: ", message)
