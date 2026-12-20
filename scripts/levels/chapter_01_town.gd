extends Node3D
class_name Chapter01Town

## Juliana's town on the morning after the dream (`chapter_01_town.tscn`). The world is the existing playable town (`town`: `TownBlockout`, seed
## 1990, with its scenery: the same build the overlook's vista was baked from), Juliana's real house in its place (`house`:
## `chapter_01_juliana_house.tscn` at `JulianaHouseBuilder.town_transform`; the town leaves its own blockout of the house out and cuts the
## house's footprint out of its ground, `TownBlockout.omitted_landmarks`), a grey foggy morning, the player and her waking (`awakening`).
##
## The `Town` node is the town's static bake (`scenes/environment/town_playable.scn`: the generator's town with its CSG baked into static meshes
## and collision, made by `TownPlayableBaker` through `scripts/tools/build_town_playable.tscn`; never edited by hand): it is built as it loads,
## so `town_built` comes in the scene's first `_ready`. The way back to the generator is `build_town_at_runtime`: the town is then built over
## its first frames (`TownBlockout.build_over_frames`: about 5-10 s, the longest frame about 1.5-3 s, on the development machine). Either way it
## is built behind a black cover of the scene's own (`cover`, black from the scene's first frame), the player held still and out of the
## physics (`town_built` once it is done). Then what happens depends on how the game came here (`arrival`, read from the active save):
##   - From the dream (the wagon finale's hand-over, `DreamFinale.next_scene_path`; the save has no snapshot of this scene): black from the
##     first frame, she wakes in her bed (`BedroomAwakening`, 16.5 s) and sits on its edge; her own view is handed over, but her controls stay
##     held (`BedroomAwakening.hold_input`). After `title_delay_seconds` of quiet the UNRAILED title card comes over her view (`TitleCard`: at
##     once, held `title_hold_seconds`, faded out over `title_fade_out_seconds`). Then the demo's last save (`save_checkpoint`) and back to the
##     main menu.
##   - From that save (Continue; its snapshot is the seated one, `POSE_SEATED`): she is seated on the edge of the bed at once
##     (`BedroomAwakening.begin_seated`): no dream, no waking, no title. She can look round and stands up with the first movement key (the
##     camp's 2.85 s curve), then walks the bedroom; its door cannot be used yet. Manual saving comes back once she is up.
##   - From a manual save made in here once she was up: the player puts themselves back where they were (their own snapshot); nothing runs.
## No chapter 1 progression starts here yet.
##
## While the scene is in the tree its viewport culls with occluders (`occlusion_culling`): the house's own walls, floor and ceiling
## (`JulianaHouse/ShellOccluder`, a `HouseShellOccluder`) keep the town behind them from being drawn from the bedroom; the window still shows
## the street. The project setting stays off, so no other scene culls, and the viewport is put back as it was when the scene leaves.

## The title card is up (over her seated view).
signal title_shown
## The town is built and the cover is about to go (what follows `arrival` begins). With the bake, within the scene's `_ready`.
signal town_built
## The demo's last save has been made (`save_checkpoint`), whatever its result.
signal checkpoint_saved(result: Error)
## The end of the demo: the game is about to go back to the main menu (unless `change_scene_at_end` is off).
signal ending_finished

enum Arrival {
	## No snapshot of this scene in the save: the dream has just ended (or the scene was run on its own).
	FROM_DREAM,
	## The demo's last save: seated on the edge of the bed.
	SEATED_CHECKPOINT,
	## A manual save made in here once she was up.
	MANUAL_SAVE,
}

const SCENE_PATH: String = "res://scenes/levels/chapter_01_town.tscn"
## The baker (`TownPlayableBaker`, a development tool: loaded only for `build_town_at_runtime`, so the scene never depends on it): its static
## `make_town` is the generator's town with the settings the bake was made with.
const TOWN_BAKER_PATH: String = "res://scripts/tools/town_playable_baker.gd"
const MAIN_MENU_PATH: String = "res://scenes/menu/main_menu.tscn"
## The demo's last save: its checkpoint and the place the save slots show for it.
const CHECKPOINT_ID: String = "julianas_bedroom_awake"
const LOCATION_KEY: String = "SAVE_LOCATION_JULIANAS_HOUSE"
## Written into the player's snapshot at that save (the player's own restore leaves it alone): she is to be seated on the edge of the bed.
const POSE_KEY: String = "pose"
const POSE_SEATED: String = "bedroom_seated"
## The cover's fade when the game is continued (the menu's own reveal: `SceneTransition`).
const COVER_HOLD_SECONDS: float = 0.08
const COVER_FADE_SECONDS: float = 0.65

@export var town: TownBlockout
@export var house: Node3D
@export var awakening: BedroomAwakening
@export var player: CharacterBody3D
## Black over everything (but the global scene transition) from the scene's first frame until the town is built.
@export var cover: CanvasLayer
## Off, the end stays in the scene after `ending_finished` (for tests).
@export var change_scene_at_end: bool = true

@export_category("Title")
## The quiet on the edge of the bed between the hand-over and the title card.
@export var title_delay_seconds: float = 1.0
## The card as it was at the wagon's end: there at once, held 3.2 s, faded out over 1 s.
@export var title_fade_in_seconds: float = 0.0
@export var title_hold_seconds: float = 3.2
@export var title_fade_out_seconds: float = 1.0

@export_category("Rendering")
## The viewport's own switch (`Viewport.use_occlusion_culling`), on from the moment the scene enters the tree until it leaves, then put back
## as it was. Not the project setting (`rendering/occlusion_culling/use_occlusion_culling`), which stays off for every other scene.
@export var occlusion_culling: bool = true

@export_category("Town")
## Off (the default): `town` is the static bake (nothing of the town is built here). On: the way back to the generator, for comparing or if the
## bake must be set aside: as the scene enters the tree the bake makes way for the generator's own town with the bake's settings (the same
## seed, scenery and omissions: `TownPlayableBaker.make_town`), built over the first frames behind the cover as it was before the bake.
@export var build_town_at_runtime: bool = false

var arrival: Arrival = Arrival.FROM_DREAM
var title_card: TitleCard = null

## The viewport whose occlusion culling this scene switched on, and what that was before (put back as the scene leaves).
var _culling_viewport: Viewport = null
var _culling_before: bool = false


func _enter_tree() -> void:
	if build_town_at_runtime and town != null and not town.scene_file_path.is_empty():
		_build_town_at_runtime()
	if occlusion_culling:
		_culling_viewport = get_viewport()
		_culling_before = _culling_viewport.use_occlusion_culling
		_culling_viewport.use_occlusion_culling = true


func _exit_tree() -> void:
	if _culling_viewport != null and is_instance_valid(_culling_viewport):
		_culling_viewport.use_occlusion_culling = _culling_before
	_culling_viewport = null


func _ready() -> void:
	arrival = arrival_for(SaveManager.get_manual_player_state(SCENE_PATH))
	cover.visible = true
	# Held still behind the cover while the town is built: no walking, looking, torch, inventory, map or saving, and out of the physics (until
	# the build's last stage the generator's own blockout of this house and the hillside it cuts away still stand where she is, and would push
	# her out of a restored place; the restore itself, deferred, still comes).
	var was_modal: bool = player.modal_ui_open
	player.set_modal_ui_open(true)
	var was_process_mode: ProcessMode = player.process_mode
	player.process_mode = Node.PROCESS_MODE_DISABLED
	if not town.is_built:
		await town.built

	player.process_mode = was_process_mode
	player.set_modal_ui_open(was_modal)
	town_built.emit()
	match arrival:
		Arrival.FROM_DREAM:
			awakening.hold_input(true)
			awakening.handed_over.connect(_on_handed_over, CONNECT_ONE_SHOT)
			awakening.begin()
			# Its own black from here (the first moment of the waking).
			cover.visible = false
		Arrival.SEATED_CHECKPOINT:
			awakening.begin_seated()
			_lift_cover()
		Arrival.MANUAL_SAVE:
			_lift_cover()


## `build_town_at_runtime`: the bake out (before it is ready), the generator's town in its place: the same name, index and owner.
func _build_town_at_runtime() -> void:
	var baked: TownBlockout = town
	var index: int = baked.get_index()
	var generated: TownBlockout = (load(TOWN_BAKER_PATH) as GDScript).call("make_town") as TownBlockout
	generated.build_over_frames = true
	remove_child(baked)
	baked.free()
	generated.name = &"Town"
	add_child(generated)
	move_child(generated, index)
	generated.owner = self
	town = generated


## The cover fades as the menu's own reveal does (it runs through a pause: the pause menu is under it).
func _lift_cover() -> void:
	var black: CanvasItem = cover.get_child(0) as CanvasItem
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_interval(COVER_HOLD_SECONDS)
	tween.tween_property(black, "modulate:a", 0.0, COVER_FADE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: cover.visible = false)


## How the game came here, from the active save's snapshot of this scene (empty: none).
static func arrival_for(snapshot: Dictionary) -> Arrival:
	if snapshot.is_empty():
		return Arrival.FROM_DREAM

	return Arrival.SEATED_CHECKPOINT if str(snapshot.get(POSE_KEY, "")) == POSE_SEATED else Arrival.MANUAL_SAVE


## She is seated and the view is hers (her controls held): a moment of quiet, the title card, the last save, the menu.
func _on_handed_over() -> void:
	await get_tree().create_timer(title_delay_seconds, false).timeout
	title_card = TitleCard.make(self)
	title_card.shown.connect(title_shown.emit, CONNECT_ONE_SHOT)
	await title_card.play(title_fade_in_seconds, title_hold_seconds, title_fade_out_seconds)
	checkpoint_saved.emit(save_checkpoint())
	_finish()


## The demo's last save: the demo is marked complete (so the forest's encounters stay over, `ForestDirector.story_over`; the call stays made,
## and from now on the payphone stays used, `OverlookPhoneSequence.is_call_spent`),
## and the game is saved in this scene at the bedroom's checkpoint (`CHECKPOINT_ID`, at `LOCATION_KEY`) with her seated pose, so that
## Continue seats her on the edge of the bed. ERR_DOES_NOT_EXIST with no game being played (the scene run on its own).
func save_checkpoint() -> Error:
	SaveManager.set_state_value(DreamFinale.STATE_SECTION, DreamFinale.KEY_DEMO_COMPLETE, true)
	if not SaveManager.has_active_game():
		return ERR_DOES_NOT_EXIST

	var snapshot: Dictionary = player.call("get_manual_save_state")
	snapshot[POSE_KEY] = POSE_SEATED
	var result: Error = SaveManager.save_manual_game(SCENE_PATH, snapshot)
	if result == OK:
		result = SaveManager.save_checkpoint(SCENE_PATH, CHECKPOINT_ID, LOCATION_KEY)

	return result


func _finish() -> void:
	ending_finished.emit()
	if not change_scene_at_end:
		return

	GameSettings.save_settings()
	SaveManager.suspend_session()
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
