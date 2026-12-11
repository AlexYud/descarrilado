extends Node

## The forest's moments (`trail_encounters.tscn`) as the `ForestDirector` plays them, in the real dream intro, walked with the real controls (the `up` and `sprint` actions; the view kept on
## the trail). The plan is forced onto two known spots (`ForestDirector.force`): the steps behind her on the North Trail's first bend, the Polaroid on the rise toward the tower.
## The following footsteps: armed by walking into the stretch, silent while she walks; when she stops and stays still about 0.8 s, one step 4 to 6 units behind her on her own trail, then one
## more a little nearer, a distinct moment later, and then nothing; never with a step of hers (walking on after the first: that one only); brief stops, and a stop while the map is open, are
## not stops; off the end of the stretch unheard, the chance is let go for good; not once A's story has begun. The Polaroid behind her: only in state B, walking away from B; fired between two
## of her steps; one click and one flash from 4 to 6 units behind her, a spot pointed on past her that casts only her stand-in's shadow (the stand-in drawn for shadows only, on its own
## layer, at her feet; every other light's caster mask without that layer for the flash and given back exactly after); nothing left behind; the tower untouched. The moments are directed
## (no line and no key of their own, idle between turns), none starts on a teleport into its place, none starts again on walking back, and what became of each stays through a save and a
## load. The scene also holds the animal crossing the trail (`TrailAnimalCrossing`) and the backpack with the tree of its photograph (`TrailBackpack`): each has a test of its own; here,
## only that they are the scene's only other things, that the animal is directed and idle like the rest, and that the moments themselves add no body and nothing to see. Run it as a
## scene (it needs a renderer: not `--headless`); it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const ENCOUNTERS: String = "res://scenes/levels/trail_encounters.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_trail_encounters_smoke"
## The plan's seed for the run (the spots are forced; the seed only fixes the spacing draws).
const SEED: int = 20261210
## Frame slack on measured times (the follower plays on the first frame after its time; her step is raised in the physics frame).
const TIME_SLACK: float = 0.04

var test_failed: bool = false
var level: Node = null
var player: CharacterBody3D = null
var movement: PlayerMovementController = null
var director: ForestDirector = null
var follow: TrailFollowSteps = null
var shutter: TrailFarShutter = null
var groan: TrailTreeGroan = null

var _her_steps: Array[float] = []
var _their_steps: Array[Dictionary] = []
var _ended: Array[StringName] = []
var _began: Array[float] = []
var _fires: int = 0
var _fire_at: Vector3 = Vector3.INF
var _fire_t: float = -1.0
var _flash_ended: Array[StringName] = []


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	# Heard by nobody (the sounds still play and finish): the run is measured, not listened to.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), true)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "trail_encounters_start", "SAVE_LOCATION_DREAM_INTRO")
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	for i: int in 30:
		await get_tree().process_frame
	level.get_node("DreamIntroController").call("skip_opening")
	for i: int in 30:
		await get_tree().process_frame
	await _run()
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	SaveManager.delete_slot(1)
	print("TRAIL_ENCOUNTERS_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	movement = player.get("movement_controller") as PlayerMovementController
	movement.end_cutscene_camera_control()
	player.set("cutscene_frozen", false)
	var root: Node = level.get_node_or_null("Scenery/TrailEncounters")
	_expect(root != null, "the trail encounters are in the dream intro")
	if root == null:
		return
	follow = root.get_node("FollowSteps") as TrailFollowSteps
	shutter = root.get_node("FarShutter") as TrailFarShutter
	groan = root.get_node("TreeGroan") as TrailTreeGroan
	director = root.get_node("ForestDirector") as ForestDirector
	var animal: TrailAnimalCrossing = root.get_node_or_null("AnimalCrossing") as TrailAnimalCrossing
	var backpack: Node3D = root.get_node_or_null("Backpack") as Node3D
	_expect(follow != null and shutter != null and groan != null and animal != null and director != null, "the four moments and their director are there")
	if follow == null or shutter == null or groan == null or animal == null or director == null:
		return
	var names: Array[String] = []
	for child: Node in root.get_children():
		names.append(String(child.name))
	names.sort()
	var expected: Array[String] = ["AnimalCrossing", "Backpack", "FarShutter", "FollowSteps", "ForestDirector", "LandmarkFernA", "LandmarkFernB", "LandmarkTree", "LandmarkTrunk", "TreeGroan"]
	_expect(names == expected and root.get_node_or_null("BenchCreak") == null, "and nothing else: the backpack and the tree of its photograph, no bench (%s)" % ", ".join(names))
	var bare: bool = true
	for moment: Node in [follow, shutter, groan, animal]:
		if not moment.find_children("*", "CollisionObject3D", true, false).is_empty() or not moment.find_children("*", "GeometryInstance3D", true, false).is_empty():
			bare = false
	_expect(bare, "the moments add no body and nothing to see while they wait")
	var strays: Array[String] = []
	for body: Node in root.find_children("*", "StaticBody3D", true, false):
		if not (backpack != null and backpack.is_ancestor_of(body)) and String(body.name) != "LandmarkTrunk":
			strays.append(String(body.get_path()))
	_expect(strays.is_empty(), "the only bodies are the backpack's and the landmark tree's trunk %s" % str(strays))
	_expect(follow.directed and shutter.directed and groan.directed and animal.directed, "all four are directed (no line and no key of their own)")
	_expect(not follow.is_processing() and not shutter.is_processing() and not groan.is_processing() and not animal.is_processing(), "idle between turns: none of them looks for a line")
	_expect(director.follow_steps == follow and director.far_shutter == shutter and director.tree_groan == groan and director.animal_crossing == animal, "the director plays the scene's own four")
	_expect(not director.groan_enabled, "the groan is off (its recording reads as furniture)")
	movement.footstep.connect(func(_sprint: bool, _strength: float) -> void: _her_steps.append(_now()))
	follow.began.connect(func() -> void: _began.append(_now()))
	follow.step_played.connect(func(at: Vector3, final: bool) -> void: _their_steps.append({"t": _now(), "at": at, "final": final, "her": player.global_position, "heading": _heading()}))
	follow.ended.connect(func(reason: StringName) -> void: _ended.append(reason))
	shutter.fired.connect(func() -> void:
		_fires += 1
		_fire_t = _now()
		_fire_at = player.global_position)
	shutter.ended.connect(func(reason: StringName) -> void: _flash_ended.append(reason))

	await _following_steps()
	await _far_shutter()
	await _persistence()


# ============================================================
# THE FOLLOWING STEPS
# ============================================================

func _following_steps() -> void:
	var bend: ForestDirector.Spot = director.spot("north_first_bend")
	_expect(bend != null and bend.finish - bend.start > 17.0 and bend.finish - bend.start < 20.0, "the North Trail's first bend: about 19 units of trail (%.1f)" % (bend.finish - bend.start))
	_expect(bend.point_at(bend.start).distance_to(Vector2(24.8, -6.7)) < 0.5, "it begins just past the fork, beyond the trailhead's hints: %s" % str(bend.point_at(bend.start)))
	_force("north_first_bend", ForestDirector.FOOTSTEPS)

	# A teleport into the stretch is not a walk into it, nor is walking on from there and stopping.
	await _place(bend, bend.start + 3.0)
	await _walk(bend, 1.5, false)
	await _wait(1.5)
	_expect(follow.state == TrailFollowSteps.State.WAITING and director.outcome(bend.id) == "" and _their_steps.is_empty(), "a teleport into the stretch, a walk on from there and a stop arm nothing (the spot stays open)")

	# Walked in from before it: armed, silent while she walks; she stops: one step behind her, then one more, then nothing.
	await _place(bend, bend.start - 8.0)
	_clear()
	await _walk(bend, 9.0, false)
	_expect(_began.size() == 1 and follow.state == TrailFollowSteps.State.ARMED, "walking into its stretch arms it (%d, state %d)" % [_began.size(), follow.state])
	_expect(_their_steps.is_empty(), "nothing is heard while she walks")
	_expect(director.outcome(bend.id) == "", "nothing is recorded yet: armed is not played")
	var still_at: float = await _stand(4.0)
	_expect(_ended == [&"heard"], "it ended heard: %s" % str(_ended))
	_expect(director.outcome(bend.id) == "played:footsteps", "recorded as played once its first step sounded (%s)" % director.outcome(bend.id))
	_expect(not SaveManager.has_state_value(&"puzzles", TrailFollowSteps.KEY_DONE), "its old key is not written")
	_expect(_their_steps.size() == 2, "two steps (%d)" % _their_steps.size())
	if _their_steps.size() == 2:
		var first: float = float(_their_steps[0]["t"]) - still_at
		var between: float = float(_their_steps[1]["t"]) - float(_their_steps[0]["t"])
		_expect(first > follow.stop_hold - TIME_SLACK and first < follow.stop_hold + follow.stop_hold_jitter + 0.12, "the first %.2f s after she stood still (about 0.8)" % first)
		_expect(between > follow.second_step_delay_min - TIME_SLACK and between < follow.second_step_delay_max + TIME_SLACK, "the second %.2f s after it (a distinct, deliberate step)" % between)
		_expect(not bool(_their_steps[0]["final"]) and bool(_their_steps[1]["final"]), "the second is its last")
		_check_places(_their_steps, "")
		var near_first: float = (_their_steps[0]["at"] as Vector3).distance_to(_their_steps[0]["her"] as Vector3)
		var near_second: float = (_their_steps[1]["at"] as Vector3).distance_to(_their_steps[1]["her"] as Vector3)
		_expect(near_second < near_first, "the second a little nearer (%.2f, then %.2f)" % [near_first, near_second])
	_check_clear_of_her(_their_steps)
	var count: int = _their_steps.size()
	await _wait(2.0)
	_expect(_their_steps.size() == count, "then nothing more")
	_expect(_only_sounds(follow), "nothing is there but sounds (no figure, no light)")
	_expect(follow.get_child_count() == 0 and not follow.is_processing() and not director.is_busy(), "its sounds are gone and it is idle again (%d left)" % follow.get_child_count())

	# Walking into it again and stopping: nothing (once).
	await _place(bend, bend.start - 8.0)
	await _walk(bend, 8.0, false)
	await _wait(1.8)
	_expect(_their_steps.size() == count and _began.size() == 1, "walking into it again and stopping plays nothing: its spot is spent")

	# Walked in at her brisk walk; she walks on right after its first step: that one only.
	_restart_with("north_first_bend", ForestDirector.FOOTSTEPS)
	await _place(bend, bend.start - 8.0)
	_clear()
	await _walk(bend, 5.0, true)
	_expect(follow.state == TrailFollowSteps.State.ARMED, "armed at her brisk walk too")
	await _until(func() -> bool: return not _their_steps.is_empty(), 3.0)
	await _walk(bend, 2.5, false)
	await _wait(0.5)
	_expect(_their_steps.size() == 1, "she walked on after its first step: no second (%d)" % _their_steps.size())
	_expect(_ended == [&"cut_short"], "it ended cut short: %s" % str(_ended))
	_expect(director.outcome(bend.id) == "played:footsteps", "and it is spent")
	_check_places(_their_steps, "from her brisk walk:")
	_check_clear_of_her(_their_steps)

	# Brief stops and a stop with the map open are not stops; off the end of the stretch unheard: let go for good (it does not wait for a stop somewhere else).
	_restart_with("north_first_bend", ForestDirector.FOOTSTEPS)
	await _place(bend, bend.start - 8.0)
	_clear()
	await _walk(bend, 8.0, false)
	await _wait(0.45)
	await _walk(bend, 2.0, false)
	await _wait(0.45)
	await _walk(bend, 2.0, false)
	player.set("modal_ui_open", true)
	await _wait(1.6)
	player.set("modal_ui_open", false)
	_expect(_their_steps.is_empty() and follow.state == TrailFollowSteps.State.ARMED, "brief stops and a stop with the map open play nothing; still armed")
	await _walk(bend, 20.0, false, func() -> bool: return follow.state != TrailFollowSteps.State.ARMED)
	_expect(_their_steps.is_empty(), "nothing heard on the way off the stretch")
	_expect(_ended == [&"passed"] and director.outcome(bend.id) == "passed", "off the end of the stretch unheard: let go for good (%s, %s)" % [str(_ended), director.outcome(bend.id)])
	await _place(bend, bend.start - 8.0)
	await _walk(bend, 9.0, false)
	await _stand(2.0)
	_expect(_began.size() == 1 and _their_steps.is_empty(), "walked into again: nothing (it was let go)")

	# Only the first walk toward A: once anything of A's story is done, walking into the stretch starts nothing, and the spot is kept as it was.
	_restart_with("north_first_bend", ForestDirector.FOOTSTEPS)
	SaveManager.set_state_value(&"puzzles", FigClearingSequence.KEY_WHY_SAID, true)
	_expect(not TrailFollowSteps.first_walk_to_a(), "not once the album at A has been opened")
	await _place(bend, bend.start - 8.0)
	_clear()
	await _walk(bend, 9.0, false)
	_expect(_began.is_empty() and director.outcome(bend.id) == "", "walked into then: nothing, and its spot is left open")
	SaveManager.set_state_value(&"puzzles", FigClearingSequence.KEY_WHY_SAID, false)
	_expect(TrailFollowSteps.first_walk_to_a(), "eligible on the first walk")


## Each step 4 to 6 units from her (on the ground behind her: away from where she looks, on her own trail).
func _check_places(steps: Array[Dictionary], label: String) -> void:
	var bad: int = 0
	var spans: Array[float] = []
	for s: Dictionary in steps:
		var her: Vector3 = s["her"]
		var at: Vector3 = s["at"]
		var away: Vector2 = Vector2(at.x - her.x, at.z - her.z)
		spans.append(away.length())
		var heading: Vector2 = s["heading"]
		if away.length() < 4.0 or away.length() > 6.0 or away.normalized().dot(heading) > -0.5 or absf(follow.project(Vector2(at.x, at.z)).y) > follow.corridor:
			bad += 1
	_expect(bad == 0, "%s each step 4 to 6 units behind her on the trail (%s)" % [label, str(spans)])


## None of its steps within `her_step_clearance` of a step of hers.
func _check_clear_of_her(steps: Array[Dictionary]) -> void:
	var nearest: float = INF
	for s: Dictionary in steps:
		for h: float in _her_steps:
			nearest = minf(nearest, absf(float(s["t"]) - h))
	_expect(nearest >= follow.her_step_clearance - TIME_SLACK, "never with a step of hers (the nearest %.2f s apart)" % nearest)


## Lets go of the keys and stands; returns when she was first still (slower than the follower's `stop_speed`).
func _stand(seconds: float) -> float:
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	var still_at: float = -1.0
	var t: float = 0.0
	while t < seconds:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if still_at < 0.0 and Vector2(player.velocity.x, player.velocity.z).length() < follow.stop_speed:
			still_at = _now()
	return still_at


func _clear() -> void:
	_her_steps.clear()
	_their_steps.clear()
	_ended.clear()
	_began.clear()


# ============================================================
# THE POLAROID BEHIND HER
# ============================================================

func _far_shutter() -> void:
	var rise: ForestDirector.Spot = director.spot("north_tower_rise")
	_expect(rise.point_at(rise.start).distance_to(Vector2(86.7, -65.6)) < 0.3, "its line is at (86.7, -65.6)")
	var source_on: Vector2 = rise.project(Vector2(rise.flash_from.x, rise.flash_from.z))
	_expect(rise.start - source_on.x > 3.5 and rise.start - source_on.x < 5.0 and source_on.y < 1.0, "the camera stands on the trail %.1f units back the way she came (%.2f off its middle)" % [rise.start - source_on.x, source_on.y])
	_expect(rise.flash_from.distance_to(shutter.source) < 0.01 and rise.flash_aim.distance_to(shutter.aim) < 0.01, "the spot's camera and aim are the Polaroid's own, unchanged")
	var before: PackedStringArray = _story_lines()
	var masks_before: Dictionary = _shadow_masks()
	_restart_with("north_tower_rise", ForestDirector.FLASH)

	# State A (the camp not altered): nothing, and the spot is kept.
	await _place(rise, rise.start - 8.0)
	await _walk(rise, 7.5, false)
	_expect(_fires == 0 and director.outcome(rise.id) == "", "nothing before the camp is altered (the spot stays open)")

	SaveManager.set_state_value(&"puzzles", ClearingSites.KEY_CAMP_ALTERED, true)
	await _place(rise, rise.start + 1.0)
	await _wait(1.0)
	_expect(_fires == 0, "a teleport past its line fires nothing")

	await _place(rise, rise.start - 8.0)
	_her_steps.clear()
	var seen: Dictionary = {"flash": false, "proxy": false, "sound": false, "others_masked": true, "proxy_hidden": true, "flash_mask": -1, "flash_shadow": false, "flash_ahead": -2.0, "proxy_off": INF, "sound_off": INF}
	var watch: Callable = func() -> bool:
		var light: SpotLight3D = shutter.get_node_or_null("FlashBehind") as SpotLight3D
		if light != null and not bool(seen["flash"]):
			seen["flash"] = true
			seen["flash_mask"] = light.shadow_caster_mask
			seen["flash_shadow"] = light.shadow_enabled
			var ahead: Vector3 = Vector3(player.global_position.x - light.global_position.x, 0.0, player.global_position.z - light.global_position.z).normalized()
			var points: Vector3 = -light.global_basis.z
			seen["flash_ahead"] = Vector3(points.x, 0.0, points.z).normalized().dot(ahead)
			for node: Node in get_tree().root.find_children("*", "Light3D", true, false):
				var other: Light3D = node as Light3D
				if other != light and other.shadow_enabled and (other.shadow_caster_mask & TrailFarShutter.PROXY_LAYER) != 0:
					seen["others_masked"] = false
		var proxy: Node3D = shutter.get_node_or_null("ShadowProxy") as Node3D
		if proxy != null and not bool(seen["proxy"]):
			seen["proxy"] = true
			var geometry: Array[Node] = proxy.find_children("*", "GeometryInstance3D", true, false)
			if geometry.is_empty():
				seen["proxy_hidden"] = false
			for node: Node in geometry:
				var g: GeometryInstance3D = node as GeometryInstance3D
				if g.layers != TrailFarShutter.PROXY_LAYER or g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
					seen["proxy_hidden"] = false
			seen["proxy_off"] = Vector2(proxy.global_position.x - player.global_position.x, proxy.global_position.z - player.global_position.z).length()
		var sound: AudioStreamPlayer3D = shutter.get_node_or_null("BehindShutter") as AudioStreamPlayer3D
		if sound != null and not bool(seen["sound"]):
			seen["sound"] = true
			seen["sound_off"] = sound.global_position.distance_to(rise.flash_from)
		return false
	await _walk(rise, 8.5, false, watch)
	_expect(_fires == 1, "walking away from B over its line: one shutter (%d)" % _fires)
	_expect(director.outcome(rise.id) == "played:flash", "recorded as played (%s)" % director.outcome(rise.id))
	_expect(not SaveManager.has_state_value(&"puzzles", TrailFarShutter.KEY_DONE), "its old key is not written")
	_expect(bool(seen["flash"]) and bool(seen["flash_shadow"]) and int(seen["flash_mask"]) == TrailFarShutter.PROXY_LAYER, "one flash: a spot that casts shadows from her stand-in's layer only (mask %d)" % int(seen["flash_mask"]))
	_expect(float(seen["flash_ahead"]) > 0.8, "pointed on past her (%.2f)" % float(seen["flash_ahead"]))
	_expect(bool(seen["others_masked"]), "no other light casts her stand-in's shadow during it")
	_expect(bool(seen["proxy"]) and bool(seen["proxy_hidden"]), "her stand-in is drawn for shadows only, on its own layer")
	_expect(float(seen["proxy_off"]) < 0.3, "and stands where she stands (%.2f)" % float(seen["proxy_off"]))
	_expect(bool(seen["sound"]) and float(seen["sound_off"]) < 0.05, "one click, at the camera")
	if _fire_at != Vector3.INF:
		var d: float = Vector2(_fire_at.x - rise.flash_from.x, _fire_at.z - rise.flash_from.z).length()
		_expect(d > 4.0 and d < 6.0, "from %.2f units behind her" % d)
	var nearest: float = INF
	for h: float in _her_steps:
		nearest = minf(nearest, absf(h - _fire_t))
	_expect(nearest > 0.1, "fired between two of her steps (the nearest %.2f s away)" % nearest)
	await _wait(1.2)
	_expect(shutter.get_child_count() == 0, "the flash, her stand-in and the click leave nothing behind (%d left)" % shutter.get_child_count())
	_expect(_flash_ended == [&"fired"] and not shutter.is_processing() and not director.is_busy(), "its turn ended fired, and it is idle again (%s)" % str(_flash_ended))
	var masks_after: Dictionary = _shadow_masks()
	var changed: int = 0
	for id: int in masks_before:
		if masks_after.has(id) and int(masks_after[id]) != int(masks_before[id]):
			changed += 1
	_expect(changed == 0, "every other light's caster mask is given back as it was (%d changed)" % changed)
	await _place(rise, rise.start - 8.0)
	await _walk(rise, 8.0, false)
	_expect(_fires == 1, "walking over it again fires nothing")

	# Nothing of the tower's has changed; only the moments' own records were written.
	var after: PackedStringArray = _story_lines()
	_expect(after == before, "no other story state changed (the tower's included): %s / %s" % [str(before), str(after)])

	# The tower's ground floor begun: not in its story any more.
	SaveManager.set_state_value(&"puzzles", TowerGroundEncounter.KEY_PUSH, 1)
	_expect(not TrailFarShutter.story_allows(), "not once the tower's door has been tried")
	SaveManager.set_state_value(&"puzzles", TowerGroundEncounter.KEY_PUSH, 0)


## Every light's shadow caster mask, by instance id.
func _shadow_masks() -> Dictionary:
	var masks: Dictionary = {}
	for node: Node in get_tree().root.find_children("*", "Light3D", true, false):
		masks[node.get_instance_id()] = (node as Light3D).shadow_caster_mask
	return masks


# ============================================================
# SAVE AND LOAD
# ============================================================

func _persistence() -> void:
	var seed_before: int = director.plan_seed()
	_expect(SaveManager.save_active_game() == OK, "the game saves")
	SaveManager.load_slot(1)
	await _wait(0.2)
	_expect(director.plan_seed() == seed_before and director.outcome("north_tower_rise") == "played:flash", "after a load: the same seed (%d) and what became of the spots" % director.plan_seed())
	for key: StringName in [TrailFollowSteps.KEY_DONE, TrailFarShutter.KEY_DONE]:
		_expect(not SaveManager.has_state_value(&"puzzles", key), "%s is never written by the directed moments" % key)
	var again: Node3D = (load(ENCOUNTERS) as PackedScene).instantiate() as Node3D
	again.name = "TrailEncountersReloaded"
	level.get_node("Scenery").add_child(again)
	await _wait(0.3)
	for node_name: String in ["FollowSteps", "FarShutter", "TreeGroan", "AnimalCrossing"]:
		_expect(not again.get_node(node_name).is_processing(), "after a load, %s waits for nothing" % node_name)
	var other: ForestDirector = again.get_node("ForestDirector") as ForestDirector
	_expect(other.plan_seed() == seed_before and other.outcome("north_tower_rise") == "played:flash", "a director made after the load reads the same record")
	again.queue_free()


# ============================================================
# HELPERS
# ============================================================

## The spot's segment gets that spot and that moment (the seed's own draw set aside).
func _force(spot_id: String, kind: String) -> void:
	_expect(director.force(spot_id, kind), "forced: %s at %s" % [kind, spot_id])


## A fresh record from the run's seed (every spot open, nothing counted), then the spot forced.
func _restart_with(spot_id: String, kind: String) -> void:
	director.restart(SEED)
	_force(spot_id, kind)


## Puts her on the spot's route `arc` metres along it, facing on along it, and waits out the director's settling after a move.
func _place(spot: ForestDirector.Spot, arc: float) -> void:
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	var p: Vector2 = spot.point_at(arc)
	var ahead: Vector2 = spot.point_at(arc + 1.0)
	player.global_position = Vector3(p.x, follow.ground_at(p, player.global_position.y) + 0.9, p.y)
	player.velocity = Vector3.ZERO
	_face(ahead - p)
	await _wait(director.settle_seconds + 0.3)


## Walks on along the spot's route (the view kept on it).
func _walk(spot: ForestDirector.Spot, seconds: float, sprint: bool, until: Callable = Callable()) -> void:
	Input.action_press(&"up")
	if sprint:
		Input.action_press(&"sprint")
	var t: float = 0.0
	while t < seconds:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var here: Vector2 = Vector2(player.global_position.x, player.global_position.z)
		_face(spot.point_at(spot.project(here).x + 2.5) - here)
		if until.is_valid() and bool(until.call()):
			break
	Input.action_release(&"up")
	Input.action_release(&"sprint")


## Stands (the keys let go) until `condition` holds or `seconds` have gone by.
func _until(condition: Callable, seconds: float) -> void:
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	var t: float = 0.0
	while t < seconds and not bool(condition.call()):
		await get_tree().process_frame
		t += get_process_delta_time()


func _face(direction: Vector2) -> void:
	if direction.length_squared() < 0.0001:
		return
	var phi: float = atan2(-direction.x, -direction.y)
	movement.look_yaw = -rad_to_deg(phi - player.global_rotation.y)
	movement.look_pitch = 0.0


func _heading() -> Vector2:
	var forward: Vector3 = -movement.camera.global_basis.z
	return Vector2(forward.x, forward.z).normalized()


func _only_sounds(e: Node, allowed: Array[String] = []) -> bool:
	for child: Node in e.get_children():
		if not (child is AudioStreamPlayer3D) and not allowed.has(String(child.name)):
			return false
	return true


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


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
		push_error("TRAIL_ENCOUNTERS_SMOKE_TEST: " + message)
		print("  FAILED: ", message)


## The story state (every section), one "section/key=value" line each, sorted, without the keys this test writes itself (and the director's own record).
func _story_lines() -> PackedStringArray:
	var own: Array[String] = [String(ForestDirector.KEY_STATE), String(ClearingSites.KEY_CAMP_ALTERED), String(FigClearingSequence.KEY_WHY_SAID)]
	var lines: PackedStringArray = PackedStringArray()
	for section: StringName in [&"puzzles", &"collectibles"]:
		var values: Dictionary = SaveManager.get_state_section(section)
		for key: Variant in values.keys():
			if not own.has(str(key)):
				lines.append("%s/%s=%s" % [section, str(key), str(values[key])])
	lines.sort()
	return lines
