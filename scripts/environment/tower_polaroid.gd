extends Interactable
class_name TowerPolaroid

## Sophia's instant camera in the signal tower's cabin: it stands on the sill of the east window, lens to the glass, where she left it when she was watching the house.
## This is the prop (the meshes, the interaction, the places) that the tower's cinematic will drive; it plays nothing itself.
##
## Its parts, for the cinematic:
##   `Intact`        the whole camera (`PolaroidCameraModel.build_intact`), on the sill; `Broken` is its broken twin (`build_broken`), hidden until placed.
##   `pick_up()`     takes the intact camera out of the scene (hidden, no longer usable) and returns the transform of its print slot (`print_slot()`), where the
##                   developing photograph comes out; `photo` is the picture that print shows (the window's, `photo_tower.png`).
##   `place_broken(world)`   puts the broken camera, with its loose pieces on the floor round it, at a world transform (its origin is on the floor under the camera);
##                   `show_broken()` / `show_intact()` switch what is seen.
##   `set_cinema_light(on)`  a small light over the broken camera for the memory of mending it (`place_cinema_light` puts it in the world, over the camera and a little beyond it from her eye); it is out the whole game otherwise,
##                           and out in the shot on the floor after the throw (it used to be on there, at an offset in the tumbling camera's own frame, and lit a hot pool on the boards just in front of the fallen view).
##   `examined`      raised when the player uses it (the cinematic begins from this); with nothing connected the camera only says a line.
##   `throw_target()` the world point of the window's central post, which the throw is aimed at (`POST_AT`).
## All the places are in the tower's frame (the parent of this prop's builder); the constants say where.

signal examined(player: Node)

const PHOTO: Texture2D = preload("res://assets/textures/photos/photo_tower.png")
const LINE_EXAMINE: String = "CAPTION_JULIANA_TOWER_CAMERA"

## Where it stands (tower frame): the east window's sill, in the left opening, turned a little from square as it was put down, lens to the house.
const SILL_AT: Vector3 = Vector3(-0.95, 3.85, -2.03)
const SILL_YAW_DEGREES: float = 188.0
## The window's central post, at the height the camera is thrown to (tower frame).
const POST_AT: Vector3 = Vector3(0.0, 4.3, -2.1)
## Where the broken camera comes to rest on the cabin floor, and where Juliana sits (eyes) to see it (tower frame, for the cinematic's last shot).
const LANDING_AT: Vector3 = Vector3(-0.12, 3.006, -0.4)
const SIT_EYE_AT: Vector3 = Vector3(-0.05, 3.726, 0.3)

var intact: Node3D = null
var broken: Node3D = null
var pieces: Array[Node3D] = []
var cinema_light: OmniLight3D = null
var photo: Texture2D = PHOTO

## Whether the camera is on its sill at all. It is put there only once the ground floor's encounter is over (`TowerGroundEncounter`: the shutter is heard from up here): before that the cabin has no camera to find, and nothing says so. Only the intact camera on the sill is affected (the broken one is the cinematic's).
var available: bool = true
var _taken: bool = false
var _said: bool = false


func _ready() -> void:
	prompt_text = "PROMPT_EXAMINE_CAMERA"
	if get_node_or_null("Intact") != null:
		return

	intact = Node3D.new()
	intact.name = "Intact"
	add_child(intact)
	PolaroidCameraModel.build_intact(intact)

	broken = Node3D.new()
	broken.name = "Broken"
	broken.visible = false
	add_child(broken)
	pieces = PolaroidCameraModel.build_broken(broken)
	_rest_pieces()

	# The shot on the floor gets a small cold-warm light over the camera (off: nothing else in the game uses it).
	cinema_light = OmniLight3D.new()
	cinema_light.name = "CinemaLight"
	cinema_light.position = Vector3(0.12, 0.45, 0.3)
	cinema_light.light_color = Color(0.9, 0.82, 0.7)
	cinema_light.light_energy = 0.0
	cinema_light.omni_range = 2.4
	# No specular, as the desk lantern (`SignalTowerProps`): the cabin's boards are glossy, and from her kneeling eye this light over and beyond the camera made a soft bright highlight on the
	# floor in front of it that slid as the view breathed and turned (a highlight follows the eye). Its diffuse pool, which lights the camera and its pieces and grounds them, is unchanged.
	cinema_light.light_specular = 0.0
	cinema_light.shadow_enabled = false
	cinema_light.light_volumetric_fog_energy = 0.0
	cinema_light.visible = false
	broken.add_child(cinema_light)

	# Reached by hand: a box round the camera (the area an interaction ray hits).
	var area: Area3D = Area3D.new()
	area.name = "InteractArea"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.16, 0.13, 0.18)
	shape.shape = box
	shape.position = Vector3(0.0, 0.055, 0.0)
	area.add_child(shape)
	add_child(area)


## Puts the camera on its sill or takes it off (see `available`): seen or not, reachable or not. Never while the cinematic holds it.
func set_available(on: bool) -> void:
	available = on
	if intact != null and not busy:
		intact.visible = on and not _taken and not (broken != null and broken.visible)
	var area: Area3D = get_node_or_null("InteractArea") as Area3D
	if area != null:
		for shape: Node in area.get_children():
			if shape is CollisionShape3D:
				(shape as CollisionShape3D).set_deferred("disabled", not on)


## Where the camera is put on its sill (call once, after adding it to the tower).
func stand_on_sill() -> void:
	position = SILL_AT
	rotation_degrees = Vector3(0.0, SILL_YAW_DEGREES, 0.0)


## True while the player's cinematic with it has begun (she is still walking to the window, the camera not yet in her hand): it can not be used again meanwhile and shows no prompt.
var busy: bool = false


func can_interact(_player: Node) -> bool:
	return available and not _taken and not busy


func interact(player: Node) -> void:
	if _taken or not available:
		return

	if not _said:
		_said = true
		CaptionManager.say(LINE_EXAMINE)
	examined.emit(player)


## The intact camera leaves the scene (the player has it in the hand): it can no longer be used. Returns the print slot's world transform at this moment.
func pick_up() -> Transform3D:
	var slot: Transform3D = print_slot()
	_taken = true
	intact.visible = false
	return slot


## Puts the intact camera back on its sill (a reset).
func put_back() -> void:
	_taken = false
	broken.visible = false
	show_intact()


## The slot the print comes out of, in the world (the camera's front, a little above its base).
func print_slot() -> Transform3D:
	return intact.global_transform * Transform3D(Basis.IDENTITY, PolaroidCameraModel.SLOT_AT)


func show_intact() -> void:
	intact.visible = not _taken and available
	broken.visible = false


func show_broken() -> void:
	intact.visible = false
	broken.visible = true


## The broken camera at `world` (its origin on the floor, its front along its own +Z), with its loose pieces lying round it.
func place_broken(world: Transform3D) -> void:
	broken.global_transform = world
	show_broken()


## The loose pieces back where they first lay (a reset).
func reset_pieces() -> void:
	_rest_pieces()


## The world point the throw is aimed at.
func throw_target() -> Vector3:
	var frame: Node3D = get_parent().get_parent() as Node3D if get_parent() != null else null
	return frame.to_global(POST_AT) if frame != null else POST_AT


## Puts the light over the broken camera in the world (not in the camera's own frame, which lies at any angle after the throw): `height` over it and `beyond` past it on the line from `eye`, so that it lights the camera from above and
## behind and fades out before the boards under her eye. Its reach and strength are given with it.
func place_cinema_light(eye: Vector3, height: float = 0.6, beyond: float = 0.25, reach: float = 1.1, energy: float = 1.4) -> void:
	var at: Vector3 = broken.global_position
	var away: Vector3 = Vector3(at.x - eye.x, 0.0, at.z - eye.z)
	away = away.normalized() if away.length() > 0.01 else Vector3.ZERO
	cinema_light.global_position = at + Vector3.UP * height + away * beyond
	cinema_light.omni_range = reach
	set_cinema_light(true, energy)


func set_cinema_light(on: bool, energy: float = 3.8) -> void:
	cinema_light.visible = on
	cinema_light.light_energy = energy if on else 0.0


## The loose pieces lie where they landed: flat on the floor, turned every way, a hand's breadth to a forearm from the camera.
func _rest_pieces() -> void:
	var spots: Array[Vector3] = [Vector3(0.17, 0.006, 0.1), Vector3(-0.1, 0.0035, 0.2), Vector3(0.07, 0.002, -0.14), Vector3(-0.19, 0.002, -0.06), Vector3(0.03, 0.0035, 0.25)]
	var turns: Array[Vector3] = [Vector3(80.0, 30.0, 10.0), Vector3(90.0, -40.0, 0.0), Vector3(0.0, 25.0, 0.0), Vector3(0.0, 112.0, 0.0), Vector3(0.0, -18.0, 0.0)]
	for i: int in pieces.size():
		pieces[i].position = spots[i % spots.size()]
		pieces[i].rotation_degrees = turns[i % turns.size()]
