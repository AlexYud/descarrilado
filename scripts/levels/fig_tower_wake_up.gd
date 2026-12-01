extends Node
class_name FigTowerWakeUp

## Part D of the fig clearing rework: what follows the signal tower's cinematic (`TowerThrowSequence`). When the tower's picture has faded to black (`TowerThrowSequence.completed`) Juliana is put
## back in the camp, on her bedroll (`FigClearingProps.wake_spot`, facing the memory table), while the screen is still black; the third photograph, the one of the tower's window (`photo_tower`, the album's
## third space), is put in her hands (once), the camp's dread is over for good, and the picture comes back in the camp with a brief waking motion of the view (she looks down at the bedroll and up to
## the table) and a caption that says the photograph was added. Nothing is inserted into the album: that is hers to do, as before, and the album's completion starts the recorder's scene unchanged.
##
## The tower and the clearing are in the same world; nothing is loaded. The throw sequence is told not to give the player back by itself (`auto_restore` false) and this node does it, in the order the
## black allows: (1) the camp's dread is stopped, (2) the player is moved, (3) the photograph is given, (4) `restore_player` gives back the view, the flashlight and the manual saving and fades in, (5) the
## view is held again for the waking motion. So the tower is never in the picture after the black.
##
## Saved (all in `puzzles`): `fig_tower_cinematic_done` (the tower's, written by `TowerThrowSequence`), `fig_tower_wake_done` (Juliana has been put back in the camp) and `fig_tower_photo_granted` (the photograph
## has been given, or was found already in her hands or in the album). Everything is idempotent: a game loaded with the tower's flag and not the others finishes the job (the photograph, and the way home if the
## player is still at the tower); none of it is ever done twice. Nothing here plays a sound.

signal woke
signal photo_granted

const STATE_SECTION: StringName = &"puzzles"
const KEY_CINEMATIC: StringName = &"fig_tower_cinematic_done"
const KEY_WAKE: StringName = &"fig_tower_wake_done"
const KEY_PHOTO: StringName = &"fig_tower_photo_granted"
const PHOTO_ID: String = "photo_tower"
const LINE_ADDED: String = "CAPTION_PHOTO_ADDED_TOWER"

@export var sequence: FigClearingSequence
@export var dread: CampDread
## Set when the player is not the node found by group "player".
@export var player: Node3D

@export_category("Waking")
## The view starts this many degrees down (looking at the bedroll) and to the side, and settles on the table.
@export var wake_pitch_degrees: float = 36.0
@export var wake_yaw_degrees: float = 22.0
@export var wake_seconds: float = 2.2
## The caption comes this long after the picture begins to return.
@export var caption_delay_seconds: float = 1.4
## How high the player stands over the ground if it cannot be measured (their origin over their feet).
@export var standing_height: float = 0.82

var tower: SignalTowerBuilder = null
## True from the black to the end of the waking motion.
var waking: bool = false

var _throw: TowerThrowSequence = null
var _grant_pending: bool = false


func _ready() -> void:
	_connect.call_deferred()


func _exit_tree() -> void:
	if waking:
		var target: Node3D = _get_player()
		if target != null and is_instance_valid(target):
			target.call("set_view_locked", false)


## Finds the tower in the world (it may be anywhere), takes over its throw sequence's end, and finishes what a saved game left half done.
func _connect() -> void:
	tower = _find_tower(get_tree().root)
	if tower != null:
		for i: int in 10:
			if tower.throw_sequence != null:
				break
			await get_tree().process_frame
		_throw = tower.throw_sequence
		if _throw != null:
			_throw.auto_restore = false
			_throw.completed.connect(_on_completed)

	_recover()


func _find_tower(node: Node) -> SignalTowerBuilder:
	if node is SignalTowerBuilder:
		return node as SignalTowerBuilder

	for child: Node in node.get_children():
		var found: SignalTowerBuilder = _find_tower(child)
		if found != null:
			return found

	return null


# ============================================================
# THE WAKE-UP
# ============================================================

## The tower's picture is black and the player is held: home, the photograph, the picture back.
func _on_completed() -> void:
	var target: Node3D = _get_player()
	if target == null:
		return

	waking = true
	if dread != null:
		dread.stop()
	# The camp is at B from now on, whichever way she came to the tower (the black hides it; the flag that says so is the tower's, saved before this).
	_settle_camp_at_b()
	_place_player(target)
	# Under the black: the camp is as it was before the forest loop (Sophia's things, the fire, the album's photographs), the album and the recorder are on Table A again, and the page is gone.
	SaveManager.set_state_value(STATE_SECTION, KEY_WAKE, true)
	_restore_the_camp()
	_give_photograph(target)
	# (The synchronous part of this gives back the view, the flashlight and the saving, and the fade-in goes on by itself.)
	_throw.restore_player()
	await _wake_motion(target)
	waking = false
	woke.emit()


## The North Trail's two clearings: the camp is put at B (state C, `ClearingSites.follow_story`), before Juliana is moved to its bedroll.
func _settle_camp_at_b() -> void:
	var sites: ClearingSites = get_tree().get_first_node_in_group(ClearingSites.GROUP) as ClearingSites
	if sites != null:
		sites.follow_story()


## The camp after the forest loop goes back to the camp it was (`AlteredClearing.revert`; nothing happens to a camp that was never changed).
func _restore_the_camp() -> void:
	var altered: AlteredClearing = sequence.dressing.get_node_or_null("AlteredClearing") as AlteredClearing if sequence != null and sequence.dressing != null else null
	if altered != null:
		altered.revert()


## Juliana is on her bedroll, on the ground (measured), her view down at it and a little to the side.
func _place_player(target: Node3D) -> void:
	if sequence == null:
		return

	var spot: Vector3 = sequence.to_global(FigClearingProps.wake_spot())
	var space: PhysicsDirectSpaceState3D = target.get_world_3d().direct_space_state
	var exclude: Array[RID] = []
	if target is CollisionObject3D:
		exclude.append((target as CollisionObject3D).get_rid())

	# How high their origin is over the floor they stand on now, and the ground at the bedroll.
	var here: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(target.global_position + Vector3.UP * 0.3, target.global_position + Vector3.DOWN * 3.0)
	here.exclude = exclude
	var floor_hit: Dictionary = space.intersect_ray(here)
	var height: float = standing_height
	if not floor_hit.is_empty():
		height = maxf(target.global_position.y - float((floor_hit["position"] as Vector3).y), standing_height)

	var below: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 3.0, spot + Vector3.DOWN * 5.0)
	below.exclude = exclude
	var ground: Dictionary = space.intersect_ray(below)
	var ground_y: float = float((ground["position"] as Vector3).y) if not ground.is_empty() else spot.y
	target.global_position = Vector3(spot.x, ground_y + height, spot.z)
	if target is CharacterBody3D:
		(target as CharacterBody3D).velocity = Vector3.ZERO

	var movement: Object = target.get("movement_controller") as Object
	if movement == null:
		return

	movement.set("scripted_fov", 0.0)
	var yaw: float = _yaw_to_table(target)
	var from_yaw: float = float(movement.get("look_yaw"))
	movement.set("look_yaw", from_yaw + wrapf(yaw + wake_yaw_degrees - from_yaw, -180.0, 180.0))
	movement.set("look_pitch", wake_pitch_degrees)


## The view's yaw (degrees, the movement controller's) that looks at the memory table from the bedroll.
func _yaw_to_table(target: Node3D) -> float:
	var album: Node3D = sequence.album if sequence != null else null
	if album == null:
		return float((target.get("movement_controller") as Object).get("look_yaw"))

	var d: Vector3 = target.global_basis.inverse() * (album.global_position - target.global_position)
	return rad_to_deg(atan2(d.x, -d.z))


## The brief waking motion: the view held for a couple of seconds while it comes up from the bedroll to the table (near still: one slow movement, no shake).
func _wake_motion(target: Node3D) -> void:
	var movement: Object = target.get("movement_controller") as Object
	if movement == null:
		return

	target.call("set_view_locked", true)
	var yaw_from: float = float(movement.get("look_yaw"))
	var yaw_to: float = yaw_from - wake_yaw_degrees
	var pitch_to: float = -6.0
	var rise: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	rise.tween_method(
		func(t: float) -> void:
			movement.set("look_yaw", lerpf(yaw_from, yaw_to, t))
			movement.set("look_pitch", lerpf(wake_pitch_degrees, pitch_to, t)),
		0.0, 1.0, wake_seconds
	)
	await rise.finished
	if is_instance_valid(target):
		target.call("set_view_locked", false)


# ============================================================
# THE PHOTOGRAPH
# ============================================================

## Puts the tower's photograph in her hands, once: not if it was given before, is in her hands or is in the album already. The caption says so (the only notice).
func _give_photograph(target: Node3D) -> void:
	if bool(SaveManager.get_state_value(STATE_SECTION, KEY_PHOTO, false)):
		return

	var album: PhotoAlbum = sequence.album if sequence != null else null
	if bool(target.call("has_inventory_item", PHOTO_ID)) or (album != null and album.arrangement.has(PHOTO_ID)):
		SaveManager.set_state_value(STATE_SECTION, KEY_PHOTO, true)
		return

	if album != null and album.give_back(target, PHOTO_ID):
		SaveManager.set_state_value(STATE_SECTION, KEY_PHOTO, true)
		_announce()
		photo_granted.emit()
		return

	# No room (the inventory has none of that today): she keeps trying until there is, and nothing is lost.
	if not _grant_pending:
		_grant_pending = true
		_retry_photograph(target)


func _retry_photograph(target: Node3D) -> void:
	while is_inside_tree() and not bool(SaveManager.get_state_value(STATE_SECTION, KEY_PHOTO, false)):
		await get_tree().create_timer(0.5, false).timeout
		_grant_pending = false
		if is_instance_valid(target):
			_give_photograph(target)
		if _grant_pending:
			return

	_grant_pending = false


func _announce() -> void:
	await get_tree().create_timer(caption_delay_seconds, false).timeout
	if is_inside_tree():
		CaptionManager.say(LINE_ADDED)


# ============================================================
# A GAME LOADED HALF WAY
# ============================================================

## The tower's cinematic is saved as played: whatever of the wake-up was not done is done now, quietly. The player still near the tower is brought home; the photograph is given if it was not.
func _recover() -> void:
	if not bool(SaveManager.get_state_value(STATE_SECTION, KEY_CINEMATIC, false)):
		return

	var target: Node3D = _get_player()
	if target == null:
		return

	_settle_camp_at_b()
	if not bool(SaveManager.get_state_value(STATE_SECTION, KEY_WAKE, false)):
		if tower != null:
			var local: Vector3 = tower.to_local(target.global_position)
			if Vector2(local.x, local.z).length() < 10.0 and local.y > -1.0:
				_place_player(target)
				var movement: Object = target.get("movement_controller") as Object
				if movement != null:
					movement.set("look_pitch", -6.0)
					movement.set("look_yaw", _yaw_to_table(target))
		SaveManager.set_state_value(STATE_SECTION, KEY_WAKE, true)
		_restore_the_camp()

	_give_photograph(target)


func _get_player() -> Node3D:
	if player != null:
		return player

	if not is_inside_tree():
		return null

	return get_tree().get_first_node_in_group(&"player") as Node3D
