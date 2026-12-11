extends Node

## Someone behind the tent while Juliana sits at the altered camp (`ClearingWatcher`), in the real dream intro, seated for real on the log (`CampWaiting`):
##   - at site A (state A) there is no figure and no step, however long she sits;
##   - at the altered camp at B, in a game saved by the earlier builds (their `fig_camp_watcher_done` AND `fig_camp_watcher_seen` set): it comes all the same; nothing is added to the camp (no tree, no
##     collider of its own); its feet are behind Juliana's tent (`TENT_AT`: where the scene's Tent stands) as she sees it from the log, outside the tent's floor, clear of the clothesline; what shows
##     of it is inside the seated look; the tent never changes (its transform, its meshes);
##   - looking at the tent the whole time, in the dark: 3 s after she is fully seated it comes, ALL of it behind the tent's cloth at that frame (her eyes' lines cast at the tent's own faces: nothing
##     pops into view), with one step at its feet (her own forest step, 3D, no distance low-pass, loud enough to carry; her view not turned); a beat, then it leans out in one eased motion, no jump,
##     nothing but the head, the neck and the near shoulder ever coming out past the cloth, the head out at the end; it holds still, silent; in the dark it is black (no rim); the beam held on it for
##     `recognize_seconds`: its edge catches the light (the rim), it is seen (this sitting; the record saved) and it withdraws behind the tent (`retreat_seconds`, eased, nothing hidden coming out, all
##     of it behind the cloth at its last frame), freed; she stands: the altered camp's wait is had (saved) and the log offers nothing more, also after a save and a reload;
##   - the wait reopened (as a new evening would have it), the seen record still in the save: looking away the whole time, it comes all the same at 3 s, with its step, and leans out unseen (all of it
##     out of her view meanwhile); turned back, its head shows past the tent; standing up looking away frees it at once; not seen in that sitting, the wait is not had and the log is offered again;
##   - sitting again, it comes again (one for each sitting), at the edge of the frame as she watches the fire; standing up as it leans out (out of the beam) frees it at once; the camp turning back
##     (revert) frees it at once; never two at once; one step for each time it came; the fire, the lantern and the recorder as they were.
## Run it as a scene; it quits by itself with a non-zero exit code on failure.

const DREAM_INTRO: String = "res://scenes/cinematics/dream_intro.tscn"
const TEST_SAVE_DIRECTORY: String = "res://.godot/codex_clearing_watcher_smoke"
const SPEED: float = 3.0
## How far to the right (degrees from the fire) she looks away: the tent, and it, are then well out of the frame.
const LOOK_AWAY: float = 60.0
## The test's own copy of the tent's cloth (its meshes' faces) for her eyes' lines, on a layer of its own only while the test casts them (the tent's collider is a box round the dome, wider than the cloth at head height).
const CLOTH_LAYER: int = 1 << 19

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
var cloth: StaticBody3D = null
## Its footsteps (every `WatcherStep` that enters the tree), its comings (each figure the first frame it is visible: how long she had been seated, and whether all of it was behind the cloth then),
## and the most figures ever in the camp at once, all through the run.
var steps: Array[Dictionary] = []
var appearances: int = 0
var appeared_seated: Array[float] = []
var concealed_on_arrival: Array[bool] = []
var most_figures: int = 0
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
	get_tree().process_frame.connect(_on_frame)
	# ---- State A: the camp at site A. No figure.
	await _load({&"fig_departure_done": true})
	_check(sites.camp_site != &"b", "state A has the camp at site A (got %s)" % sites.camp_site)
	_check(watcher != null, "the camp has its ClearingWatcher")
	if watcher == null:
		return
	_check(is_equal_approx(watcher.delay_seconds, 3.0), "it comes 3 s after she is fully seated (delay %.1f s)" % watcher.delay_seconds)
	_check(not watcher.is_eligible(), "the camp at A is not eligible")
	await _sit()
	_check(waiting.phase == CampWaiting.Phase.SEATED, "she sits at A")
	await _seconds(watcher.delay_seconds + 2.0)
	_check(watcher.figure == null and not watcher.is_shown() and steps.is_empty(), "no figure and no step at A after %.0f s seated" % (watcher.delay_seconds + 2.0))
	await _stand()

	# ---- State B: the altered camp at site B, in a game saved by the earlier builds (the watcher marked done, and seen).
	await _load({&"fig_departure_done": true, &"fig_camp_altered": true, &"js_lockbox_open": true, &"fig_camp_watcher_done": true, ClearingWatcher.KEY_SEEN: true})
	_check(sites.camp_site == &"b", "the altered state has the camp at site B")
	var altered: AlteredClearing = props.get_node("AlteredClearing") as AlteredClearing
	_check(altered.is_applied, "the altered camp is applied")
	_check(watcher.is_eligible(), "the altered camp at B is eligible, though the save has the old seen and done keys")
	_check(level.find_children("WatcherTree", "", true, false).is_empty() and watcher.find_children("*", "MultiMeshInstance3D", true, false).is_empty() and watcher.find_children("*", "CollisionObject3D", true, false).is_empty(), "nothing is added to the camp at B: no tree, no collider of its own")
	var tent: Node3D = _tent()
	_check(tent != null and tent.is_visible_in_tree(), "Juliana's tent stands at the altered camp")
	if tent == null:
		return
	var frame: Transform3D = sites.site_frame(&"b")
	var tent_expected: Vector3 = frame * Vector3(ClearingWatcher.TENT_AT.x, 0.0, ClearingWatcher.TENT_AT.y)
	_check(Vector2(tent.global_position.x - tent_expected.x, tent.global_position.z - tent_expected.z).length() < 0.01, "TENT_AT is where the camp's tent stands (%s)" % str(tent.global_position))
	var feet_flat: Vector2 = ClearingWatcher.feet_at()
	var feet_world: Vector3 = frame * Vector3(feet_flat.x, 0.0, feet_flat.y)
	var eyes_flat: Vector3 = frame * Vector3(ClearingWatcher.WATCHES.x, 0.0, ClearingWatcher.WATCHES.y)
	var to_tent: float = Vector2(tent.global_position.x - eyes_flat.x, tent.global_position.z - eyes_flat.z).length()
	var to_feet: float = Vector2(feet_world.x - eyes_flat.x, feet_world.z - eyes_flat.z).length()
	_check(to_feet > to_tent + 1.0, "behind the tent as she sees it from the log (%.2f m away, the tent's middle %.2f)" % [to_feet, to_tent])
	var nearest: float = INF
	for line_tree: Node in props.get_node("Clothesline").get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Tree")):
		var lt: Vector3 = (line_tree as Node3D).global_position
		nearest = minf(nearest, Vector2(feet_world.x - lt.x, feet_world.z - lt.z).length())
	_check(nearest > 3.0, "its feet are clear of the clothesline's trees (%.2f m from the nearer)" % nearest)
	var tent_before: String = _tent_state()
	await _make_cloth(tent)
	var fire_before: float = clearing.fire.baseline
	var lantern_before: float = props.lantern_level
	var recorder_before: bool = clearing.recorder.visible if clearing.recorder != null else false

	# ---- First sit: looking at the tent the whole time, the flashlight off. It comes, steps, leans out; the beam finds it; it withdraws.
	await _sit()
	_check(waiting.phase == CampWaiting.Phase.SEATED, "she sits at B")
	_check(watcher.figure != null and not watcher.figure.visible, "sitting makes the figure, hidden")
	if watcher.figure == null:
		return
	_check(watcher.figure.fogged, "the figure takes the fog")
	var face: float = waiting._face_yaw
	var bearing: float = wrapf(_yaw_to(watcher.shown_point) - face, -180.0, 180.0)
	_check(bearing < -40.0 and bearing > -60.0, "what shows of it is %.1f degrees left of the fire: inside the seated look (%.0f either way)" % [-bearing, waiting.look_range_degrees])
	var distance: float = watcher.shown_point.distance_to(_eye())
	_check(distance > 8.5 and distance < 11.0, "what shows of it is 8.5 to 11 m from her eyes (%.2f)" % distance)
	light.call("turn_off")
	_look_at(watcher.shown_point)
	await get_tree().process_frame
	var wanted_yaw: float = movement.look_yaw
	var steps_before: int = steps.size()
	await _until(func() -> bool: return watcher.state == ClearingWatcher.State.REVEALING, watcher.delay_seconds + 3.0)
	_check(watcher.state == ClearingWatcher.State.REVEALING, "looking at the tent, it comes (nothing waits for her to look away)")
	_check(absf(wrapf(movement.look_yaw - wanted_yaw, -180.0, 180.0)) < 0.5, "the seat lets her look at the tent's edge (yaw %.1f, wanted %.1f)" % [movement.look_yaw, wanted_yaw])
	var inside_hidden: Array[String] = _inside_tent()
	await _watch_reveal()
	_check(appeared_seated.size() == 1 and appeared_seated[0] >= watcher.delay_seconds and appeared_seated[0] < watcher.delay_seconds + 0.25, "it came %.2f s after she was fully seated" % (appeared_seated[0] if not appeared_seated.is_empty() else -1.0))
	_check(concealed_on_arrival.size() == 1 and concealed_on_arrival[0], "at the frame it was there, all of it was behind the tent's cloth (nothing popped into view)")
	var inside_out: Array[String] = _inside_tent()
	_check(inside_hidden.is_empty() and inside_out.is_empty(), "no part of it is inside the tent or touching its cloth, hidden or leaning out (%s, %s)" % [str(inside_hidden), str(inside_out)])
	_check(steps.size() == steps_before + 1, "as it came, one footstep (%d)" % (steps.size() - steps_before))
	if steps.size() > steps_before:
		var step: Dictionary = steps[steps_before]
		_check(String(step["path"]) == ClearingWatcher.STEP_SOUND and PlayerAudioController.FOREST_STEPS.has(String(step["path"])), "one of her own forest steps (%s)" % String(step["path"]).get_file())
		_check((step["at"] as Vector3).distance_to(step["feet"] as Vector3) < 0.15 and bool(step["playing"]), "played at its feet, behind the tent (%.2f m off)" % (step["at"] as Vector3).distance_to(step["feet"] as Vector3))
		_check(int(step["model"]) == AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE and is_zero_approx(float(step["filter"])) and float(step["db"]) >= 10.0 and is_equal_approx(float(step["max"]), 6.0) and float(step["far"]) > 8.5 and float(step["far"]) < 11.5, "in 3D, falling off with the distance, no distance low-pass (its crunch kept), loud enough to carry (%.0f dB at %.0f m, at most %.0f dB; she is %.1f m away)" % [float(step["db"]), float(step["unit"]), float(step["max"]), float(step["far"])])
		_check(absf(wrapf(movement.look_yaw - float(step["yaw"]), -180.0, 180.0)) < 0.01 and absf(movement.look_pitch - float(step["pitch"])) < 0.01, "and her view is not turned by it")
	var placed: Transform3D = watcher.figure.global_transform if watcher.figure != null else Transform3D.IDENTITY
	var spine: Quaternion = _spine_pose()
	await _seconds(2.0)
	_check(_holds_still(placed, spine), "unseen, it holds still")
	_check(steps.size() == steps_before + 1, "standing there, it makes no other sound")
	_check(is_zero_approx(watcher._rim), "in the dark it is black: no rim (%.2f)" % watcher._rim)
	_check(not watcher.seen_this_sit and watcher.state == ClearingWatcher.State.SHOWN, "looked at in the dark: not seen")
	# The beam on it.
	var found_at: float = -1.0
	var clock: float = 0.0
	var rim_seen: float = 0.0
	light.call("turn_on")
	for i: int in 240:
		await get_tree().process_frame
		clock += get_process_delta_time()
		if found_at < 0.0 and watcher.is_illuminated():
			found_at = clock
		rim_seen = maxf(rim_seen, watcher._rim)
		if watcher.state == ClearingWatcher.State.RETREATING:
			break
	var recognized_in: float = clock - found_at
	_check(watcher.state == ClearingWatcher.State.RETREATING and found_at >= 0.0, "the beam held on it: it withdraws")
	_check(recognized_in > watcher.recognize_seconds - 0.05 and recognized_in < watcher.recognize_seconds + 0.1, "after %.2f s in the beam (%.1f)" % [recognized_in, watcher.recognize_seconds])
	_check(rim_seen > 0.2, "in the beam its edge catches the light (rim up to %.2f)" % rim_seen)
	_check(watcher.seen_this_sit and ClearingWatcher.is_seen(), "seen in this sitting (and the record saved)")
	await _watch_retreat()
	_check(is_equal_approx(clearing.fire.baseline, fire_before), "the fire burns as it did (baseline %.2f)" % clearing.fire.baseline)
	_check(is_equal_approx(props.lantern_level, lantern_before), "the lantern burns as it did (level %.2f)" % props.lantern_level)
	_check(clearing.recorder == null or clearing.recorder.visible == recorder_before, "the recorder is as it was")
	await _stand()
	_check(bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_b_sat_done", false)) and not waiting.sit_interactable.can_interact(player), "seen, she stood up: the altered camp's wait is saved (fig_camp_b_sat_done) and the log offers nothing more")
	_check(_tent_state() == tent_before, "the tent is as it was (its place, its meshes)")
	await _reload()
	_check(bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_b_sat_done", false)), "saved and loaded: the wait still had")
	_check(not waiting.sit_interactable.can_interact(player), "and the log still offers nothing")

	# ---- The wait reopened (a new evening), the seen record still in the save. Looking away the whole time: it comes all the same.
	tent_before = _tent_state()
	SaveManager.set_state_value(&"puzzles", &"fig_camp_b_sat_done", false)
	_check(ClearingWatcher.is_seen() and watcher.is_eligible(), "(the seen record is still in the save; still eligible)")
	await _sit()
	face = waiting._face_yaw
	light.call("turn_on")
	movement.look_yaw = face + LOOK_AWAY
	await get_tree().process_frame
	steps_before = steps.size()
	var appearances_before: int = appearances
	await _until(func() -> bool: return watcher.state == ClearingWatcher.State.REVEALING, watcher.delay_seconds + 3.0)
	_check(watcher.state == ClearingWatcher.State.REVEALING and appearances == appearances_before + 1, "looking away, it comes all the same")
	if appeared_seated.size() > appearances_before:
		_check(appeared_seated[appearances_before] >= watcher.delay_seconds and appeared_seated[appearances_before] < watcher.delay_seconds + 0.25, "at %.2f s seated" % appeared_seated[appearances_before])
		_check(concealed_on_arrival[appearances_before], "where the tent hid all of it")
	var out_all_along: bool = true
	var waited: float = 0.0
	Engine.time_scale = 1.0
	while watcher.state == ClearingWatcher.State.REVEALING and waited < 4.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		out_all_along = out_all_along and watcher.out_of_view(0.0)
	_check(watcher.state == ClearingWatcher.State.SHOWN and out_all_along, "it leaned out unseen: all of it out of her view meanwhile")
	_check(steps.size() == steps_before + 1, "with its one step (%d)" % (steps.size() - steps_before))
	light.call("turn_off")
	_look_at(watcher.shown_point)
	await _seconds(0.5)
	_check(not watcher.out_of_view(0.0) and not _behind_tent(_crown()), "turned back to the tent: there it is, its head past the cloth")
	movement.look_yaw = face + LOOK_AWAY
	await _seconds(0.5)
	waiting.stand_up()
	var frames: int = 0
	while watcher.figure != null and frames < 10:
		await get_tree().process_frame
		frames += 1
	_check(watcher.figure == null, "standing up looking away: freed in %d frame(s)" % frames)
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 6.0)
	_check(not watcher.seen_this_sit and not bool(SaveManager.get_state_value(&"puzzles", &"fig_camp_b_sat_done", false)), "not seen in that sitting: the wait is not had (the old record counts for nothing)")
	_check(waiting.sit_interactable.can_interact(player), "and the log is offered again")

	# ---- Sitting again: it comes again (one for each sitting), at the edge of the frame as she watches the fire. Standing up as it leans out frees it at once.
	steps_before = steps.size()
	appearances_before = appearances
	await _sit()
	light.call("turn_on")
	movement.look_yaw = waiting._face_yaw
	await _until(func() -> bool: return watcher.state == ClearingWatcher.State.REVEALING, watcher.delay_seconds + 3.0)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(appearances == appearances_before + 1 and steps.size() == steps_before + 1, "sitting again, it comes again: one for this sitting, with one step")
	_check(not watcher.out_of_view(0.0) and not watcher.is_lit(), "watching the fire, it is at the edge of her frame, out of the beam")
	Engine.time_scale = 1.0
	await get_tree().create_timer(watcher.reveal_delay_seconds + 0.4).timeout
	_check(watcher.state == ClearingWatcher.State.REVEALING and watcher.lean_amount() > 0.0, "it is leaning out (%.2f)" % watcher.lean_amount())
	waiting.stand_up()
	frames = 0
	while watcher.figure != null and frames < 10:
		await get_tree().process_frame
		frames += 1
	_check(watcher.figure == null, "standing up as it leans out, out of the beam: freed in %d frame(s)" % frames)
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 6.0)
	_check(_tent_state() == tent_before, "the tent is as it was")

	# ---- The camp turning back frees it at once.
	await _sit()
	await _until(func() -> bool: return watcher.state == ClearingWatcher.State.REVEALING, watcher.delay_seconds + 3.0)
	_check(watcher.is_shown(), "once more it comes")
	altered = props.get_node("AlteredClearing") as AlteredClearing
	altered.revert()
	_check(watcher.figure == null, "the camp turning back frees it at once")
	await get_tree().process_frame
	_check(_figures() == 0, "no figure left after the revert")
	print("  info: seated seconds at each coming: ", appeared_seated)
	_check(most_figures <= 1, "never two at once (most at once: %d)" % most_figures)
	_check(appearances == 4 and steps.size() == appearances, "one step for each time it came, never another (%d steps, %d comings)" % [steps.size(), appearances])


## Follows the leaning out frame by frame (at normal speed) from the frame after it comes: a beat of `reveal_delay_seconds` still, then one eased motion of about `reveal_seconds`, no jump; nothing
## but the head, the neck and the near shoulder ever out past the cloth; at the end its head and crown out, the rest behind the cloth.
func _watch_reveal() -> void:
	Engine.time_scale = 1.0
	if watcher.figure == null:
		_check(false, "there is a figure to lean out")
		return
	var skeleton: Skeleton3D = watcher.figure.skeleton
	var head_bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + "Head")
	var allowed: Array[String] = ["Head", "Neck", _near_arm()]
	var took: float = 0.0
	var moved_at: float = -1.0
	var biggest_step: float = 0.0
	var came_out: Array[String] = []
	var last_head: Vector3 = _bone_at(head_bone)
	while watcher.state == ClearingWatcher.State.REVEALING and watcher.figure != null and took < 4.0:
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		took += dt
		if watcher.figure == null:
			break
		var head: Vector3 = _bone_at(head_bone)
		if moved_at < 0.0 and head.distance_to(last_head) > 0.0005:
			moved_at = took
		biggest_step = maxf(biggest_step, head.distance_to(last_head) / maxf(dt, 0.001))
		last_head = head
		for bone_name: String in ClearingWatcher.VIEW_BONES:
			if allowed.has(bone_name) or came_out.has(bone_name):
				continue
			if not _behind_tent(_bone_at(skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name))):
				came_out.append(bone_name)
	_check(watcher.state == ClearingWatcher.State.SHOWN and is_equal_approx(watcher.lean_amount(), 1.0), "it leaned all the way out and holds there")
	_check(moved_at > watcher.reveal_delay_seconds - 0.06 and moved_at < watcher.reveal_delay_seconds + 0.25, "a beat after its step before it moves (%.2f s)" % moved_at)
	var expected: float = watcher.reveal_delay_seconds + watcher.reveal_seconds
	_check(took > expected - 0.1 and took < expected + 0.1, "it leaned out over %.2f s from its step (%.1f)" % [took, expected])
	_check(biggest_step < 2.0, "in one smooth motion, no jump: its head moved at most %.2f m/s" % biggest_step)
	_check(came_out.is_empty(), "nothing but its head, neck and near shoulder came out past the cloth (out: %s)" % str(came_out))
	var showing: Array[String] = []
	for bone_name: String in ClearingWatcher.VIEW_BONES:
		if not _behind_tent(_bone_at(skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name))):
			showing.append(bone_name)
	if not _behind_tent(_crown()):
		showing.append("Crown")
	var only_allowed: bool = showing.all(func(name: String) -> bool: return allowed.has(name) or name == "Crown")
	_check(showing.has("Head") and showing.has("Crown") and only_allowed, "leaned out, its head shows past the tent's edge and nothing else but its neck and near shoulder (showing: %s)" % str(showing))


## Follows a withdrawal frame by frame (at normal speed) to its end: one eased motion of about `retreat_seconds`, no jump between frames, nothing of it that the cloth hid coming out, all of it behind
## the cloth at its last frame, then freed.
func _watch_retreat() -> void:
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
		hidden_at_start[bone] = _behind_tent(_bone_at(bone))
	var head_bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + "Head")
	var took: float = 0.0
	var biggest_step: float = 0.0
	var came_out: Array[String] = []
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
		var all_hidden: bool = _behind_tent(_crown())
		for bone: int in bones:
			var hidden: bool = _behind_tent(_bone_at(bone))
			all_hidden = all_hidden and hidden
			if bool(hidden_at_start[bone]) and not hidden and not came_out.has(skeleton.get_bone_name(bone)):
				came_out.append(skeleton.get_bone_name(bone))
		all_hidden_last = all_hidden
	_check(watcher.figure == null and watcher.state == ClearingWatcher.State.IDLE, "then it is freed")
	_check(took > watcher.retreat_seconds - 0.08 and took < watcher.retreat_seconds + 0.1, "it withdrew over %.2f s" % took)
	_check(biggest_step < 3.0, "in one smooth motion, no jump: its head moved at most %.2f m/s" % biggest_step)
	_check(came_out.is_empty(), "nothing the cloth hid came out (out: %s)" % str(came_out))
	_check(all_hidden_last, "at its last frame all of it was behind the tent's cloth")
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
		"max": sound.max_db,
		"unit": sound.unit_size,
		"filter": sound.attenuation_filter_db,
		"far": sound.global_position.distance_to(_eye()),
		"yaw": movement.look_yaw,
		"pitch": movement.look_pitch,
	})


## Every frame: the most figures in the camp at once; and each figure counted once, the first frame it is visible, with how long she had been seated then and whether all of it was behind the cloth.
func _on_frame() -> void:
	if props != null and is_instance_valid(props):
		most_figures = maxi(most_figures, _figures())
	if watcher == null or not is_instance_valid(watcher) or watcher.figure == null or not is_instance_valid(watcher.figure) or not watcher.figure.visible:
		return
	if watcher.figure.get_instance_id() == _shown_id:
		return
	_shown_id = watcher.figure.get_instance_id()
	appearances += 1
	appeared_seated.append(waiting.seated_seconds if waiting != null else -1.0)
	var all_hidden: bool = _behind_tent(_crown())
	var skeleton: Skeleton3D = watcher.figure.skeleton
	for bone_name: String in ClearingWatcher.VIEW_BONES:
		all_hidden = all_hidden and _behind_tent(_bone_at(skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name)))
	concealed_on_arrival.append(all_hidden)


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


func _tent() -> Node3D:
	return clearing.get_node_or_null("Scenery/Tent") as Node3D


## The tent as it stands: its transform, its visibility, its children, and each of its meshes (name, transform, mesh, visibility).
func _tent_state() -> String:
	var tent: Node3D = _tent()
	if tent == null:
		return "none"
	var parts: PackedStringArray = PackedStringArray([str(tent.global_transform), str(tent.visible), str(tent.get_child_count())])
	for node: Node in tent.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		parts.append("%s %s %s %s" % [mesh.name, str(mesh.global_transform), str(mesh.mesh.get_rid()) if mesh.mesh != null else "-", str(mesh.visible)])
	return "|".join(parts)


## The test's copy of the tent's cloth: a collider of its meshes' own faces (both sides), on `CLOTH_LAYER` only, for `_behind_tent`. (The tent is the same in every load of the level.)
func _make_cloth(tent: Node3D) -> void:
	if cloth != null:
		return
	var faces: PackedVector3Array = PackedVector3Array()
	for node: Node in tent.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		for vertex: Vector3 in mesh.mesh.get_faces():
			faces.append(mesh.global_transform * vertex)
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cloth = StaticBody3D.new()
	cloth.name = "TestTentCloth"
	# (On no layer but for the moment of the test's own lines: the watcher's lines to it are cast at every layer.)
	cloth.collision_layer = 0
	cloth.collision_mask = 0
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	cloth.add_child(collision)
	add_child(cloth)
	await get_tree().physics_frame
	await get_tree().physics_frame


## Whether the tent's cloth stands between her eyes and `point`.
func _behind_tent(point: Vector3) -> bool:
	if cloth == null:
		return false
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_eye(), point, CLOTH_LAYER)
	query.hit_back_faces = true
	cloth.collision_layer = CLOTH_LAYER
	var hit: Dictionary = cloth.get_world_3d().direct_space_state.intersect_ray(query)
	cloth.collision_layer = 0
	return not hit.is_empty() and hit["collider"] == cloth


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


func _stand() -> void:
	if waiting.phase == CampWaiting.Phase.SEATED:
		waiting.stand_up()
	Engine.time_scale = SPEED
	await _until(func() -> bool: return waiting.phase == CampWaiting.Phase.NONE, 10.0)
	Engine.time_scale = 1.0


func _eye() -> Vector3:
	return movement.camera.global_position


func _yaw_to(point: Vector3) -> float:
	return rad_to_deg(atan2(point.x - _eye().x, -(point.z - _eye().z)))


func _look_at(point: Vector3) -> void:
	var d: Vector3 = point - _eye()
	movement.look_yaw = rad_to_deg(atan2(d.x, -d.z))
	movement.look_pitch = rad_to_deg(atan2(-d.y, Vector2(d.x, d.z).length()))


func _spine_pose() -> Quaternion:
	if watcher.figure == null:
		return Quaternion.IDENTITY
	return watcher.figure.skeleton.get_bone_pose_rotation(watcher.figure.skeleton.find_bone(SilhouetteFigure.PREFIX + "Spine1"))


func _holds_still(placed: Transform3D, spine: Quaternion) -> bool:
	return watcher.figure != null and watcher.figure.global_transform.is_equal_approx(placed) and _spine_pose().is_equal_approx(spine)


func _bone_at(bone: int) -> Vector3:
	var skeleton: Skeleton3D = watcher.figure.skeleton
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


## The top of its head (`HEAD_TOP` over the head's bone).
func _crown() -> Vector3:
	if watcher.figure == null:
		return Vector3.INF
	return _bone_at(watcher.figure.skeleton.find_bone(SilhouetteFigure.PREFIX + "Head")) + Vector3.UP * ClearingWatcher.HEAD_TOP


## The shoulder on the side it leans to (`LEAN_SIDE` along its own X: it faces her).
func _near_arm() -> String:
	var skeleton: Skeleton3D = watcher.figure.skeleton
	var out_side: Vector3 = watcher.figure.global_basis.x.normalized() * ClearingWatcher.LEAN_SIDE
	var left: Vector3 = _bone_at(skeleton.find_bone(SilhouetteFigure.PREFIX + "LeftArm"))
	var right: Vector3 = _bone_at(skeleton.find_bone(SilhouetteFigure.PREFIX + "RightArm"))
	return "LeftArm" if left.dot(out_side) > right.dot(out_side) else "RightArm"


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


## The parts of it (its bones, its crown) that are inside the tent's dome (the cloth over them) or within 5 cm of the cloth, as it stands now.
func _inside_tent() -> Array[String]:
	var found: Array[String] = []
	if watcher.figure == null or cloth == null:
		return ["(no figure)"]
	var skeleton: Skeleton3D = watcher.figure.skeleton
	var points: Dictionary = {"Crown": _crown()}
	for bone_name: String in ClearingWatcher.VIEW_BONES:
		points[bone_name] = _bone_at(skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name))
	var space: PhysicsDirectSpaceState3D = cloth.get_world_3d().direct_space_state
	cloth.collision_layer = CLOTH_LAYER
	for name: String in points:
		var at: Vector3 = points[name]
		for to: Vector3 in [Vector3.UP * 4.0, Vector3.LEFT * 0.05, Vector3.RIGHT * 0.05, Vector3.FORWARD * 0.05, Vector3.BACK * 0.05]:
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at, at + to, CLOTH_LAYER)
			query.hit_back_faces = true
			if not space.intersect_ray(query).is_empty():
				found.append(name)
				break
	cloth.collision_layer = 0
	return found
