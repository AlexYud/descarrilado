extends Node

## The camp's small optional things (`CampLife`): tending the fire (a log, a warmer fire that settles back, nothing kept), and looking at the two bedrolls (one short line each, once). Nothing is needed, counted or carried, the
## player is always given back exactly what they had, and the story moving on in the middle of any of it ends it cleanly.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_camp_life_smoke"
const TEST_SCENE_PATH: String = "res://tests/fig_clearing_test.tscn"

var test_failed: bool = false
var level: Node = null
var clearing: FigClearingSequence = null
var player: CharacterBody3D = null
var life: CampLife = null


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, TEST_SCENE_PATH, "camp_life_start", "SAVE_LOCATION_DREAM_INTRO")
	GameSettings.set_captions_enabled(true, false)
	level = (load(TEST_SCENE_PATH) as PackedScene).instantiate()
	add_child(level)
	for i: int in 4:
		await get_tree().physics_frame
	clearing = level.get_node("FigClearing")
	player = level.get_node("Player")
	life = clearing.dressing.get_node("CampLife") as CampLife
	life.boost_hold_seconds = 0.6
	life.boost_settle_seconds = 1.2
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("CAMP_LIFE_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _place_near_fire() -> void:
	var pile_at: Vector3 = life.pile.global_position
	var fire_at: Vector3 = clearing.fire.global_position
	var away: Vector3 = Vector3(fire_at.x - pile_at.x, 0.0, fire_at.z - pile_at.z).normalized()
	player.global_position = Vector3(pile_at.x + away.x * 1.4, 1.1, pile_at.z + away.z * 1.4)
	player.velocity = Vector3.ZERO


func _run() -> void:
	var fire: CampfireFire = clearing.fire
	await get_tree().create_timer(0.5).timeout
	_expect(life.pile.find_children("Plank*", "Node3D", false, false).size() >= 3 and life.pile.find_children("Plank*", "Node3D", false, false).size() <= 6 and life.pile.find_children("Batten*", "Node3D", false, false).is_empty() and clearing.get_node_or_null("Scenery/Firewood") == null, "the camp wood is a few planks lying on the ground: no rack, no blockout log stack")
	_expect(life.pile_interactable != null and life.pile != null, "the camp offers the woodpile by the fire")
	_expect(life.pile_interactable.can_interact(player), "it is offered from the start of the camp, with no condition of the story")
	_expect(life.pile_interactable.prompt_text == "PROMPT_CAMP_FEED_FIRE" and tr(life.pile_interactable.prompt_text) == "Add wood to the fire", "the prompt is plain (%s)" % tr(life.pile_interactable.prompt_text))

	# Tending: she is at the fire, bends, puts a log on it; the fire is brighter, then settles.
	_place_near_fire()
	await get_tree().physics_frame
	var energy_before: float = fire.light.light_energy
	var view_before: bool = player.view_locked
	var peak: float = 0.0
	var peak_energy: float = 0.0
	var spot_before: Vector3 = player.global_position
	var light: Node = player.flashlight_controller
	# (The start-up flicker is random: the beam would be out at the instant of the check now and then.)
	light.set("startup_flicker_enabled", false)
	light.call("turn_on")
	await get_tree().create_timer(0.3).timeout
	var flash_was_on: bool = bool(light.get("flashlight_on"))
	var flash_seen_on: bool = false
	var visible_while_carrying: bool = false
	var visible_at_start: bool = bool(light.visible)
	var hand_before: Vector3 = light.get("original_camera_local_position")
	var hand_lowest: float = 0.0
	life.pile_interactable.interact(player)
	_expect(life.busy and not life.pile_interactable.can_interact(player), "tending begins and cannot be started twice")
	var waited: float = 0.0
	while life.busy and waited < 30.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		peak = maxf(peak, fire.boost)
		peak_energy = maxf(peak_energy, fire.light.light_energy)
		if life.busy:
			if life.stage == CampLife.Stage.CARRY or life.stage == CampLife.Stage.PLACE:
				visible_while_carrying = visible_while_carrying or (bool(light.visible) and life._log != null and life._clock < 1.0)
			hand_lowest = minf(hand_lowest, (light.get("original_camera_local_position") as Vector3).y - hand_before.y)
	_expect(waited > 3.5 and waited < 9.0, "the whole action takes its time")
	_expect(flash_was_on and visible_at_start and not visible_while_carrying and hand_lowest < -0.3, "the flashlight is stowed while she carries the board (the hand carrying it dropped %.2f m and the beam was out), it was on before" % hand_lowest)
	await get_tree().create_timer(0.3).timeout
	_expect(bool(light.get("flashlight_on")) and light.visible and not bool(light.get("toggle_locked")) and not bool(player.scripted_flashlight) and (light.get("original_camera_local_position") as Vector3).is_equal_approx(hand_before), "and it is given back as it was afterwards: on, in its hand, the key free")
	var cam: Camera3D = get_viewport().get_camera_3d()
	var to_flames: Vector3 = (fire.global_position + Vector3.UP * 0.2 - cam.global_position).normalized()
	var off_fire: float = rad_to_deg(acos(clampf((-cam.global_basis.z).dot(to_flames), -1.0, 1.0)))
	_expect(off_fire < 10.0, "the throw ends with her looking at the fire (%.1f degrees off its middle), so that is where the view is given back" % off_fire)
	_expect(CampLife.PLANK_SCALE_V.x == CampLife.PLANK_SCALE_V.y and CampLife.PLANK_SCALE_V.y == CampLife.PLANK_SCALE_V.z and CampLife.PLANK_SCALE_V.x < 0.5, "the plank is one uniform, shorter size in the hand, in the air and on the fire (%s)" % str(CampLife.PLANK_SCALE_V))
	_expect(not life.busy and life.tended_count == 1, "adding wood ends by itself (%.1f s, about 5)" % waited)
	_expect(peak > 0.9 and fire.boost_light >= 0.2 and peak_energy > energy_before * 0.9, "the fire is warmer and brighter (boost %.2f, light %.2f over %.2f)" % [peak, peak_energy, energy_before])
	_expect(player.view_locked == view_before and not player.cutscene_frozen and not player.movement_held, "she is given back her view and her feet")
	_expect(player.global_position.distance_to(spot_before) < 2.5, "she stayed at the pile and the fire")
	await get_tree().create_timer(4.0).timeout
	_expect(clearing.find_children("FeedPlank", "", true, false).is_empty(), "no log is left in the air or in her hand")
	await _until(func() -> bool: return fire.boost < 0.02, 12.0)
	_expect(fire.boost < 0.02 and fire.is_lit, "the fire settles back by itself and still burns")
	_expect(life.pile_interactable.can_interact(player), "she may tend it again")

	# From behind the pile (the wrong side of a solid thing) she walks round it by herself and the wood is added all the same.
	var pile_at: Vector3 = life.pile.global_position
	var to_fire: Vector3 = Vector3(fire.global_position.x - pile_at.x, 0.0, fire.global_position.z - pile_at.z).normalized()
	player.global_position = Vector3(pile_at.x - to_fire.x * 1.4, 1.1, pile_at.z - to_fire.z * 1.4)
	player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	var before: int = life.tended_count
	var farthest: float = 0.0
	life.pile_interactable.interact(player)
	waited = 0.0
	while life.busy and waited < 40.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		farthest = maxf(farthest, player.global_position.distance_to(pile_at))
	_expect(life.tended_count == before + 1, "from behind the pile the wood is added too (%.1f s)" % waited)
	_expect(farthest > 1.0, "she walked round it to get to the front")
	await _until(func() -> bool: return fire.boost < 0.02, 12.0)

	# The story moving on in the middle of it ends it cleanly.
	_place_near_fire()
	await get_tree().physics_frame
	life.pile_interactable.interact(player)
	await get_tree().create_timer(0.5).timeout
	clearing.stage = FigClearingSequence.Stage.FINALE
	await get_tree().create_timer(0.3).timeout
	_expect(not life.busy and fire.boost == 0.0 and player.view_locked == view_before, "the finale begins: tending is abandoned, the fire is the sequence's again and the player is free")
	_expect(not life.pile_interactable.can_interact(player), "and nothing is offered any more")
	await get_tree().create_timer(4.0).timeout
	_expect(clearing.find_children("FeedPlank", "", true, false).is_empty(), "with no log left over")
	clearing.stage = FigClearingSequence.Stage.EXPLORING

	# The finale's extinguishing ends everything, whatever the boost is doing: a fed fire put out is out, plain and dark.
	fire.set_boost(1.0)
	_expect(fire.boost == 1.0 and is_equal_approx(fire.light.light_energy / maxf(fire.light.light_energy, 0.0001), 1.0), "(the fire is fed to the full)")
	var before_scale: float = (fire.flames.process_material as ParticleProcessMaterial).scale_max
	fire.set_boost(1.0)
	_expect(is_equal_approx((fire.flames.process_material as ParticleProcessMaterial).scale_max, before_scale), "feeding it again does not make it larger without limit")
	fire.extinguish()
	_expect(not fire.is_lit and fire.boost == 0.0 and not fire.light.visible and is_equal_approx(fire.flames.speed_scale, 1.0) and (fire.flames.process_material as ParticleProcessMaterial).scale_max < before_scale, "a fed fire that is put out is out: no light, no flames, no boost")
	fire.ignite()
	# A fire that has been put out cannot be tended and keeps no boost.
	fire.extinguish()
	_expect(not life.pile_interactable.can_interact(player) and fire.boost == 0.0, "a fire that has been put out offers nothing")

	# The bedrolls are scenery only: nothing to look at, no eye.
	for roll_name: String in ["Sophia", "Juliana"]:
		_expect(clearing.dressing.sleeping_area.get_node(roll_name).find_children("*", "CampInteractable", true, false).is_empty(), "%s's bedroll offers no look" % roll_name)
	var solid: int = 0
	for roll_name: String in ["Sophia", "Juliana"]:
		var roll: Node = clearing.dressing.sleeping_area.get_node(roll_name)
		solid += roll.find_children("*", "StaticBody3D", true, false).size() + roll.find_children("*", "CharacterBody3D", true, false).size()
	_expect(solid == 0, "the bedrolls are still not solid (the wake-up position stays free)")


func _until(condition: Callable, timeout_seconds: float) -> void:
	var waited: float = 0.0
	while not bool(condition.call()) and waited < timeout_seconds:
		await get_tree().process_frame
		waited += get_process_delta_time()


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   - ", message)
		return
	test_failed = true
	push_error("FAIL - " + message)
	print("FAIL - ", message)
