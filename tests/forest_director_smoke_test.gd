extends Node

## The forest director (`ForestDirector`, in `trail_encounters.tscn`). Its plans: drawn from a seed, the same each time; different seeds give different walks; every plan leaves segments quiet;
## each segment's draw near its chance; the groan drawn only when it is on; the Polaroid only where it has its camera. Its spots: every segment has one; every metre of every stretch clear of
## the fixed scenes; A to B ends before the camp can move; a groan comes from the woods, not a trail. Its record: a new game has one; a save and a load keep the seed, the plan, what became
## of each spot, her walked metres and the clock; an older save's moments are taken over once (their spots spent, counted, the old keys left), and an older save without them spends
## nothing. And on the trails of the real dream intro, walked with the real controls: a teleport into a stretch starts nothing and is not walking; nothing begins while something else has
## her (each of the player's holds, an item in her hands, the cinematic camera) or while a caption is up, and it begins once the caption has gone; a spot reached too soon or too near after a
## moment, or past the game's share, is let go for good, and enough time and walking let it play; walking back over a played spot and up it again plays nothing, nor does a stretch walked
## the wrong way; the groan, switched on for the test, sounds once from its place in the woods and is gone, and switched off it never plays; nothing is left behind; a look at her costs a
## few microseconds. The animal: drawn only for a game with a quiet trail of its spot's, near its chance among those, never on a trail with a moment of its own; its crossings within
## reach of its stretch and clear of the fixed scenes. The backpack: the same for a seed, by the trail near its chance, closing itself only where it is there, near its chance. A save from
## before the animal keeps its seed, its plan and what it had played (the animal at nought). Run it as a scene (it needs a renderer: not `--headless`); it quits by itself with a non-zero
## exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_forest_director_smoke"
const SEED: int = 4242
## A's middle (the camp's switch counts from it).
const A_CENTER: Vector2 = Vector2(14.0, -42.0)

var test_failed: bool = false
var level: Node = null
var player: CharacterBody3D = null
var movement: PlayerMovementController = null
var director: ForestDirector = null
var follow: TrailFollowSteps = null
var shutter: TrailFarShutter = null
var groan: TrailTreeGroan = null

var _armed: int = 0
var _steps: int = 0
var _groans: int = 0
var _captions_were: bool = true


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	_captions_were = GameSettings.get_captions_enabled()
	GameSettings.set_captions_enabled(true, false)
	# Heard by nobody (the sounds still play and finish).
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), true)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	_plans()
	_spots()
	SaveManager.create_new_game(1, DREAM_INTRO, "forest_director_start", "SAVE_LOCATION_DREAM_INTRO")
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
	GameSettings.set_captions_enabled(_captions_were, false)
	SaveManager.delete_slot(1)
	print("FOREST_DIRECTOR_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


# ============================================================
# PLANS AND SPOTS (no scene needed)
# ============================================================

func _plans() -> void:
	var count: int = 500
	var same: bool = true
	var signatures: Dictionary = {}
	var drawn: Dictionary = {}
	var possible: Dictionary = {}
	var fewest_quiet: int = 99
	var most_quiet: int = 0
	var groans_off: int = 0
	var flash_elsewhere: int = 0
	var animal_elsewhere: int = 0
	var animal_on_busy: int = 0
	for seed_value: int in range(1, count + 1):
		var plan: Dictionary = ForestDirector.plan_for(seed_value, false)
		if str(plan) != str(ForestDirector.plan_for(seed_value, false)):
			same = false
		var quiet: int = 0
		var signature: String = ""
		for entry: Array in ForestDirector.SEGMENTS:
			if _can_draw(plan, entry[0]):
				possible[entry[0]] = int(possible.get(entry[0], 0)) + 1
			var step: Dictionary = plan[entry[0]]
			if step.is_empty():
				quiet += 1
				signature += "- "
				continue
			drawn[entry[0]] = int(drawn.get(entry[0], 0)) + 1
			signature += "%s:%s " % [step["spot"], step["kind"]]
			if String(step["kind"]) == ForestDirector.GROAN:
				groans_off += 1
			if String(step["kind"]) == ForestDirector.FLASH and String(step["spot"]) != "north_tower_rise":
				flash_elsewhere += 1
			if (String(step["kind"]) == ForestDirector.ANIMAL) != (String(entry[0]) == "animal"):
				animal_elsewhere += 1
			var quiet_trail: String = String(_spot_data(String(step["spot"])).get("quiet", ""))
			if quiet_trail != "" and not (plan[quiet_trail] as Dictionary).is_empty():
				animal_on_busy += 1
		signatures[signature] = true
		fewest_quiet = mini(fewest_quiet, quiet)
		most_quiet = maxi(most_quiet, quiet)
	_expect(same, "the same seed gives the same plan, every time (%d seeds)" % count)
	_expect(signatures.size() > 150, "different seeds give different walks: %d different plans of %d" % [signatures.size(), count])
	for entry: Array in ForestDirector.SEGMENTS:
		# (A segment whose spots each need a quiet trail draws its chance only in the games that have one.)
		var share: float = float(drawn.get(entry[0], 0)) / maxf(float(possible.get(entry[0], 0)), 1.0)
		_expect(absf(share - float(entry[1])) < 0.07, "%s draws a moment %.0f%% of the time it can (its chance %.0f%%; it can in %d of %d plans)" % [entry[0], share * 100.0,
			float(entry[1]) * 100.0, int(possible.get(entry[0], 0)), count])
	var segments: int = ForestDirector.SEGMENTS.size()
	_expect(fewest_quiet >= 1, "every plan leaves a segment quiet (the fewest quiet: %d of %d)" % [fewest_quiet, segments])
	_expect(most_quiet >= 6, "some leave most of them quiet (the most: %d of %d)" % [most_quiet, segments])
	_expect(groans_off == 0, "with the groan off, no plan draws it")
	_expect(flash_elsewhere == 0, "the Polaroid is only ever drawn where its camera stands (the rise toward the tower)")
	_expect(animal_elsewhere == 0, "the animal is drawn only in its own segment, and only the animal there")
	_expect(animal_on_busy == 0, "never on a trail that has a moment of its own")
	_expect(int(possible.get("animal", 0)) < count and int(possible.get("animal", 0)) > count * 0.5, "a game without a quiet trail for it has no animal (%d of %d have one)" % [int(possible.get("animal", 0)), count])

	# The backpack: its own draws, the same for a seed.
	var games: int = 2000
	var bag_same: bool = true
	var present: int = 0
	var recloses: int = 0
	var recloses_absent: int = 0
	for seed_value: int in range(1, games + 1):
		var bag: Dictionary = ForestDirector.backpack_for(seed_value)
		if str(bag) != str(ForestDirector.backpack_for(seed_value)):
			bag_same = false
		present += 1 if bool(bag["present"]) else 0
		if bool(bag["recloses"]):
			recloses += 1
			recloses_absent += 0 if bool(bag["present"]) else 1
	_expect(bag_same, "the same seed gives the same backpack, every time (%d seeds)" % games)
	_expect(absf(float(present) / games - ForestDirector.BACKPACK_CHANCE) < 0.05, "the backpack is by the trail in %.0f%% of games (its chance %.0f%%)" % [100.0 * present / games,
		ForestDirector.BACKPACK_CHANCE * 100.0])
	_expect(recloses_absent == 0 and absf(float(recloses) / maxf(present, 1) - ForestDirector.BACKPACK_RECLOSE_CHANCE) < 0.06, "it closes itself only where it is there: %.0f%% of those (its chance %.0f%%)"
		% [100.0 * recloses / maxf(present, 1), ForestDirector.BACKPACK_RECLOSE_CHANCE * 100.0])
	var groans_on: int = 0
	for seed_value: int in range(1, count + 1):
		for step: Dictionary in ForestDirector.plan_for(seed_value, true).values():
			if not step.is_empty() and String(step["kind"]) == ForestDirector.GROAN:
				groans_on += 1
	_expect(groans_on > 200, "switched on, the groan is drawn too (%d times in %d plans)" % [groans_on, count])


## Whether the plan leaves the segment a spot it may draw (one without a quiet trail to keep, or whose quiet trail drew nothing).
func _can_draw(plan: Dictionary, segment: String) -> bool:
	for data: Dictionary in ForestDirector.spots_of(segment):
		if not data.has("quiet") or (plan.get(String(data["quiet"]), {}) as Dictionary).is_empty():
			return true
	return false


func _spot_data(spot_id: String) -> Dictionary:
	for data: Dictionary in ForestDirector.SPOTS:
		if String(data["id"]) == spot_id:
			return data
	return {}


func _spots() -> void:
	var routes: Dictionary = {"walk": TrailEncounter.walk_route(0.0, INF)}
	for route_name: String in ForestDirector.ROUTES:
		routes[route_name] = PackedVector2Array(ForestDirector.ROUTES[route_name] as Array)
	for entry: Array in ForestDirector.SEGMENTS:
		_expect(not ForestDirector.spots_of(entry[0]).is_empty(), "%s has a place for a moment" % entry[0])
	for data: Dictionary in ForestDirector.SPOTS:
		var line: PackedVector2Array = routes[String(data["route"])]
		var from: float = float(data["from"])
		var to: float = float(data["to"])
		_expect(to - from >= 8.0, "%s: %.0f m of trail" % [data["id"], to - from])
		var worst: float = INF
		var nearest: String = ""
		var arc: float = from
		while arc <= to + 0.001:
			var p: Vector2 = _point_on(line, arc)
			for scene: Array in ForestDirector.SCENES:
				var margin: float = p.distance_to(scene[1] as Vector2) - float(scene[2])
				if margin < worst:
					worst = margin
					nearest = String(scene[0])
			arc += 0.5
		_expect(worst >= 0.0, "%s: every metre clear of the fixed scenes (the nearest, %s: %.1f m beyond its reach)" % [data["id"], nearest, worst])
		if data.has("groan"):
			var source: Vector2 = data["groan"]
			var off: float = _distance_to(line, source)
			var from_any: float = INF
			for other: PackedVector2Array in routes.values():
				from_any = minf(from_any, _distance_to(other, source))
			_expect(off >= 15.0 and off <= 30.0 and from_any >= 10.0, "%s: a groan would come from %.0f m into the woods (%.0f m from any trail)" % [data["id"], off, from_any])
		if (data["kinds"] as Dictionary).has(ForestDirector.ANIMAL):
			_animal_spot(data, line, from, to)
	var exit: Dictionary = ForestDirector.spots_of("a_b")[0]
	var end_from_a: float = _point_on(routes["walk"], float(exit["to"])).distance_to(A_CENTER)
	_expect(end_from_a < ClearingSites.SWITCH_MIN_FROM_A - 2.0, "A to B's stretch ends %.1f m from A: before the camp can move (%.0f m)" % [end_from_a, ClearingSites.SWITCH_MIN_FROM_A])


## An animal's spot: a trail of its own kept quiet (drawn before it); its crossings within reach of the stretch (a running lead past its end at most), each reaching 0.8 to 4 m into the
## cover either side, and its whole run (out of the near cover, across and on into the far one) clear of the fixed scenes.
func _animal_spot(data: Dictionary, line: PackedVector2Array, from: float, to: float) -> void:
	var id: String = String(data["id"])
	var names: Array[String] = []
	for entry: Array in ForestDirector.SEGMENTS:
		names.append(String(entry[0]))
	var quiet_trail: String = String(data.get("quiet", ""))
	_expect(names.has(quiet_trail) and names.find(quiet_trail) < names.find(String(data["segment"])), "%s keeps the %s trail quiet (a segment drawn before its own)" % [id, quiet_trail])
	var animal: TrailAnimalCrossing = TrailAnimalCrossing.new()
	var depth: float = animal.exit_depth
	var lead: float = animal.lead_run.y
	animal.free()
	var crossings: Array = data.get("cross", [])
	_expect(crossings.size() >= 3, "%s: %d crossings" % [id, crossings.size()])
	for crossing: Vector3 in crossings:
		var reach: bool = crossing.y >= 0.8 and crossing.y <= 4.0 and crossing.z >= 0.8 and crossing.z <= 4.0
		var within: bool = crossing.x >= from and crossing.x <= to + lead
		var middle: Vector2 = _point_on(line, crossing.x)
		var tangent: Vector2 = (_point_on(line, crossing.x + 1.0) - _point_on(line, crossing.x - 1.0)).normalized()
		var right: Vector2 = Vector2(-tangent.y, tangent.x)
		var near: String = ""
		var s: float = -(crossing.z + depth)
		while s <= crossing.y + depth + 0.001:
			var scene: String = ForestDirector.near_scene(middle + right * s)
			if scene != "":
				near = scene
			s += 0.25
		_expect(reach and within and near == "", "%s: the crossing %.0f m along (%.1f m right, %.1f m left) is within reach of its stretch and its run clear of the fixed scenes%s"
			% [id, crossing.x, crossing.y, crossing.z, "" if near == "" else " (it reaches %s)" % near])


func _point_on(line: PackedVector2Array, arc: float) -> Vector2:
	var length: float = 0.0
	for i: int in range(line.size() - 1):
		var span: float = line[i].distance_to(line[i + 1])
		if length + span >= arc:
			return line[i].lerp(line[i + 1], clampf((arc - length) / span, 0.0, 1.0) if span > 0.0 else 0.0)
		length += span
	return line[line.size() - 1]


func _distance_to(line: PackedVector2Array, point: Vector2) -> float:
	var best: float = INF
	for i: int in range(line.size() - 1):
		best = minf(best, point.distance_to(Geometry2D.get_closest_point_to_segment(point, line[i], line[i + 1])))
	return best


# ============================================================
# IN THE DREAM INTRO
# ============================================================

func _run() -> void:
	player = get_tree().get_first_node_in_group(&"player") as CharacterBody3D
	movement = player.get("movement_controller") as PlayerMovementController
	movement.end_cutscene_camera_control()
	player.set("cutscene_frozen", false)
	var root: Node = level.get_node_or_null("Scenery/TrailEncounters")
	director = root.get_node_or_null("ForestDirector") as ForestDirector if root != null else null
	_expect(director != null, "the director is in the dream intro")
	if director == null:
		return
	follow = director.follow_steps
	shutter = director.far_shutter
	groan = director.tree_groan
	follow.began.connect(func() -> void: _armed += 1)
	follow.step_played.connect(func(_at: Vector3, _final: bool) -> void: _steps += 1)
	groan.began.connect(func() -> void: _groans += 1)

	await _record()
	await _old_saves()
	_story_gates()
	await _teleports()
	await _holds_and_captions()
	await _spacing_and_share()
	await _walking_back()
	await _the_groan()
	_cost()
	await _wait(1.5)
	var animal: TrailAnimalCrossing = director.animal_crossing
	_expect(follow.get_child_count() == 0 and shutter.get_child_count() == 0 and groan.get_child_count() == 0 and animal != null and animal.get_child_count() == 0,
		"nothing is left behind (%d, %d, %d, %d)" % [follow.get_child_count(), shutter.get_child_count(), groan.get_child_count(), animal.get_child_count() if animal != null else -1])
	var flashes: int = 0
	for node: Node in get_tree().root.find_children("FlashBehind", "", true, false):
		flashes += 1
	_expect(flashes == 0 and not director.is_busy(), "no flash light anywhere, and the director is idle")


func _record() -> void:
	_expect(SaveManager.has_state_value(&"puzzles", ForestDirector.KEY_STATE), "a new game has the director's record from the start")
	var first_seed: int = director.plan_seed()
	_expect(first_seed >= 0 and str(director.plan) == str(ForestDirector.plan_for(first_seed, false)), "a seed (%d), and the plan is its seed's" % first_seed)
	director.reload()
	_expect(director.plan_seed() == first_seed, "reading the record again draws nothing new")

	director.restart(SEED)
	director.walked_metres = 123.0
	director.clock_seconds = 456.0
	(director.record["spots"] as Dictionary)["shed_trail"] = "passed"
	director._store()
	var plan_before: String = str(director.plan)
	_expect(SaveManager.save_active_game() == OK, "the game saves")
	SaveManager.load_slot(1)
	await _wait(0.2)
	_expect(director.plan_seed() == SEED and str(director.plan) == plan_before, "after a load: the same seed (%d) and the same plan" % director.plan_seed())
	_expect(director.outcome("shed_trail") == "passed", "what became of a spot is kept")
	_expect(absf(director.walked_metres - 123.0) < 0.01 and absf(director.clock_seconds - 456.0) < 0.5, "and her walked metres and the clock (%.1f m, %.1f s)" % [director.walked_metres, director.clock_seconds])


func _old_saves() -> void:
	# An older save: no record, and both of the old moments played.
	SaveManager.set_state_value(&"puzzles", ForestDirector.KEY_STATE, null)
	SaveManager.set_state_value(&"puzzles", TrailFollowSteps.KEY_DONE, true)
	SaveManager.set_state_value(&"puzzles", TrailFarShutter.KEY_DONE, true)
	_expect(SaveManager.save_active_game() == OK, "an older save is written (its two moments played, no record)")
	SaveManager.load_slot(1)
	await _wait(0.2)
	_expect(director.outcome("north_first_bend") == "legacy" and director.outcome("north_tower_rise") == "legacy", "loaded: its following steps and its Polaroid spend their spots")
	var kinds: Dictionary = director.record["kinds"]
	_expect(int(director.record["played"]) == 2 and int(kinds[ForestDirector.FOOTSTEPS]) == 1 and int(kinds[ForestDirector.FLASH]) == 1, "and count as played (%d: %s)" % [int(director.record["played"]), str(kinds)])
	_expect(bool(SaveManager.get_state_value(&"puzzles", TrailFollowSteps.KEY_DONE, false)) and bool(SaveManager.get_state_value(&"puzzles", TrailFarShutter.KEY_DONE, false)), "the old keys are left as they are")
	var segments_open: bool = false
	for open: ForestDirector.Spot in director._open:
		if open.segment == "train_a" or open.segment == "b_tower":
			segments_open = true
	_expect(not segments_open, "Train to A and B to the tower have nothing more")
	var legacy_seed: int = director.plan_seed()
	_expect(SaveManager.save_active_game() == OK, "saved again")
	SaveManager.load_slot(1)
	await _wait(0.2)
	_expect(director.plan_seed() == legacy_seed and int(director.record["played"]) == 2, "loaded again: the same seed, nothing counted twice")

	# An older save without them: nothing spent.
	SaveManager.set_state_value(&"puzzles", ForestDirector.KEY_STATE, null)
	SaveManager.set_state_value(&"puzzles", TrailFollowSteps.KEY_DONE, false)
	SaveManager.set_state_value(&"puzzles", TrailFarShutter.KEY_DONE, false)
	director.reload()
	_expect((director.record["spots"] as Dictionary).is_empty() and int(director.record["played"]) == 0, "an older save without them: nothing spent")

	# A save from before the animal: its record has no count for it.
	director.restart(SEED)
	var older: Dictionary = director.record.duplicate(true)
	(older["kinds"] as Dictionary).erase(ForestDirector.ANIMAL)
	(older["kinds"] as Dictionary)[ForestDirector.FOOTSTEPS] = 1
	(older["spots"] as Dictionary)["house_trail_upper"] = "played:footsteps"
	older["played"] = 1
	var plan_then: String = str(director.plan)
	SaveManager.set_state_value(&"puzzles", ForestDirector.KEY_STATE, older)
	_expect(SaveManager.save_active_game() == OK, "a save from before the animal is written (no count for it)")
	SaveManager.load_slot(1)
	await _wait(0.2)
	var counted: Dictionary = director.record["kinds"]
	_expect(director.plan_seed() == SEED and str(director.plan) == plan_then and director.outcome("house_trail_upper") == "played:footsteps" and int(director.record["played"]) == 1
		and int(counted.get(ForestDirector.ANIMAL, -1)) == 0, "loaded: the same seed and plan, what it had played kept, the animal at nought (%s)" % str(counted))
	_expect(str(director.backpack()) == str(ForestDirector.backpack_for(SEED)), "and its backpack is its seed's (%s)" % str(director.backpack()))


## The story each North Trail spot needs (pure state, no walking): Train to A only on the first walk to A; A to B only leaving A with its photograph read and the tower's key, before the
## camp has moved; the Polaroid only in B before the tower; nothing anywhere once the ending has been reached.
func _story_gates() -> void:
	var bend: ForestDirector.Spot = director.spot("north_first_bend")
	var exit: ForestDirector.Spot = director.spot("north_a_exit")
	var rise: ForestDirector.Spot = director.spot("north_tower_rise")
	var keys: Array = [[&"puzzles", ClearingSites.KEY_DEPARTURE_DONE], [&"collectibles", ClearingSites.KEY_ITEM_ID], [&"puzzles", ClearingSites.KEY_CAMP_ALTERED],
		[&"puzzles", DreamFinale.KEY_DEMO_COMPLETE], [&"puzzles", DreamFinale.KEY_CALL_DONE]]
	var kept: Array = []
	for key: Array in keys:
		kept.append(SaveManager.get_state_value(key[0], key[1], false))
		SaveManager.set_state_value(key[0], key[1], false)
	_expect(director._story_allows(bend, ForestDirector.FOOTSTEPS) and not director._story_allows(exit, ForestDirector.FOOTSTEPS) and not director._story_allows(rise, ForestDirector.FLASH),
		"a new game: Train to A's spot allowed; A to B's not yet; the Polaroid not")
	SaveManager.set_state_value(&"puzzles", ClearingSites.KEY_DEPARTURE_DONE, true)
	_expect(not director._story_allows(exit, ForestDirector.FOOTSTEPS), "Photo 2 read but the tower's key not taken: A to B's still not")
	SaveManager.set_state_value(&"collectibles", ClearingSites.KEY_ITEM_ID, true)
	_expect(director._story_allows(exit, ForestDirector.FOOTSTEPS) and not director._story_allows(bend, ForestDirector.FOOTSTEPS), "both: A to B's allowed (leaving A), Train to A's no longer")
	SaveManager.set_state_value(&"puzzles", ClearingSites.KEY_CAMP_ALTERED, true)
	_expect(not director._story_allows(exit, ForestDirector.FOOTSTEPS) and director._story_allows(rise, ForestDirector.FLASH), "the camp moved to B: A to B's not; the Polaroid allowed")
	var calm_before: bool = not ForestDirector.story_over()
	SaveManager.set_state_value(&"puzzles", DreamFinale.KEY_DEMO_COMPLETE, true)
	_expect(calm_before and ForestDirector.story_over(), "the ending reached: nothing more anywhere")
	for i: int in keys.size():
		SaveManager.set_state_value(keys[i][0], keys[i][1], kept[i])


func _teleports() -> void:
	var upper: ForestDirector.Spot = director.spot("house_trail_upper")
	_restart_with("house_trail_upper", ForestDirector.FOOTSTEPS)
	# Somewhere far off first, then a teleport into the stretch, a walk on from there and a stop.
	await _place(director.spot("north_first_bend"), 30.0)
	var walked: float = director.walked_metres
	var armed: int = _armed
	await _place(upper, upper.start + 3.0)
	await _walk(upper, 2.0)
	await _stand(2.0)
	_expect(_armed == armed and director.outcome(upper.id) == "", "a teleport into a stretch, a walk on and a stop start nothing (the spot stays open)")
	var counted: float = director.walked_metres - walked
	_expect(counted < 5.0, "a teleport of %.0f m is not walking: %.1f m counted for it and the walk after" % [director.spot("north_first_bend").point_at(30.0).distance_to(upper.point_at(upper.start + 3.0)), counted])
	# From before the line to past it without walking across: nothing.
	await _place(upper, upper.start - 8.0)
	await _place(upper, upper.start + 1.0)
	await _stand(1.5)
	_expect(_armed == armed and director.outcome(upper.id) == "", "a teleport across the line starts nothing")


func _holds_and_captions() -> void:
	# Whatever else has her, she is not free (and nothing of the director's starts or counts).
	for flag: String in ["view_locked", "cutscene_frozen", "dialogue_frozen", "modal_ui_open", "movement_held"]:
		player.set(flag, true)
		_expect(not TrailEncounter.player_is_free(player), "%s: not free" % flag)
		player.set(flag, false)
	var inspect: PlayerInspectController = player.get("inspect_controller") as PlayerInspectController
	inspect.state = PlayerInspectController.InspectState.VIEWING
	_expect(not TrailEncounter.player_is_free(player), "an item (or the map) in her hands: not free")
	inspect.state = PlayerInspectController.InspectState.CLOSED
	movement.cutscene_camera_controlled = true
	_expect(not TrailEncounter.player_is_free(player), "a cinematic's camera: not free")
	movement.cutscene_camera_controlled = false
	_expect(TrailEncounter.player_is_free(player), "and free again after each")

	# Walked into the stretch by a scene (a guided walk): nothing starts, not even once it has let her go and she walks on (she has to walk into it herself).
	var upper: ForestDirector.Spot = director.spot("house_trail_upper")
	_restart_with("house_trail_upper", ForestDirector.FOOTSTEPS)
	var armed: int = _armed
	await _place(upper, upper.start - 8.0)
	var to: Vector2 = upper.point_at(upper.start + 3.0)
	var target: Vector3 = Vector3(to.x, player.global_position.y, to.y)
	var guided: bool = movement.begin_guided_walk(target, target + (target - player.global_position).normalized() * 5.0, 1.0, 14.0)
	await _until(func() -> bool: return not movement.is_guided_walking(), 15.0)
	var crossed: bool = upper.project(_here()).x > upper.start
	await _walk(upper, 2.0)
	_expect(guided and crossed and _armed == armed and director.outcome(upper.id) == "", "walked into the stretch by a guided walk: nothing starts, not even once she walks on (guided %s, crossed %s)" % [guided, crossed])

	# A caption on the screen: walking into the stretch starts nothing while it shows; once it has gone (she still in the stretch), the steps are armed.
	_restart_with("house_trail_upper", ForestDirector.FOOTSTEPS)
	await _place(upper, upper.start - 8.0)
	CaptionManager.say("FOREST_DIRECTOR_TEST_LINE", 7.8)
	await _walk(upper, 7.4)
	var shown: bool = CaptionManager.panel.visible
	var in_stretch: bool = upper.project(_here()).x > upper.start
	_expect(shown and in_stretch and _armed == armed and follow.state != TrailFollowSteps.State.ARMED, "a caption up as she walks into the stretch: nothing yet (caption %s, in the stretch %s)" % [shown, in_stretch])
	await _walk(upper, 1.5)
	_expect(not CaptionManager.panel.visible and _armed == armed + 1 and follow.state == TrailFollowSteps.State.ARMED, "the caption gone, she still in the stretch: armed (%d)" % (_armed - armed))
	await _walk(upper, 14.0, func() -> bool: return follow.state != TrailFollowSteps.State.ARMED)
	_expect(director.outcome(upper.id) == "passed", "walked on off the stretch without stopping: let go (%s)" % director.outcome(upper.id))


func _spacing_and_share() -> void:
	var upper: ForestDirector.Spot = director.spot("house_trail_upper")
	var cases: Array = [
		["too_soon", 1, {}, 10.0, 100.0, "a moment 10 s ago (100 m walked since)"],
		["too_near", 1, {}, 100.0, 10.0, "a moment 100 s ago but only 10 m walked since"],
		["cap", 4, {}, -1.0, -1.0, "four moments already"],
		["kind_cap", 2, {ForestDirector.FOOTSTEPS: 2}, -1.0, -1.0, "two of its kind already"],
	]
	for case: Array in cases:
		_restart_with("house_trail_upper", ForestDirector.FOOTSTEPS)
		director.record["played"] = case[1]
		for kind: String in (case[2] as Dictionary):
			(director.record["kinds"] as Dictionary)[kind] = (case[2] as Dictionary)[kind]
		await _place(upper, upper.start - 8.0)
		if float(case[3]) >= 0.0:
			# (Well into a game: the clock and her walking past the times set.)
			director.clock_seconds = maxf(director.clock_seconds, 500.0)
			director.walked_metres = maxf(director.walked_metres, 500.0)
			director.last_moment_seconds = director.clock_seconds - float(case[3])
			director.last_moment_metres = director.walked_metres - float(case[4])
		var armed: int = _armed
		await _walk(upper, 8.5)
		_expect(_armed == armed and director.outcome(upper.id) == "declined:" + String(case[0]), "%s: let go for good (%s; armed %d)" % [case[5], director.outcome(upper.id), _armed - armed])

	# Long enough and far enough since the last: it plays.
	_restart_with("house_trail_upper", ForestDirector.FOOTSTEPS)
	director.record["played"] = 1
	await _place(upper, upper.start - 8.0)
	director.clock_seconds = maxf(director.clock_seconds, 500.0)
	director.walked_metres = maxf(director.walked_metres, 500.0)
	director.last_moment_seconds = director.clock_seconds - 61.0
	director.last_moment_metres = director.walked_metres - 41.0
	var steps: int = _steps
	await _walk(upper, 8.5)
	await _stand(3.0)
	_expect(_steps - steps == 2 and director.outcome(upper.id) == "played:footsteps", "61 s and 41 m after the last moment: it plays (%d steps, %s)" % [_steps - steps, director.outcome(upper.id)])
	_expect(int(director.record["played"]) == 2 and absf(director.last_moment_seconds - director.clock_seconds) < 5.0, "it is counted, and the spacing starts again from it")


func _walking_back() -> void:
	# The last moment played on the house trail's upper stretch: down the trail past it, up it again, a stop: nothing.
	var upper: ForestDirector.Spot = director.spot("house_trail_upper")
	var steps: int = _steps
	var armed: int = _armed
	await _walk(upper, 9.0, Callable(), -1.0)
	await _stand(1.0)
	await _walk(upper, 9.0)
	await _stand(2.5)
	_expect(_steps == steps and _armed == armed and director.outcome(upper.id) == "played:footsteps", "walked back down past it and up it again, stopping: nothing more")

	# A stretch walked the wrong way (toward the trailhead) never starts its moment.
	var lower: ForestDirector.Spot = director.spot("house_trail_lower")
	_restart_with("house_trail_lower", ForestDirector.FOOTSTEPS)
	await _place(lower, lower.finish + 8.0, -1.0)
	await _walk(lower, 12.0, Callable(), -1.0)
	await _stand(2.0)
	_expect(_armed == armed and director.outcome(lower.id) == "", "walked the wrong way through its stretch: nothing")


func _the_groan() -> void:
	var upper: ForestDirector.Spot = director.spot("house_trail_upper")
	director.groan_enabled = true
	_restart_with("house_trail_upper", ForestDirector.GROAN)
	await _place(upper, upper.start - 8.0)
	var heard: int = _groans
	var seen: Dictionary = {}
	await _walk(upper, 8.5, func() -> bool:
		var sound: AudioStreamPlayer3D = groan.get_node_or_null("TreeGroan") as AudioStreamPlayer3D
		if sound != null and seen.is_empty():
			seen.merge({"at": sound.global_position, "her": player.global_position, "pitch": sound.pitch_scale, "bus": String(sound.bus), "volume": sound.volume_db, "unit": sound.unit_size, "cut": sound.attenuation_filter_cutoff_hz, "shelf": sound.attenuation_filter_db})
		return false)
	_expect(_groans - heard == 1 and director.outcome(upper.id) == "played:groan", "switched on and walked into: one groan (%s)" % director.outcome(upper.id))
	if not seen.is_empty():
		var at: Vector3 = seen["at"]
		var her: Vector3 = seen["her"]
		_expect(Vector2(at.x, at.z).distance_to(upper.groan_at) < 0.05, "from its place in the woods (%s)" % str(at))
		_expect(Vector2(at.x - her.x, at.z - her.z).length() > 15.0, "%.0f m from her" % Vector2(at.x - her.x, at.z - her.z).length())
		_expect(float(seen["pitch"]) > 0.76 and float(seen["pitch"]) < 0.84 and String(seen["bus"]) == "Master", "lower than recorded (%.2f), on the master bus" % float(seen["pitch"]))
		_expect(absf(float(seen["cut"]) - groan.filter_cutoff_hz) < 1.0 and absf(float(seen["shelf"]) - groan.filter_db) < 0.1, "dulled by its distance as set (%.0f Hz, %.0f dB)" % [float(seen["cut"]), float(seen["shelf"])])
	await _wait(1.6)
	_expect(groan.get_child_count() == 0 and not groan.playing and not director.is_busy(), "played once and gone")

	director.groan_enabled = false
	var lower: ForestDirector.Spot = director.spot("house_trail_lower")
	_restart_with("house_trail_lower", ForestDirector.GROAN)
	await _place(lower, lower.start - 8.0)
	heard = _groans
	await _walk(lower, 9.0)
	_expect(_groans == heard and director.outcome(lower.id) == "", "switched off, it never plays (the spot left open)")


func _cost() -> void:
	# Every segment's first spot open (with a moment of its own kinds), her on one of the routes: the director's look, timed.
	director.restart(SEED)
	for entry: Array in ForestDirector.SEGMENTS:
		var first: Dictionary = ForestDirector.spots_of(entry[0])[0]
		var kinds: Dictionary = first["kinds"]
		director.force(String(first["id"]), ForestDirector.FOOTSTEPS if kinds.has(ForestDirector.FOOTSTEPS) else String(kinds.keys()[0]))
	var looks: int = 2000
	var started: int = Time.get_ticks_usec()
	for i: int in looks:
		director._look(ForestDirector.POLL_SECONDS)
	var each: float = float(Time.get_ticks_usec() - started) / looks
	_expect(each < 100.0, "one look at her with %d spots open: %.1f us (ten a second: %.3f ms a second)" % [director._open.size(), each, each * 10.0 / 1000.0])
	director.restart(SEED)


# ============================================================
# HELPERS
# ============================================================

func _restart_with(spot_id: String, kind: String) -> void:
	director.restart(SEED)
	_expect(director.force(spot_id, kind), "forced: %s at %s" % [kind, spot_id])


## Puts her on the spot's route `arc` metres along it, facing on along it (`way` -1: back down it), and waits out the director's settling after a move.
func _place(spot: ForestDirector.Spot, arc: float, way: float = 1.0) -> void:
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	var p: Vector2 = spot.point_at(arc)
	player.global_position = Vector3(p.x, follow.ground_at(p, player.global_position.y) + 0.9, p.y)
	player.velocity = Vector3.ZERO
	_face(spot.point_at(arc + way) - p)
	await _wait(director.settle_seconds + 0.3)


## Walks along the spot's route (`way` -1: back down it), the view kept on it.
func _walk(spot: ForestDirector.Spot, seconds: float, until: Callable = Callable(), way: float = 1.0) -> void:
	Input.action_press(&"up")
	var t: float = 0.0
	while t < seconds:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var here: Vector2 = _here()
		_face(spot.point_at(spot.project(here).x + 2.5 * way) - here)
		if until.is_valid() and bool(until.call()):
			break
	Input.action_release(&"up")


func _stand(seconds: float) -> void:
	Input.action_release(&"up")
	Input.action_release(&"sprint")
	await _wait(seconds)


func _until(condition: Callable, seconds: float) -> void:
	var t: float = 0.0
	while t < seconds and not bool(condition.call()):
		await get_tree().process_frame
		t += get_process_delta_time()


func _here() -> Vector2:
	return Vector2(player.global_position.x, player.global_position.z)


func _face(direction: Vector2) -> void:
	if direction.length_squared() < 0.0001:
		return
	var phi: float = atan2(-direction.x, -direction.y)
	movement.look_yaw = -rad_to_deg(phi - player.global_rotation.y)
	movement.look_pitch = 0.0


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
		push_error("FOREST_DIRECTOR_SMOKE_TEST: " + message)
		print("  FAILED: ", message)
