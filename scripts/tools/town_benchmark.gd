extends Node

## Benchmark of the Chapter 01 town: the generator's town built as the level runs (route `runtime`) against its static bake (route `baked`,
## `TownPlayableBaker`), with the views, presets and measures of the static-bake plan's baseline (phase 1). One route per run, so that each
## run's memory is its own; run them one after the other (one Godot at a time), on any machine (for the RX 580 as for the development one):
##   godot --path . res://scripts/tools/town_benchmark.tscn -- route=runtime out=C:/bench
##   godot --path . res://scripts/tools/town_benchmark.tscn -- route=baked out=C:/bench
##   godot --path . res://scripts/tools/town_benchmark.tscn -- compare out=C:/bench     the two routes' pictures, view by view
##   godot --path . res://scripts/tools/town_benchmark.tscn -- vista out=C:/bench [baseline=<folder of the phase 1 overlook pictures>]
## Options: `bake=<path.scn>` (another bake for the `baked` route), `label=<name>` (its results' folder: the route's name by default),
## `views=quick` (the bedroom's window views and four of the street's, for trying bakes), `pictures=0`, `presets=high`, `repeats=<n>`.
## What a route run measures, in the game's order:
##   1. the level's load on the loader's threads (the wagon preloads it during the dream), the bake's when the level does not hold it yet, the
##      bake's file read again (its parse with the file in the system's cache) and the instantiations, each `repeats` times;
##   2. the hand-over: every frame from the change of scene until the town is built and drawn, and the first frames after it;
##   3. memory as the town settles; then every view at each preset: draw calls, primitives, objects, GPU and CPU render time, process,
##      physics and frame time (medians of `SAMPLES` frames); at High a lossless picture of each view, the dream filter's grain left out;
##   4. what the town is made of (nodes, CSG, bodies, shapes, meshes, surfaces, triangles).
## Nothing is saved but the results: the presets, vsync, the fps cap and the dream filter are set for the run only (GameSettings with
## save_after_change off), the master bus is muted, the waking is stopped at once (no title, no save) and the level's end never runs.

const Baker = preload("res://scripts/tools/town_playable_baker.gd")
const LEVEL_PATH: String = "res://scenes/levels/chapter_01_town.tscn"
const DREAM_PATH: String = "res://scenes/cinematics/dream_intro.tscn"
## Frames after a camera move before sampling (an object that has just become occluded stays drawn for 9 frames), and frames sampled.
const SETTLE: int = 12
const SAMPLES: int = 20
## The player's eye over the ground (the body's origin about 0.9 m up, the head 0.72 m above it).
const EYE_HEIGHT: float = 1.65
## [name, GameSettings.GraphicsQuality]: LOW renders at 0.59 (FSR), HIGH at 1.0.
const PRESETS: Array = [["low", 0], ["high", 2]]
## Street spots: the town's own markers, 8 headings each (0 = north, -Z; clockwise).
const SPOTS: Array[String] = ["JulianasDoor", "StoneStaircaseTop", "ChurchDoor", "SignalTowerDoor", "BotequimDoor", "FootbridgeMiddle"]
## `views=quick`: the window views and a few street views.
const QUICK: Array[String] = [
	"bedroom_seated_135", "bedroom_seated_180", "bedroom_seated_225", "bedroom_standing_135", "bedroom_standing_180", "bedroom_standing_225",
	"bedroom_seated_000", "JulianasDoor_135", "StoneStaircaseTop_180", "ChurchDoor_180", "RuaAlta_back",
]
## The overlook, as town_vista_smoke_test has it, and the payphone call's camera (phase 1's overlook pictures).
const OVERLOOK_PLAYER: Vector3 = Vector3(166.0, -17.8, 24.5)
const OVERLOOK_EYE: Vector3 = Vector3(166.0, -17.4, 24.5)
const VISTA_CENTRE: Vector3 = Vector3(379.31, -56.0, -348.0)
const CALL_EYE: Vector3 = Vector3(173.5, -15.9, 27.1)
const CALL_LOOK: Vector3 = Vector3(0.63, 0.0, -0.77)

var _out: String = ""
var _dir: String = ""
var _route: String = ""
var _bake_path: String = Baker.SCENE_PATH
var _quick: bool = false
var _pictures: bool = true
var _presets: Array = PRESETS
var _repeats: int = 5
var _record: Dictionary = {}
var _rows: Array[Dictionary] = []
var _level: Node3D = null
var _rid: RID
var _settings: Node = null
var _peak_static: float = 0.0
var _peak_video: float = 0.0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var mode: String = "route"
	var label: String = ""
	var baseline: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg in ["compare", "vista"]:
			mode = arg
		elif arg.begins_with("route="):
			_route = arg.substr(6)
		elif arg.begins_with("out="):
			_out = arg.substr(4)
		elif arg.begins_with("bake="):
			_bake_path = arg.substr(5)
		elif arg.begins_with("label="):
			label = arg.substr(6)
		elif arg.begins_with("baseline="):
			baseline = arg.substr(9)
		elif arg == "views=quick":
			_quick = true
		elif arg == "pictures=0":
			_pictures = false
		elif arg == "presets=high":
			_presets = [PRESETS[1]]
		elif arg == "presets=low":
			_presets = [PRESETS[0]]
		elif arg.begins_with("repeats="):
			_repeats = maxi(arg.substr(8).to_int(), 1)
	if _out.is_empty():
		_out = OS.get_temp_dir().path_join("unrailed_town_benchmark")
	TranslationServer.set_locale("en")
	# This node outlives the changes of scene: the tree's current scene is a stand-in it frees.
	var stand_in: Node = Node.new()
	stand_in.name = "BenchmarkStandIn"
	get_tree().root.add_child.call_deferred(stand_in)
	await get_tree().process_frame
	get_tree().current_scene = stand_in
	match mode:
		"compare":
			_compare()
		"vista":
			await _vista(baseline)
		_:
			if _route not in ["runtime", "baked"]:
				_fail("route=runtime or route=baked (or compare, vista)")
				return
			_dir = _out.path_join(label if not label.is_empty() else _route)
			DirAccess.make_dir_recursive_absolute(_dir)
			await _route_run()


# ============================================================
# ONE ROUTE
# ============================================================

func _route_run() -> void:
	_begin_record()
	_record["route"] = _route
	_record["bake_path"] = _bake_path if _route == "baked" else ""
	_mem("start")

	# 1. Loads: the level on the loader's threads (as the wagon preloads it), the bake's own when the level does not hold it yet.
	var started: int = Time.get_ticks_usec()
	var level_scene: PackedScene = await _load_threaded(LEVEL_PATH)
	_record["level_load_threaded_ms"] = _since(started)
	if level_scene == null:
		_fail("the level could not be loaded")
		return
	var holds_bake: bool = _level_holds_bake(level_scene)
	_record["level_holds_bake"] = holds_bake
	var bake_scene: PackedScene = null
	if _route == "baked" and not holds_bake:
		started = Time.get_ticks_usec()
		bake_scene = await _load_threaded(_bake_path)
		_record["bake_load_threaded_ms"] = _since(started)
		if bake_scene == null:
			_fail("the bake could not be loaded: " + _bake_path)
			return
	_mem("loaded")
	var bake_file: String = _bake_path if _route == "baked" else ""
	if not bake_file.is_empty():
		_record["bake_bytes"] = FileAccess.get_file_as_bytes(bake_file).size()
		var reads: Array[float] = []
		for i: int in _repeats:
			started = Time.get_ticks_usec()
			var again: Resource = ResourceLoader.load(bake_file, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
			reads.append(_since(started))
			again = null
		_record["bake_load_warm_ms"] = reads
		_record["bake_load_warm_median_ms"] = _median(reads)
	var instantiations: Array[float] = []
	for i: int in _repeats:
		started = Time.get_ticks_usec()
		var probe: Node = level_scene.instantiate()
		instantiations.append(_since(started))
		probe.free()
	_record["level_instantiate_ms"] = instantiations
	_record["level_instantiate_median_ms"] = _median(instantiations)
	if bake_scene != null:
		var bakes: Array[float] = []
		for i: int in _repeats:
			started = Time.get_ticks_usec()
			var probe: Node = bake_scene.instantiate()
			bakes.append(_since(started))
			probe.free()
		_record["bake_instantiate_ms"] = bakes
		_record["bake_instantiate_median_ms"] = _median(bakes)

	# 2. The hand-over: the level put in, every frame logged until the town is built and drawn, then the first frames it is seen.
	started = Time.get_ticks_usec()
	_level = level_scene.instantiate() as Node3D
	_level.set("change_scene_at_end", false)
	_record["route_setup"] = _set_route(_level, bake_scene)
	_record["handover_instantiate_ms"] = _since(started)
	level_scene = null
	bake_scene = null
	var frames: Array[float] = []
	_peak_static = 0.0
	_peak_video = 0.0
	var swap: int = Time.get_ticks_usec()
	var last: int = swap
	get_tree().change_scene_to_node(_level)
	while true:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		_track_peak()
		if _town() != null and _town().is_built:
			break
		if frames.size() > 20000:
			_fail("the town was not built")
			return
	var built_ms: float = (last - swap) / 1000.0
	await RenderingServer.frame_post_draw
	var drawn_ms: float = (Time.get_ticks_usec() - swap) / 1000.0
	_record["handover"] = {
		"frames_to_built": frames.size(), "built_ms": built_ms, "render_ready_ms": drawn_ms, "longest_frame_ms": frames.max(),
		"frames_over_100ms": frames.filter(func(ms: float) -> bool: return ms > 100.0).size(), "frame_ms": frames,
		"peak_static_mib": _peak_static, "peak_video_mib": _peak_video,
	}
	_mem("town_built")

	# 3. The waking stopped (no title, no save), the cover off, the player held; the camera at the bed's edge facing the window.
	_level.get("awakening").call("abort")
	(_level.get("cover") as CanvasLayer).visible = false
	(_level.get("player") as Node).call("set_modal_ui_open", true)
	var cam: Camera3D = Camera3D.new()
	_level.add_child(cam)
	cam.make_current()
	var house: Node3D = _level.get("house") as Node3D
	var yaw0: float = house.global_rotation.y
	var sit: Vector3 = (house.get_node("Markers/BedEdgeSit") as Node3D).global_position
	var stand: Vector3 = (house.get_node("Markers/StandUp") as Node3D).global_position
	cam.global_transform = Transform3D(Basis(Vector3.UP, yaw0 + PI), sit)
	var first: Array[float] = []
	last = Time.get_ticks_usec()
	for i: int in 60:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		first.append((now - last) / 1000.0)
		last = now
	_record["first_frames_seen_ms"] = first
	_record["first_frames_longest_ms"] = first.max()
	_record["culling_in_town"] = get_viewport().use_occlusion_culling
	_mem("town_settled")

	var views: Array = _views(cam, yaw0, sit, stand)
	var filter_on: bool = bool(_settings.call("get_dream_filter_enabled"))
	for preset: Array in _presets:
		await _set_preset(preset)
		for view: Array in views:
			cam.global_transform = view[2] as Transform3D
			await _measure(view[0], view[1], preset[0], cam)
			if _pictures and preset[0] == "high":
				await _picture(view[0], filter_on)
	_mem("after_views")

	# 4. Last, as it reads every mesh's triangles (it would inflate the memory read after it).
	_record["census"] = _census(_town())
	_record["static_peak_whole_run_mib"] = Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0
	_write()
	print("BENCHMARK %s DONE: %d views; built in %.0f ms over %d frames (longest %.0f ms); on %s" % [_route, _rows.size(), built_ms, frames.size(), float(frames.max()), _record["adapter"]])
	get_tree().quit(0)


## The level's `Town` for the route: the bake (instanced in place of the generator's town when the level does not hold it yet), or the
## generator's town (the level's own switch when it has one, else a generator's town in place of the bake). Returns what was done.
func _set_route(level: Node3D, bake_scene: PackedScene) -> String:
	var town: Node3D = level.get("town") as Node3D
	var is_baked: bool = town.get_child_count() > 0
	if _route == "baked":
		if is_baked:
			return "the level's own town (the bake)"
		return "the bake put in the generator's place: " + _replace_town(level, bake_scene.instantiate() as Node3D)
	if not is_baked:
		return "the level's own town (the generator's, built over frames)"
	if "build_town_at_runtime" in level:
		level.set("build_town_at_runtime", true)
		return "the level's switch: build_town_at_runtime"
	var generated: TownBlockout = Baker.make_town()
	generated.build_over_frames = true
	return "the generator's town put in the bake's place: " + _replace_town(level, generated)


func _replace_town(level: Node3D, replacement: Node3D) -> String:
	var town: Node3D = level.get("town") as Node3D
	var index: int = town.get_index()
	var old_name: StringName = town.name
	level.remove_child(town)
	town.free()
	replacement.name = old_name
	level.add_child(replacement)
	level.move_child(replacement, index)
	level.set("town", replacement)
	return str(replacement.scene_file_path if not replacement.scene_file_path.is_empty() else replacement.get_class())


func _level_holds_bake(level_scene: PackedScene) -> bool:
	var state: SceneState = level_scene.get_state()
	for i: int in state.get_node_count():
		var instance: PackedScene = state.get_node_instance(i)
		if instance != null and instance.resource_path == Baker.SCENE_PATH:
			return true
	return false


func _views(cam: Camera3D, yaw0: float, sit: Vector3, stand: Vector3) -> Array:
	var town: Node3D = _town()
	var markers: Dictionary = town.get("markers")
	var space: PhysicsDirectSpaceState3D = town.get_world_3d().direct_space_state
	var views: Array = []
	for eye: Array in [["seated", sit], ["standing", stand]]:
		for yaw: int in range(0, 360, 45):
			var group: String = "bedroom_window" if yaw in [135, 180, 225] else "bedroom_walls"
			views.append(["bedroom_%s_%03d" % [eye[0], yaw], group, Transform3D(Basis(Vector3.UP, yaw0 + deg_to_rad(float(yaw))), eye[1] as Vector3)])
	var spots: Dictionary = {}
	for spot: String in SPOTS:
		var marker: Node3D = markers.get(spot) as Node3D
		if marker == null:
			spots[spot] = "missing"
			continue
		var at: Vector3 = _eye_at(space, marker.global_position)
		spots[spot] = _vec(at)
		for heading: int in range(0, 360, 45):
			views.append(["%s_%03d" % [spot, heading], spot, Transform3D(Basis(Vector3.UP, -deg_to_rad(float(heading))), at)])
	var lane: PackedVector3Array = town.call("get_lane_points", "RuaAlta")
	if lane.size() > 4:
		@warning_ignore("integer_division")
		var mid: int = lane.size() / 2
		var along: Vector3 = town.global_transform.basis * (lane[mid + 1] - lane[mid - 1])
		along.y = 0.0
		along = along.normalized()
		var at: Vector3 = _eye_at(space, town.global_transform * lane[mid])
		spots["RuaAlta"] = _vec(at)
		views.append(["RuaAlta_forward", "RuaAlta", Transform3D(Basis.looking_at(along, Vector3.UP), at)])
		views.append(["RuaAlta_back", "RuaAlta", Transform3D(Basis.looking_at(-along, Vector3.UP), at)])
	else:
		spots["RuaAlta"] = "missing"
	_record["spots"] = spots
	_record["house_yaw_degrees"] = rad_to_deg(yaw0)
	if _quick:
		views = views.filter(func(view: Array) -> bool: return QUICK.has(String(view[0])))
	return views


## The town (`Chapter01Town.town`).
func _town() -> TownBlockout:
	return _level.get("town") as TownBlockout if _level != null and is_instance_valid(_level) else null


# ============================================================
# MEASURES
# ============================================================

func _begin_record() -> void:
	_settings = get_node("/root/GameSettings")
	_record["settings_at_start"] = {"preset": _settings.call("get_quality_preset"), "vsync": _settings.call("get_vsync_enabled"), "fps_limit": _settings.call("get_fps_limit"), "dream_filter": _settings.call("get_dream_filter_enabled")}
	_settings.call("set_vsync_enabled", false, false)
	_settings.call("set_fps_limit", 0, false)
	Engine.max_fps = 0
	AudioServer.set_bus_mute(0, true)
	_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_rid, true)
	var size: Vector2i = get_viewport().get_texture().get_size()
	_record["viewport"] = [size.x, size.y]
	_record["adapter"] = RenderingServer.get_video_adapter_name()
	_record["vendor"] = RenderingServer.get_video_adapter_vendor()
	_record["api"] = RenderingServer.get_video_adapter_api_version()
	_record["cpu"] = OS.get_processor_name()
	_record["godot"] = str(Engine.get_version_info()["string"])
	_record["date"] = Time.get_datetime_string_from_system()
	_record["settle_frames"] = SETTLE
	_record["sample_frames"] = SAMPLES
	_record["quick"] = _quick


func _load_threaded(path: String) -> PackedScene:
	if ResourceLoader.load_threaded_request(path, "PackedScene", true) != OK:
		return null
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		_track_peak()
	return ResourceLoader.load_threaded_get(path) as PackedScene


func _set_preset(preset: Array) -> void:
	_settings.call("set_quality_preset", int(preset[1]), false)
	for i: int in 6:
		await get_tree().process_frame


## The eye `EYE_HEIGHT` over whatever stands under `point` (a sidewalk, a step, the footbridge's deck).
func _eye_at(space: PhysicsDirectSpaceState3D, point: Vector3) -> Vector3:
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.2, point + Vector3.DOWN * 4.0))
	var ground: float = (hit["position"] as Vector3).y if not hit.is_empty() else point.y
	return Vector3(point.x, ground + EYE_HEIGHT, point.z)


## One view: SETTLE frames, then SAMPLES frames of draw calls, primitives, objects, render times and frame time (medians and maxima).
func _measure(id: String, group: String, preset: String, camera: Camera3D) -> void:
	for i: int in SETTLE:
		await get_tree().process_frame
	var draws: Array[float] = []
	var prims: Array[float] = []
	var objects: Array[float] = []
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	var process: Array[float] = []
	var physics: Array[float] = []
	var frame: Array[float] = []
	var last: int = Time.get_ticks_usec()
	for i: int in SAMPLES:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		frame.append((now - last) / 1000.0)
		last = now
		draws.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		prims.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
		objects.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_rid))
		process.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	_rows.append({
		"id": id, "group": group, "preset": preset, "eye": _vec(camera.global_position),
		"draws": _median(draws), "draws_max": draws.max(), "primitives": _median(prims), "objects": _median(objects),
		"gpu_ms": _median(gpu), "gpu_ms_max": gpu.max(), "cpu_ms": _median(cpu), "process_ms": _median(process),
		"physics_ms": _median(physics), "frame_ms": _median(frame), "frame_ms_max": frame.max(),
	})


## A lossless picture of the view, the dream filter (and its grain) off for it.
func _picture(id: String, filter_on: bool) -> void:
	if filter_on:
		_settings.call("set_dream_filter_enabled", false, false)
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(_dir.path_join("%s.png" % id))
	if filter_on:
		_settings.call("set_dream_filter_enabled", true, false)


## What the town is made of: node classes, CSG, bodies and shapes, meshes, surfaces, triangles (meshes and MultiMeshes), materials.
func _census(town: Node) -> Dictionary:
	var classes: Dictionary = {}
	var triangles: Dictionary = {"mesh": 0, "multimesh": 0}
	var shapes: Dictionary = {}
	var concave_triangles: int = 0
	var surfaces: int = 0
	var multimesh_instances: int = 0
	var materials: Dictionary = {}
	var all: Array[Node] = town.find_children("*", "", true, false)
	for node: Node in all:
		var cls: String = node.get_class()
		classes[cls] = int(classes.get(cls, 0)) + 1
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			var instance: MeshInstance3D = node as MeshInstance3D
			surfaces += instance.mesh.get_surface_count()
			triangles["mesh"] = int(triangles["mesh"]) + int(instance.mesh.get_faces().size() / 3.0)
			for s: int in instance.mesh.get_surface_count():
				var material: Material = instance.get_active_material(s)
				if material != null:
					materials[material.get_instance_id()] = true
		elif node is MultiMeshInstance3D:
			var multimesh: MultiMesh = (node as MultiMeshInstance3D).multimesh
			if multimesh != null and multimesh.mesh != null:
				triangles["multimesh"] = int(triangles["multimesh"]) + int(multimesh.mesh.get_faces().size() / 3.0) * multimesh.instance_count
				multimesh_instances += multimesh.instance_count
		elif node is CSGShape3D and (node as CSGShape3D).is_root_shape():
			var meshes: Array = (node as CSGShape3D).get_meshes()
			if meshes.size() >= 2 and meshes[1] is Mesh:
				triangles["csg"] = int(triangles.get("csg", 0)) + int((meshes[1] as Mesh).get_faces().size() / 3.0)
		elif node is CollisionShape3D:
			var shape: Shape3D = (node as CollisionShape3D).shape
			var shape_class: String = shape.get_class() if shape != null else "none"
			shapes[shape_class] = int(shapes.get(shape_class, 0)) + 1
			if shape is ConcavePolygonShape3D:
				concave_triangles += int((shape as ConcavePolygonShape3D).get_faces().size() / 3.0)
	return {
		"nodes": all.size() + 1, "classes": classes, "csg_roots": all.filter(func(node: Node) -> bool: return node is CSGShape3D and (node as CSGShape3D).is_root_shape()).size(),
		"csg_with_collision": all.filter(func(node: Node) -> bool: return node is CSGShape3D and (node as CSGShape3D).is_root_shape() and (node as CSGShape3D).use_collision).size(),
		"static_bodies": int(classes.get("StaticBody3D", 0)), "collision_shape_nodes": shapes, "concave_triangles": concave_triangles,
		"mesh_instances": int(classes.get("MeshInstance3D", 0)), "mesh_surfaces": surfaces, "triangles": triangles,
		"multimesh_instances": multimesh_instances, "distinct_materials": materials.size(),
	}


func _mem(tag: String) -> void:
	_record["mem_" + tag] = {
		"static_mib": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"video_mib": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"texture_mib": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"buffer_mib": Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
	}


func _track_peak() -> void:
	_peak_static = maxf(_peak_static, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
	_peak_video = maxf(_peak_video, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)


# ============================================================
# PICTURES COMPARED
# ============================================================

## The `runtime` and `baked` pictures of every view (`<out>/runtime`, `<out>/baked`, or `a=<label> b=<label>`): per view the mean difference
## (0-255, over the three channels), the share of pixels off by more than 4, 16 and 48, and the largest difference of 8x8 block means
## (what grain cannot reach); a picture of the differences (`<out>/diff/<view>.png`, ten times brighter) for every view that differs.
func _compare() -> void:
	var a_label: String = "runtime"
	var b_label: String = "baked"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("a="):
			a_label = arg.substr(2)
		elif arg.begins_with("b="):
			b_label = arg.substr(2)
	var a_dir: String = _out.path_join(a_label)
	var b_dir: String = _out.path_join(b_label)
	var diff_dir: String = _out.path_join("diff_%s_%s" % [a_label, b_label])
	DirAccess.make_dir_recursive_absolute(diff_dir)
	var rows: Array = []
	var files: PackedStringArray = DirAccess.get_files_at(a_dir)
	for file: String in files:
		if not file.ends_with(".png") or not FileAccess.file_exists(b_dir.path_join(file)):
			continue
		var a: Image = Image.load_from_file(a_dir.path_join(file))
		var b: Image = Image.load_from_file(b_dir.path_join(file))
		var row: Dictionary = compare_images(a, b)
		row["id"] = file.get_basename()
		rows.append(row)
		if float(row["share_over_16"]) > 0.0:
			(row["diff_image"] as Image).save_png(diff_dir.path_join(file))
		row.erase("diff_image")
		print("%-26s mean %.3f  >4 %.4f%%  >16 %.4f%%  >48 %.4f%%  block %.2f" % [row["id"], row["mean"], float(row["share_over_4"]) * 100.0, float(row["share_over_16"]) * 100.0, float(row["share_over_48"]) * 100.0, row["block_max"]])
	var file: FileAccess = FileAccess.open(_out.path_join("compare_%s_%s.json" % [a_label, b_label]), FileAccess.WRITE)
	file.store_string(JSON.stringify(rows, "  "))
	file.close()
	print("COMPARE DONE: %d views" % rows.size())
	get_tree().quit(0)


static func compare_images(a: Image, b: Image) -> Dictionary:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	if a.get_size() != b.get_size():
		b.resize(a.get_width(), a.get_height(), Image.INTERPOLATE_BILINEAR)
	var width: int = a.get_width()
	var height: int = a.get_height()
	var da: PackedByteArray = a.get_data()
	var db: PackedByteArray = b.get_data()
	var diff: PackedByteArray = PackedByteArray()
	diff.resize(da.size())
	var total: float = 0.0
	var over: Array[int] = [0, 0, 0]
	for p: int in range(0, da.size(), 3):
		var d0: int = absi(da[p] - db[p])
		var d1: int = absi(da[p + 1] - db[p + 1])
		var d2: int = absi(da[p + 2] - db[p + 2])
		total += d0 + d1 + d2
		var largest: int = maxi(d0, maxi(d1, d2))
		if largest > 4:
			over[0] += 1
		if largest > 16:
			over[1] += 1
		if largest > 48:
			over[2] += 1
		diff[p] = mini(d0 * 10, 255)
		diff[p + 1] = mini(d1 * 10, 255)
		diff[p + 2] = mini(d2 * 10, 255)
	var pixels: float = float(width * height)
	# 8x8 block means (halved three times: each halving the mean of 2x2), their largest difference.
	var small_a: Image = a.duplicate() as Image
	var small_b: Image = b.duplicate() as Image
	for i: int in 3:
		small_a.resize(maxi(small_a.get_width() / 2, 1), maxi(small_a.get_height() / 2, 1), Image.INTERPOLATE_BILINEAR)
		small_b.resize(maxi(small_b.get_width() / 2, 1), maxi(small_b.get_height() / 2, 1), Image.INTERPOLATE_BILINEAR)
	var sa: PackedByteArray = small_a.get_data()
	var sb: PackedByteArray = small_b.get_data()
	var block_max: int = 0
	for p: int in sa.size():
		block_max = maxi(block_max, absi(sa[p] - sb[p]))
	return {
		"mean": total / (pixels * 3.0), "share_over_4": over[0] / pixels, "share_over_16": over[1] / pixels, "share_over_48": over[2] / pixels,
		"block_max": float(block_max), "size": [width, height], "diff_image": Image.create_from_data(width, height, false, Image.FORMAT_RGB8, diff),
	}


# ============================================================
# THE OVERLOOK'S VISTA (phase 1's pictures, again)
# ============================================================

## The dream intro's overlook, as phase 1 measured it: the vista seen from the overlook and from the payphone call's camera, at each preset,
## the dream filter on (as phase 1 had it); each view taken twice (the grain's own spread) and compared with `baseline`'s pictures if given.
func _vista(baseline: String) -> void:
	_dir = _out.path_join("vista")
	DirAccess.make_dir_recursive_absolute(_dir)
	_begin_record()
	var dream: PackedScene = await _load_threaded(DREAM_PATH)
	if dream == null:
		_fail("the dream intro could not be loaded")
		return
	get_tree().change_scene_to_packed(dream)
	dream = null
	await get_tree().process_frame
	await get_tree().process_frame
	await _wait_seconds(3.0)
	var scene: Node = get_tree().current_scene
	var player: Node3D = scene.get_node_or_null("Player") as Node3D
	if player != null:
		player.global_position = OVERLOOK_PLAYER
	await _wait_seconds(1.5)
	for node: Node in scene.find_children("*", "", true, false):
		var node_script: Script = node.get_script() as Script
		if node_script != null and node_script.resource_path.ends_with("performance_overlay.gd") and (node is CanvasLayer or node is CanvasItem):
			node.set("visible", false)
	var camera: Camera3D = Camera3D.new()
	scene.add_child(camera)
	var views: Array = [
		["overlook_eye", OVERLOOK_EYE, VISTA_CENTRE + Vector3(0.0, 8.0, 0.0)],
		["overlook_call", CALL_EYE, CALL_EYE + CALL_LOOK.normalized() * 400.0 + Vector3(0.0, -40.0, 0.0)],
	]
	var results: Array = []
	for preset: Array in PRESETS:
		await _set_preset(preset)
		for view: Array in views:
			camera.look_at_from_position(view[1] as Vector3, view[2] as Vector3, Vector3.UP)
			camera.make_current()
			await _measure(view[0], "overlook", preset[0], camera)
			var shots: Array[Image] = []
			for take: int in 2:
				for i: int in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				shots.append(get_viewport().get_texture().get_image())
			var shot_name: String = "%s_%s" % [view[0], preset[0]]
			shots[0].save_png(_dir.path_join(shot_name + ".png"))
			var result: Dictionary = {"id": shot_name, "grain_between_takes": _strip(compare_images(shots[0].duplicate() as Image, shots[1].duplicate() as Image))}
			var reference: String = baseline.path_join(shot_name + ".png")
			if not baseline.is_empty() and FileAccess.file_exists(reference):
				result["against_baseline"] = _strip(compare_images(Image.load_from_file(reference), shots[0].duplicate() as Image))
			results.append(result)
			print("%s: grain between takes block %.1f mean %.2f; against the baseline %s" % [shot_name, result["grain_between_takes"]["block_max"], result["grain_between_takes"]["mean"], "block %.1f mean %.2f" % [result["against_baseline"]["block_max"], result["against_baseline"]["mean"]] if result.has("against_baseline") else "-"])
	_record["vista"] = results
	_write()
	print("VISTA DONE")
	get_tree().quit(0)


func _strip(result: Dictionary) -> Dictionary:
	result.erase("diff_image")
	return result


func _wait_seconds(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


# ============================================================
# OUTPUT
# ============================================================

func _since(started: int) -> float:
	return (Time.get_ticks_usec() - started) / 1000.0


func _median(values: Array[float]) -> float:
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	@warning_ignore("integer_division")
	return sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0


func _vec(v: Vector3) -> Array:
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]


func _write() -> void:
	_record["views"] = _rows
	var file: FileAccess = FileAccess.open(_dir.path_join("bench.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(_record, "  "))
	file.close()
	var csv: FileAccess = FileAccess.open(_dir.path_join("views.csv"), FileAccess.WRITE)
	csv.store_line("id,group,preset,draws,draws_max,primitives,objects,gpu_ms,gpu_ms_max,cpu_ms,process_ms,physics_ms,frame_ms,frame_ms_max")
	for row: Dictionary in _rows:
		csv.store_line("%s,%s,%s,%d,%d,%d,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f" % [row["id"], row["group"], row["preset"], int(row["draws"]), int(row["draws_max"]), int(row["primitives"]), int(row["objects"]), row["gpu_ms"], row["gpu_ms_max"], row["cpu_ms"], row["process_ms"], row["physics_ms"], row["frame_ms"], row["frame_ms_max"]])
	csv.close()


func _fail(message: String) -> void:
	print("BENCHMARK FAILED: ", message)
	if not _dir.is_empty():
		_write()
	get_tree().quit(1)
