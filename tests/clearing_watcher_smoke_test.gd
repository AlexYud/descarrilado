extends Node

## Someone among the trees while Juliana sits at the altered camp (`ClearingWatcher`), in the real dream intro, seated for real on the log (`CampWaiting`):
##   - at site A (state A) there is no figure, however long she sits;
##   - at the altered camp at B (an old `fig_camp_watcher_done` in the save changes nothing) nothing is added to the camp (no tree of its own: it stands behind the camp's fig, `FIG_AT`, which is
##     where the scene's FigTree is); sitting makes the figure (hidden), behind the fig, clear of the tent and the clothesline; what shows of it is in her view at rest, beside the fig; it appears only
##     after the delay, never while she looks its way (it waits: so not while she watches the fire), and when she has looked well to the right, at the frame it appears every part of it is
##     past the frame's edges by the margin (the frame's width read from the window: an ultrawide window sees it where a 16:9 one does not); until the beam finds it, it holds still;
##   - (the log at the altered camp is offered until it has been seen: then its wait is saved, `fig_camp_b_sat_done`, and it offers nothing more)
##   - appearing is not being seen: never looked at, it is freed when she stands and comes again the next time she sits; looked at in the dark is not seen (it holds still); the beam swept across
##     it is not seen (it holds still); standing up looking at it in the dark frees it at once; the beam held on it for `recognize_seconds`: seen and saved, and it withdraws behind the fig (one eased
##     motion of `retreat_seconds`, no jump, the trunk keeping what it hid, all of it behind the trunk at the end, the fig unmoved), is freed and never comes again (also after a save and a reload);
##     the beam put on it as she stands up: it withdraws during her rise; the camp turning back (revert) frees it at once; the fire, the lantern and the recorder are as they were.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_clearing_watcher_smoke"
const SPEED: float = 3.0
## How far to the right (degrees from the fire) she looks for it to come: the fig, and it, are then out of the frame.
const LOOK_AWAY: float = 62.0

var test_failed: bool = false
var level: Node = null
var player: CharacterBody3D = null
var clearing: FigClearingSequence = null
var props: FigClearingProps = null
var waiting: CampWaiting = null
var watcher: ClearingWatcher = null
var sites: ClearingSites = null
var movement: PlayerMovementController = null
var light: SpotLight3D = null
## Its footsteps (every `WatcherStep` that enters the tree) and its appearances (each figure seen visible once), all through the run.
var steps: Array[Dictionary] = []
var appearances: int = 0
var appeared_seated: Array[float] = []
var _shown_id: int = 0


func _ready() -> void:
	GameSettings.set_text_locale("en", false)
	GameSettings.set_tutorial_hints(false, false)
	SaveManager.save_directory = TEST_SAVE_DIRECTORY
	await _run()
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	print("CLEARING_WATCHER_SMOKE_TEST: ", "FAILED" if test_failed else "PASSED")
	get_tree().quit(1 if test_failed else 0)


func _run() -> void:
	get_tree().node_added.connect(_on_node_added)
	get_tree().process_frame.connect(_count_appearance)
	# ---- State A: the camp at site A. No figure.
	await _load({&"fig_departure_done": true})
	_check(sites.camp_site != &"b", "state A has the camp at site A (got %s)" % sites.camp_site)
	_check(watcher != null, "the camp has its ClearingWatcher")
	if watcher == null:
		return
	_check(is_equal_approx(watcher.delay_seconds, 3.0), "it may appear 3 s after she is fully seated (delay %.1f s)" % watcher.delay_seconds)
	_check(level.find_children("WatcherTree", "", true, false).is_empty(), "no tree of the watcher's anywhere")
	_check(not watcher.is_eligible(), "the camp at A is not eligible")
	await _sit()
	_check(waiting.phase == CampWaiting.Phase.SEATED, "she sits at A")
	await _seconds(watcher.delay_seconds + 2.0)
	_check(watcher.figure == null and not watcher.is_shown(), "no figure at A after %.0f s seated" % (watcher.delay_seconds + 2.0))
	await _stand()

	# ---- State B: the altered camp at site B, in a game saved by the earlier build (which marked the watcher done as soon as it appeared, seen or not: that key is not read).
	await _load({&"fig_departure_done": true, &"fig_camp_altered": true, &"js_lockbox_open": true, &"fig_camp_watcher_done": true})
	_check(sites.camp_site == &"b", "the altered state has the camp at site B")
	var altered: AlteredClearing = props.get_node("AlteredClearing") as AlteredClearing
	_check(altered.is_applied, "the altered camp is applied")
	_check(level.find_children("WatcherTree", "", true, false).is_empty() and watcher.find_children("*", "MultiMeshInstance3D", true, false).is_empty() and watcher.find_children("*", "CollisionObject3D", true, false).is_empty(), "nothing is added to the camp at B: no tree, no collider of its own")
	var fig: Node3D = _fig()
	var fig_expected: Vector3 = sites.site_frame(&"b") * Vector3(ClearingWatcher.FIG_AT.x, 0.0, ClearingWatcher.FIG_AT.y)
	_check(Vector2(fig.global_position.x - fig_expected.x, fig.global_position.z - fig_expected.z).length() < 0.01, "FIG_AT is where the camp's fig stands at B (%s)" % str(fig.global_position))
	var feet_flat: Vector2 = ClearingWatcher.feet_at()
	var feet_world: Vector3 = sites.site_frame(&"b") * Vector3(feet_flat.x, 0.0, feet_flat.y)
	var nearest: float = INF
	for line_tree: Node in props.get_node("Clothesline").get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Tree")):
		var lt: Vector3 = (line_tree as Node3D).global_position
		nearest = minf(nearest, Vector2(feet_world.x - lt.x, feet_world.z - lt.z).length())
	_check(nearest > 4.0, "its feet are well clear of the clothesline's trees (%.2f m from the nearer)" % nearest)
	var tent_clear: float = INF
	var tents: Array[Node] = []
	for tent_name: String in ["Tent", "Tent2"]:
		var tent_root: Node = clearing.get_node_or_null("Scenery/" + tent_name)
		if tent_root != null:
			tents.append_array(tent_root.find_children("*", "MeshInstance3D", true, false))
	for tent: Node in tents:
		if not (tent as MeshInstance3D).is_visible_in_tree():
			continue
		var box: AABB = (tent as MeshInstance3D).global_transform * (tent as MeshInstance3D).get_aabb()
		var flat_feet: Vector3 = Vector3(feet_world.x, box.get_center().y, feet_world.z)
		tent_clear = minf(tent_clear, flat_feet.distance_to(flat_feet.clamp(box.position, box.end)))
	_check(tent_clear > 3.0 and tent_clear < INF, "and of the tent (%.2f m from its nearest box)" % tent_clear)
	_check(watcher.is_eligible(), "the altered camp at B is eligible (an old fig_camp_watcher_done does not stop it)")
	var fire_before: float = clearing.fire.baseline
	var lantern_before: float = props.lantern_level
	var recorder_before: bool = clearing.recorder.visible if clearing.recorder != null else false

	# ---- First sit: it appears while she watches the fire, she never looks its way, she stands up: gone, not seen, nothing saved.
	await _sit()
	_check(waiting.phase == CampWaiting.Phase.SEATED, "she sits at B")
	_check(watcher.figure != null and not watcher.figure.visible, "sitting makes the figure, hidden")
	if watcher.figure == null:
		return
	_check(watcher.figure.fogged, "the figure takes the fog")
	var face: float = waiting._face_yaw
	var rest_pitch: float = movement.look_pitch
	var shown_yaw: float = rad_to_deg(atan2(watcher.shown_point.x - _eye().x, -(watcher.shown_point.z - _eye().z)))
	var bearing: float = wrapf(shown_yaw - face, -180.0, 180.0)
	_check(bearing < -10.0 and bearing > -35.0, "what shows of it is %.1f degrees left of the fire: in her view at rest, beside the fig" % -bearing)
	# Looking its way: it waits.
	_look_at(watcher.shown_point)
	await _seconds(watcher.delay_seconds + 3.0)
	_check(not watcher.out_of_view(0.0), "looking its way, it would be in the frame")
	_check(not watcher.figure.visible, "it does not appear while she looks its way (after %.0f s)" % (watcher.delay_seconds + 3.0))

	# The frame's width is the window's: 60 degrees to the side is outside a 16:9 frame and inside a 21:9 one (turned from it toward the fire).
	var size_before: Vector2i = get_tree().root.size
	var side_yaw: float = shown_yaw - 60.0 * signf(bearing)
	movement.look_yaw = side_yaw
	movement.look_pitch = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	if absf(wrapf(movement.look_yaw - side_yaw, -180.0, 180.0)) < 0.5:
		get_tree().root.size = Vector2i(1920, 1080)
		await get_tree().process_frame
		var out_16_9: bool = watcher.out_of_view(0.0)
		get_tree().root.size = Vector2i(2560, 1080)
		await get_tree().process_frame
		var out_21_9: bool = watcher.out_of_view(0.0)
		_check(out_16_9 and not out_21_9, "60 degrees off: out of a 16:9 frame (%s), in a 21:9 one (%s)" % [out_16_9, not out_21_9])
		get_tree().root.size = size_before
		await get_tree().process_frame
	else:
		print("  (the 16:9 / 21:9 check skipped: the view was held at %.1f)" % movement.look_yaw)

	# Watching the fire, it does not come (it would be in the frame).
	movement.look_yaw = face
	movement.look_pitch = rest_pitch
	await _seconds(2.0)
	_check(not watcher.figure.visible, "watching the fire, it does not appear (it would be in the frame)")
	# Looking well to the right: it appears, and at that frame every part of it is past the frame's edges by the margin.
	movement.look_yaw = face + LOOK_AWAY
	var appeared: bool = false
	var clear_when_appeared: bool = false
	for i: int in 600:
		await get_tree().process_frame
		if watcher.figure != null and watcher.figure.visible:
			appeared = true
			clear_when_appeared = watcher.out_of_view(watcher.view_margin_degrees)
			break
	_check(appeared, "it appears while she looks away to the right (%.0f degrees)" % LOOK_AWAY)
	_check(clear_when_appeared, "at the frame it appears, all of it is %.0f degrees past the frame's edges" % watcher.view_margin_degrees)
	_check(not ClearingWatcher.is_seen(), "appearing is not being seen: nothing saved")
	if not appeared:
		return
	for i: int in 10:
		await get_tree().process_frame
	_check(steps.size() == 1, "as it appears, one footstep (%d)" % steps.size())
	if steps.size() >= 1:
		var step: Dictionary = steps[0]
		_check(String(step["path"]) == ClearingWatcher.STEP_SOUND and PlayerAudioController.FOREST_STEPS.has(String(step["path"])), "one of her own forest steps (%s)" % String(step["path"]).get_file())
		_check((step["at"] as Vector3).distance_to(step["feet"] as Vector3) < 0.15 and bool(step["playing"]), "played at its feet, where it stands (%.2f m off)" % (step["at"] as Vector3).distance_to(step["feet"] as Vector3))
		_check(int(step["model"]) == AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE and float(step["db"]) <= 4.0 and float(step["unit"]) <= 5.0 and is_zero_approx(float(step["filter"])) and float(step["far"]) > 6.5, "in 3D, falling off with the distance, no distance low-pass (its crunch kept), never louder than her own step where she sits (%.0f dB at %.1f m; she is %.1f m away)" % [float(step["db"]), float(step["unit"]), float(step["far"])])
		_check(absf(wrapf(movement.look_yaw - float(step["yaw"]), -180.0, 180.0)) < 0.01 and absf(movement.look_pitch - float(step["pitch"])) < 0.01, "and her view is not turned by it")
	_check(appeared_seated.size() == 1 and appeared_seated[0] >= watcher.delay_seconds, "it appeared %.1f s after she was fully seated (not before the delay)" % (appeared_seated[0] if not appeared_seated.is_empty() else -1.0))
	# Turned back to the fire: there it is, beside the fig.
	movement.look_yaw = face
	await _seconds(0.5)
	_check(not watcher.out_of_view(0.0) and watcher._in_view_middle(), "turned back to the fire, it is in the middle part of her view")
	var placed: Transform3D = watcher.figure.global_transform
	var spine: Quaternion = _spine_pose()
	await _seconds(2.0)
	_check(_holds_still(placed, spine), "unseen, it holds still")
	_check(steps.size() == 1, "standing there, it makes no other sound (%d step)" % steps.size())
	var distance: float = watcher.shown_point.distance_to(_eye())
	_check(distance > 7.5 and distance < 10.0, "what shows of it is 7.5 to 10 m from her eyes, behind the fig (%.2f)" % distance)
	movement.look_yaw = face + LOOK_AWAY
	await _seconds(0.5)
	waiting.stand_up()
	var frames: int = 0
	while watcher.figure != null and frames < 10:
		await get_tree().process_frame
		frames += 1
	_check(watcher.figure == null, "standing up looking away: freed in %d frame(s)" % frames)
	_check(steps.size() == 1, "and standing up makes it step no more (%d)" % steps.size())
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 6.0)
	_check(not ClearingWatcher.is_seen() and watcher.is_eligible(), "never looked at: not saved, still to come")

	# ---- Second sit: it comes again. In the dark, looked at: nothing. The beam swept across it: nothing. Standing up looking at it in the dark: gone at once.
	await _sit_until_shown()
	_check(watcher.is_shown(), "not seen the first time: it appears again")
	placed = watcher.figure.global_transform
	spine = _spine_pose()
	light.call("turn_off")
	_look_at(watcher.shown_point)
	var wanted_yaw: float = movement.look_yaw
	await _seconds(1.5)
	_check(absf(wrapf(movement.look_yaw - wanted_yaw, -180.0, 180.0)) < 0.5, "the seat lets her look straight at it (yaw %.1f, wanted %.1f)" % [movement.look_yaw, wanted_yaw])
	_check(not watcher.is_lit() and not ClearingWatcher.is_seen() and watcher.state == ClearingWatcher.State.SHOWN, "looked at in the dark: not lit, not seen")
	_check(_holds_still(placed, spine), "with the flashlight off it holds still")

	# The beam swept across it (up to down through it, as a hand passes a torch over the trees: about 0.1 s on it).
	var held_pitch: float = movement.look_pitch
	movement.look_pitch = held_pitch - 25.0
	light.call("turn_on")
	await _seconds(1.0)
	_check(not watcher.is_illuminated() and watcher.seen_clock == 0.0, "the beam above it: not on it")
	var on_it: float = 0.0
	var longest: float = 0.0
	var sweep: float = 0.0
	while sweep < 50.0:
		await get_tree().process_frame
		var step: float = 200.0 * get_process_delta_time()
		sweep += step
		movement.look_pitch = held_pitch - 25.0 + minf(sweep, 50.0)
		on_it = on_it + get_process_delta_time() if watcher.is_illuminated() else 0.0
		longest = maxf(longest, on_it)
	for i: int in 30:
		await get_tree().process_frame
		on_it = on_it + get_process_delta_time() if watcher.is_illuminated() else 0.0
		longest = maxf(longest, on_it)
	_check(longest > 0.0 and longest < watcher.recognize_seconds, "the beam swept across it was on it %.2f s (less than %.1f)" % [longest, watcher.recognize_seconds])
	_check(not ClearingWatcher.is_seen() and watcher.state == ClearingWatcher.State.SHOWN and _holds_still(placed, spine), "a beam passing over it is not enough: not seen, it holds still")

	# Standing up looking at it in the dark: gone at once, not seen.
	light.call("turn_off")
	_look_at(watcher.shown_point)
	await _seconds(0.5)
	waiting.stand_up()
	frames = 0
	while watcher.figure != null and frames < 10:
		await get_tree().process_frame
		frames += 1
	_check(watcher.figure == null and not ClearingWatcher.is_seen(), "standing up looking at it in the dark: freed in %d frame(s), not seen" % frames)
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 6.0)

	# ---- Third sit: the beam held on it. Seen (saved) after recognize_seconds, and it withdraws behind the fig.
	await _sit_until_shown()
	_check(watcher.is_shown(), "it appears a third time")
	var tree_before: Transform3D = _fig().global_transform
	_look_at(watcher.shown_point)
	light.call("turn_on")
	var found_at: float = -1.0
	var clock: float = 0.0
	for i: int in 240:
		await get_tree().process_frame
		clock += get_process_delta_time()
		if found_at < 0.0 and watcher.is_illuminated():
			found_at = clock
		if watcher.state == ClearingWatcher.State.RETREATING:
			break
	var recognized_in: float = clock - found_at
	_check(watcher.state == ClearingWatcher.State.RETREATING and found_at >= 0.0, "the beam held on it: it withdraws")
	_check(recognized_in > watcher.recognize_seconds - 0.05 and recognized_in < watcher.recognize_seconds + 0.1, "after %.2f s in the beam (%.1f)" % [recognized_in, watcher.recognize_seconds])
	_check(ClearingWatcher.is_seen(), "seen: saved the moment it goes")
	await _watch_retreat(tree_before)
	_check(is_equal_approx(clearing.fire.baseline, fire_before), "the fire burns as it did (baseline %.2f)" % clearing.fire.baseline)
	_check(is_equal_approx(props.lantern_level, lantern_before), "the lantern burns as it did (level %.2f)" % props.lantern_level)
	_check(clearing.recorder == null or clearing.recorder.visible == recorder_before, "the recorder is as it was")
	await _stand()

	# ---- Seen: the altered camp's wait has been had (saved), the log offers nothing more there, and even sat on it never comes back; so after a save and a reload too.
	_check(bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_b_sat_done", false)) and not waiting.sit_interactable.can_interact(player), "seen, she stood up: the altered camp's wait is saved (fig_camp_b_sat_done) and the log offers nothing more")
	await _reload()
	_check(ClearingWatcher.is_seen() and bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_b_sat_done", false)) and not watcher.is_eligible(), "saved and loaded: still seen, the wait still had")
	_check(not waiting.sit_interactable.can_interact(player), "and the log still offers nothing")
	SaveManager.set_state_value(&"puzzles", &"fig_camp_b_sat_done", false)
	await _sit()
	await _seconds(watcher.delay_seconds + 3.0)
	_check(waiting.phase == CampWaiting.Phase.SEATED and watcher.figure == null, "(sat there all the same) after it was seen: nothing")
	await _stand()

	# ---- The beam put on it as she stands up (the seen flag reset, as a new playthrough would have it): it withdraws during her rise.
	SaveManager.set_state_value(&"puzzles", ClearingWatcher.KEY_SEEN, false)
	SaveManager.set_state_value(&"puzzles", &"fig_camp_b_sat_done", false)
	await _sit_until_shown()
	_check(watcher.is_shown(), "a new playthrough: it appears again")
	tree_before = _fig().global_transform
	# (Turned to it in the dark first, so that the beam has come round with her view when it comes on.)
	light.call("turn_off")
	_look_at(watcher.shown_point)
	await _seconds(1.0)
	light.call("turn_on")
	waiting.stand_up()
	await get_tree().process_frame
	_check(watcher.state == ClearingWatcher.State.LEAVING, "she starts to stand up with the beam coming onto it: it stays")
	for i: int in 240:
		await get_tree().process_frame
		if watcher.state != ClearingWatcher.State.LEAVING:
			break
	_check(watcher.state == ClearingWatcher.State.RETREATING and ClearingWatcher.is_seen(), "the beam held on it as she rises: seen, it withdraws")
	await _watch_retreat(tree_before)
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 6.0)

	# ---- The camp turning back frees it at once.
	SaveManager.set_state_value(&"puzzles", ClearingWatcher.KEY_SEEN, false)
	SaveManager.set_state_value(&"puzzles", &"fig_camp_b_sat_done", false)
	await _sit_until_shown()
	_check(watcher.is_shown(), "once more: it appears again")
	# (The level has been made again since the start (`_reload`): this camp's own AlteredClearing.)
	altered = props.get_node("AlteredClearing") as AlteredClearing
	altered.revert()
	_check(watcher.figure == null, "the camp turning back frees it at once")
	await get_tree().process_frame
	_check(_figures() == 0, "no figure left after the revert")
	print("  info: seated seconds at each appearance: ", appeared_seated)
	var soonest: float = 1e9
	for seated_for: float in appeared_seated:
		soonest = minf(soonest, seated_for)
	_check(soonest >= watcher.delay_seconds and soonest < watcher.delay_seconds + watcher.hidden_for_seconds + 0.6, "looking away from the start, it appears %.2f s after she is fully seated (the delay, then %.1f s out of view)" % [soonest, watcher.hidden_for_seconds])
	_check(appearances >= 4 and steps.size() == appearances, "one step for each time it appeared, never another (%d steps, %d appearances: none while it held still, withdrew, faded, as she stood, or after a reload)" % [steps.size(), appearances])


## Follows a withdrawal frame by frame (at normal speed) to its end: one eased motion of about `retreat_seconds`, no jump between frames, nothing of it that the trunk hid coming out, all of it
## behind the trunk at its last frame, then freed; the fig unmoved.
func _watch_retreat(tree_before: Transform3D) -> void:
	Engine.time_scale = 1.0
	if watcher.figure == null:
		_check(false, "there is a figure to withdraw")
		return
	var skeleton: Skeleton3D = watcher.figure.skeleton
	var bones: Array[int] = []
	for bone_name: String in ClearingWatcher.VIEW_BONES:
		var bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name)
		if bone >= 0:
			bones.append(bone)
	var hidden_at_start: Dictionary = {}
	for bone: int in bones:
		hidden_at_start[bone] = _hidden(_bone_at(bone))
	var head_bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + "Head")
	var head_off_start: float = _beside_trunk(_bone_at(head_bone))
	var took: float = 0.0
	var biggest_step: float = 0.0
	var came_out: Array[String] = []
	var last_points: Dictionary = {}
	var last_head: Vector3 = _bone_at(head_bone)
	var all_hidden_last: bool = false
	while watcher.state == ClearingWatcher.State.RETREATING and watcher.figure != null and took < 3.0:
		await get_tree().process_frame
		took += get_process_delta_time()
		if watcher.figure == null:
			break
		var head: Vector3 = _bone_at(head_bone)
		biggest_step = maxf(biggest_step, head.distance_to(last_head) / maxf(get_process_delta_time(), 0.001))
		last_head = head
		var all_hidden: bool = true
		for bone: int in bones:
			var hidden: bool = _hidden(_bone_at(bone))
			all_hidden = all_hidden and hidden
			if bool(hidden_at_start[bone]) and not hidden and not came_out.has(skeleton.get_bone_name(bone)):
				came_out.append(skeleton.get_bone_name(bone))
		all_hidden_last = all_hidden
	_check(watcher.figure == null and watcher.state == ClearingWatcher.State.IDLE, "then it is freed")
	_check(took > watcher.retreat_seconds - 0.08 and took < watcher.retreat_seconds + 0.1 and took >= 0.7 and took <= 1.05, "it withdrew over %.2f s" % took)
	_check(biggest_step < 3.5, "in one smooth motion, no jump: its head moved at most %.2f m/s (a jump to its end would be tens)" % biggest_step)
	var head_off_end: float = _beside_trunk(last_head)
	_check(head_off_start > 1.0 and head_off_end < 0.8, "its head went in behind the trunk: %.2f m from the trunk's middle as she sees it (its edge is about 1.15 m at head height), then %.2f m" % [head_off_start, head_off_end])
	_check(came_out.is_empty(), "nothing the trunk hid came out (out: %s)" % str(came_out))
	_check(all_hidden_last, "at its last frame all of it was behind the trunk")
	_check(_fig().global_transform.is_equal_approx(tree_before), "the fig did not move")
	await get_tree().process_frame
	_check(_figures() == 0, "no figure left in the camp")


## A `WatcherStep` entering the tree: what it plays, where, how, and her view at that moment.
func _on_node_added(node: Node) -> void:
	if not (node is AudioStreamPlayer3D) or not String(node.name).contains("WatcherStep"):
		return
	var sound: AudioStreamPlayer3D = node as AudioStreamPlayer3D
	await get_tree().process_frame
	if not is_instance_valid(sound):
		return
	var figure: SilhouetteFigure = watcher.figure if watcher != null else null
	var feet: Vector3 = (figure.global_position - figure.global_basis * Vector3(0.0, ClearingWatcher.FEET_UNDER, 0.0)) if figure != null else Vector3.INF
	steps.append({
		"path": sound.stream.resource_path if sound.stream != null else "",
		"at": sound.global_position - Vector3(0.0, 0.05, 0.0),
		"feet": feet,
		"playing": sound.playing,
		"model": sound.attenuation_model,
		"db": sound.volume_db,
		"unit": sound.unit_size,
		"filter": sound.attenuation_filter_db,
		"far": sound.global_position.distance_to(_eye()),
		"yaw": movement.look_yaw,
		"pitch": movement.look_pitch,
	})


## Each figure counted once, the first frame it is seen visible, with how long she had been seated then.
func _count_appearance() -> void:
	if watcher == null or not is_instance_valid(watcher) or watcher.figure == null or not is_instance_valid(watcher.figure) or not watcher.figure.visible:
		return
	if watcher.figure.get_instance_id() == _shown_id:
		return
	_shown_id = watcher.figure.get_instance_id()
	appearances += 1
	appeared_seated.append(waiting.seated_seconds if waiting != null else -1.0)


func _load(flags: Dictionary) -> void:
	Engine.time_scale = 1.0
	SaveManager.delete_slot(1)
	SaveManager.create_new_game(1, DREAM_INTRO, "clearing_watcher_start", "SAVE_LOCATION_DREAM_INTRO")
	for key: StringName in flags:
		SaveManager.set_state_value(&"puzzles", key, flags[key])
	SaveManager.set_state_value(&"collectibles", &"brass_signal_key", true)
	await _instance_level()


## The game saved to its slot and read back, and the level made again from it.
func _reload() -> void:
	Engine.time_scale = 1.0
	_check(SaveManager.save_active_game() == OK, "saved")
	_check(not SaveManager.load_slot(1).is_empty(), "loaded")
	await _instance_level()


func _instance_level() -> void:
	if level != null:
		level.queue_free()
		await get_tree().process_frame
	level = (load(DREAM_INTRO) as PackedScene).instantiate()
	add_child(level)
	for i: int in 6:
		await get_tree().physics_frame
	player = level.get_node("Player") as CharacterBody3D
	var intro: Node = level.get_node_or_null("DreamIntroController")
	if intro != null:
		intro.call("skip_opening")
	player.movement_controller.end_cutscene_camera_control()
	player.set("cutscene_frozen", false)
	movement = player.movement_controller
	light = player.get("flashlight_controller") as SpotLight3D
	light.set("startup_flicker_enabled", false)
	light.call("set_flashlight_input_enabled", true)
	clearing = level.find_child("FigClearing", true, false) as FigClearingSequence
	props = clearing.dressing
	waiting = props.get_node("CampWaiting") as CampWaiting
	waiting.input_grace_seconds = 0.1
	watcher = props.get_node_or_null("ClearingWatcher") as ClearingWatcher
	sites = level.find_child("ClearingSites", true, false) as ClearingSites
	await get_tree().create_timer(1.0).timeout


func _fig() -> Node3D:
	return clearing.get_node("Scenery/FigTree") as Node3D


## Seated for real: she is put by the log on the fire's side and walks onto it (the front route).
func _sit() -> void:
	var seat_top: Vector3 = clearing.to_global(FigClearingProps.seat_top(1, 0.0))
	var fire: Vector3 = clearing.fire.global_position
	var to_fire: Vector3 = Vector3(fire.x - seat_top.x, 0.0, fire.z - seat_top.z).normalized()
	for k: int in 10:
		player.global_position = Vector3(seat_top.x, props.seats[1].global_position.y + 0.9, seat_top.z) + to_fire * 0.62
		player.velocity = Vector3.ZERO
		await get_tree().physics_frame
	waiting._sit(player)
	Engine.time_scale = SPEED
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.SEATED, 25.0)
	Engine.time_scale = 1.0
	await _seconds(0.3)


## Seated, looking well to the right (the flashlight's beam with her view), until it is there; then back to the fire.
func _sit_until_shown() -> void:
	await _sit()
	movement.look_yaw = waiting._face_yaw + LOOK_AWAY
	await get_tree().process_frame
	await _until(func() -> bool: return watcher.is_shown(), watcher.delay_seconds + 6.0)
	movement.look_yaw = waiting._face_yaw
	await get_tree().process_frame


func _stand() -> void:
	if waiting.phase == CampWaiting.Phase.SEATED:
		waiting.stand_up()
	Engine.time_scale = SPEED
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 10.0)
	Engine.time_scale = 1.0


func _eye() -> Vector3:
	return movement.camera.global_position


func _look_at(point: Vector3) -> void:
	var d: Vector3 = point - _eye()
	movement.look_yaw = rad_to_deg(atan2(d.x, -d.z))
	movement.look_pitch = rad_to_deg(atan2(-d.y, Vector2(d.x, d.z).length()))


func _spine_pose() -> Quaternion:
	return watcher.figure.skeleton.get_bone_pose_rotation(watcher.figure.skeleton.find_bone(SilhouetteFigure.PREFIX + "Spine1"))


func _holds_still(placed: Transform3D, spine: Quaternion) -> bool:
	return watcher.figure != null and watcher.figure.global_transform.is_equal_approx(placed) and _spine_pose().is_equal_approx(spine)


func _bone_at(bone: int) -> Vector3:
	var skeleton: Skeleton3D = watcher.figure.skeleton
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


## Whether something solid (the trunk, or the ground) stands between her eyes and `point` (the figure itself has no collider).
func _hidden(point: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_eye(), point)
	query.exclude = [player.get_rid()]
	return not player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## How far `point` is to the side of the trunk's middle as she sees it (metres, at the trunk's distance; flat).
func _beside_trunk(point: Vector3) -> float:
	var eye: Vector3 = _eye()
	var trunk: Vector3 = _fig().global_position
	var to_trunk: Vector2 = Vector2(trunk.x - eye.x, trunk.z - eye.z)
	var to_point: Vector2 = Vector2(point.x - eye.x, point.z - eye.z)
	return absf(to_trunk.angle_to(to_point)) * to_trunk.length()


## Game seconds (sped up).
func _seconds(game_seconds: float) -> void:
	Engine.time_scale = SPEED
	await get_tree().create_timer(game_seconds).timeout
	Engine.time_scale = 1.0


func _until(condition: Callable, game_seconds: float) -> void:
	Engine.time_scale = SPEED
	var t: float = 0.0
	while not bool(condition.call()) and t < game_seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
	Engine.time_scale = 1.0


func _figures() -> int:
	return props.find_children("*", "SilhouetteFigure", true, false).size()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		test_failed = true
		push_error("CLEARING_WATCHER_SMOKE_TEST: " + message)
		print("  FAILED: ", message)
