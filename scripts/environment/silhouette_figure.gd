extends Node3D
class_name SilhouetteFigure

## Someone standing, as a black silhouette: the project's rigged basic model (`basic_model_rigged.tscn`) posed upright with the arms at its sides and drawn in one flat black that no light touches, nothing of the mesh to be read but its outline.
## It is used twice by the signal tower's photographs: standing in the lit room of the far house (`DistantHouse`: the wall under the window hides it from the hips down), and, much closer, as the head and shoulders that
## are suddenly there in the viewfinder (`TowerCameraSequence`; a faint cold rim along its edges and nothing else, so that the shape is found against the dark and the low-poly body is never seen).
## Built facing +Z, its origin at the middle of the pelvis (the model's feet are 0.975 under it, the top of the head 0.855 over it).

const MODEL: String = "res://assets/models/characters/basic_model/basic_model_rigged.tscn"
const PREFIX: String = "mixamorig_"
## How high the top of the head is over the origin (the model's own, at scale 1) and how high the middle of the head is; and how far under it the feet are.
const HEAD_TOP: float = 0.855
const HEAD_MIDDLE: float = 0.74
const FEET_BELOW: float = 0.975
## The raised hand (`pose` = `&"palm"`): bone angles in degrees over the standing pose.
static var RAISED_PALM: Dictionary = {"RightArm": Vector3(0.0, 0.0, 55.0), "RightForeArm": Vector3(0.0, 0.0, -165.0), "RightHand": Vector3(90.0, 0.0, 0.0)}
## Someone standing still and watching (`pose` = `&"watching"`): bone turns in degrees added to the standing pose: the chest turned a little, the head bowed a little and fallen to one side, that
## shoulder lower than the other. Read from the outline alone, far off (`DistantHouse`): not a statue's symmetry.
static var WATCHING: Dictionary = {"Spine2": Vector3(2.0, -6.0, 0.0), "Neck": Vector3(8.0, 0.0, 4.0), "Head": Vector3(9.0, -6.0, 9.0), "LeftShoulder": Vector3(0.0, 0.0, -9.0), "RightShoulder": Vector3(0.0, 0.0, 2.0)}

const SHADER_CODE: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, unshaded, fog_disabled, shadows_disabled;

uniform float alpha = 1.0;
// Its own colour, under the rim (the default: black).
uniform vec3 base_colour = vec3(0.0);
uniform vec3 rim_colour = vec3(0.3, 0.36, 0.42);
uniform float rim_strength = 0.0;
uniform float rim_power = 2.2;
// The rim only above a height in the world: none under `rim_low_y`, all of it over `rim_high_y` (the defaults: everywhere).
uniform float rim_low_y = -100000.0;
uniform float rim_high_y = -99999.0;
// And none over `rim_top_y` (fading out over the 8 cm under it; the default: no top).
uniform float rim_top_y = 100000.0;
// A box in the frame of the thing it stands in (the house) outside which nothing is drawn (the window: the body stops at the sill).
uniform bool clip_on = false;
uniform mat4 frame_inverse;
uniform vec3 clip_min = vec3(-1.0);
uniform vec3 clip_max = vec3(1.0);

varying vec3 frame_position;
varying float world_y;

void vertex() {
	frame_position = (frame_inverse * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	if (clip_on) {
		if (frame_position.x < clip_min.x || frame_position.x > clip_max.x || frame_position.y < clip_min.y || frame_position.y > clip_max.y) {
			discard;
		}
	}
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	ALBEDO = base_colour + rim_colour * edge * rim_strength * smoothstep(rim_low_y, rim_high_y, world_y) * (1.0 - smoothstep(rim_top_y - 0.08, rim_top_y, world_y));
	ALPHA = alpha;
}
"""

## True: it is drawn over everything (the frame of a window in front of it does not hide it): for the figure seen far off through the viewfinder. Set before it enters the tree.
var draw_over_world: bool = false
## True: the level's fog (depth and volumetric) is drawn over it as over the forest round it, so that it stands IN the night rather than cut out of it (`ClearingWatcher`). Off by default (the others stay
## the flat black they were made with). Set before it enters the tree.
var fogged: bool = false
## The pose it is built in (`&"standing"`; `&"watching"`, standing with the head bowed and to one side, `WATCHING`; `&"palm"`, a hand raised; or `&"hanging"`: the arms down, the head fallen forward, the feet pointing down), set before it enters the tree.
var pose: StringName = &"standing"
var skeleton: Skeleton3D = null
var body: MeshInstance3D = null
var material: ShaderMaterial = null

var _built: bool = false


func _ready() -> void:
	build()


## Makes the figure (once; `_ready` does it).
func build() -> void:
	if _built:
		return

	_built = true
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.name = "Model"
	add_child(model)
	skeleton = model.get_node("Skeleton3D") as Skeleton3D
	body = skeleton.get_node("Body") as MeshInstance3D
	var shader: Shader = Shader.new()
	var code: String = SHADER_CODE.replace("depth_draw_always,", "depth_test_disabled,") if draw_over_world else SHADER_CODE
	shader.code = code.replace(" fog_disabled,", "") if fogged else code
	material = ShaderMaterial.new()
	material.shader = shader
	body.mesh = (body.mesh as ArrayMesh).duplicate()
	for surface: int in body.mesh.get_surface_count():
		body.mesh.surface_set_material(surface, material)
	body.material_override = material
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if pose == &"hanging":
		_pose_hanging()
	elif pose == &"palm":
		_pose_standing()
		_raise_palm()
	elif pose == &"watching":
		_pose_standing()
		_turn_bones(WATCHING)
	else:
		_pose_standing()


## Upright, the arms down along the sides, the head a little forward.
func _pose_standing() -> void:
	skeleton.reset_bone_poses()
	var angles: Dictionary = {
		"Neck": Vector3(6.0, 0.0, 0.0),
		"Head": Vector3(4.0, 0.0, 0.0),
		"LeftShoulder": Vector3(0.0, 0.0, -4.0),
		"RightShoulder": Vector3(0.0, 0.0, 4.0),
		"LeftArm": Vector3(0.0, 0.0, -62.0),
		"RightArm": Vector3(0.0, 0.0, 62.0),
		"LeftForeArm": Vector3(0.0, -6.0, 0.0),
		"RightForeArm": Vector3(0.0, 6.0, 0.0),
	}
	for bone_name: String in angles:
		var bone: int = skeleton.find_bone(PREFIX + bone_name)
		if bone < 0:
			continue
		var degrees: Vector3 = angles[bone_name] as Vector3
		skeleton.set_bone_pose_rotation(bone, Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))).get_rotation_quaternion())



## Hanging, limp: straight down from the neck, the head pulled over to one side and the chin down (the noose holds it up: it does not fall forward on the chest), the shoulders dropped, the arms at the sides and the feet pointing at the ground.
func _pose_hanging() -> void:
	skeleton.reset_bone_poses()
	var angles: Dictionary = {
		"Hips": Vector3(2.0, 0.0, 0.0), "Spine": Vector3(5.0, 0.0, 0.0), "Spine1": Vector3(6.0, 0.0, 0.0), "Spine2": Vector3(6.0, 0.0, 0.0),
		"Neck": Vector3(16.0, 0.0, 14.0), "Head": Vector3(18.0, 4.0, 18.0),
		"LeftUpLeg": Vector3(0.0, 0.0, -5.0), "RightUpLeg": Vector3(0.0, 0.0, 5.0), "LeftLeg": Vector3(2.0, 0.0, 0.0), "RightLeg": Vector3(2.0, 0.0, 0.0),
		"LeftFoot": Vector3(46.0, 0.0, 0.0), "RightFoot": Vector3(52.0, 0.0, 0.0),
		"LeftShoulder": Vector3(0.0, 0.0, -12.0), "RightShoulder": Vector3(0.0, 0.0, 12.0),
		"LeftArm": Vector3(0.0, 0.0, -70.0), "RightArm": Vector3(0.0, 0.0, 70.0), "LeftForeArm": Vector3(0.0, -6.0, 0.0), "RightForeArm": Vector3(0.0, 6.0, 0.0),
	}
	for bone_name: String in angles:
		var bone: int = skeleton.find_bone(PREFIX + bone_name)
		if bone < 0:
			continue
		var degrees: Vector3 = angles[bone_name] as Vector3
		skeleton.set_bone_pose_rotation(bone, Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))).get_rotation_quaternion())

## After `_pose_hanging`: limper, and wrong: the head fallen forward and over to one side (the noose under the other ear), the chin down on the chest, so that the crown and the face are turned down and away;
## the shoulders dropped and rolled forward, unevenly; one arm hanging a little away from the body and turned, the other close with the hand curled; the legs not a pair (one knee a little bent, one foot turned in, the
## toes of each pointing down by a different amount). Read from the posture, not from detail.
func loll() -> void:
	if skeleton == null:
		return
	var angles: Dictionary = {
		"Spine1": Vector3(9.0, 0.0, 2.0), "Spine2": Vector3(10.0, 0.0, 3.0),
		"Neck": Vector3(22.0, 0.0, 12.0), "Head": Vector3(26.0, 8.0, 16.0),
		"LeftShoulder": Vector3(8.0, 0.0, -18.0), "RightShoulder": Vector3(5.0, 0.0, 10.0),
		"LeftArm": Vector3(8.0, 0.0, -52.0), "LeftForeArm": Vector3(0.0, -14.0, 0.0), "LeftHand": Vector3(18.0, 0.0, 0.0),
		"RightArm": Vector3(4.0, 0.0, 72.0), "RightForeArm": Vector3(0.0, 10.0, 0.0), "RightHand": Vector3(24.0, 0.0, 6.0),
		"LeftUpLeg": Vector3(7.0, 0.0, -3.0), "LeftLeg": Vector3(12.0, 0.0, 0.0), "LeftFoot": Vector3(38.0, 0.0, 0.0),
		"RightUpLeg": Vector3(-2.0, 6.0, 4.0), "RightLeg": Vector3(3.0, 0.0, 0.0), "RightFoot": Vector3(58.0, 10.0, 0.0),
	}
	for bone_name: String in angles:
		var bone: int = skeleton.find_bone(PREFIX + bone_name)
		if bone < 0:
			continue
		var degrees: Vector3 = angles[bone_name] as Vector3
		skeleton.set_bone_pose_rotation(bone, Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))).get_rotation_quaternion())


## After `_pose_standing`: the right forearm up, the open hand beside the head, flat toward whoever looks (the palm to the glass of the window it stands in).
func _raise_palm() -> void:
	for bone_name: String in RAISED_PALM:
		var bone: int = skeleton.find_bone(PREFIX + bone_name)
		if bone < 0:
			continue
		var degrees: Vector3 = RAISED_PALM[bone_name] as Vector3
		skeleton.set_bone_pose_rotation(bone, Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))).get_rotation_quaternion())


## Turns bones further from where they are (degrees, by bone name without the prefix): on top of a pose, not in place of it.
func _turn_bones(angles: Dictionary) -> void:
	for bone_name: String in angles:
		var bone: int = skeleton.find_bone(PREFIX + bone_name)
		if bone < 0:
			continue
		var degrees: Vector3 = angles[bone_name] as Vector3
		var turn: Quaternion = Basis.from_euler(Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))).get_rotation_quaternion()
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * turn)


## How opaque it is (0 to 1).
func set_alpha(value: float) -> void:
	if material != null:
		material.set_shader_parameter(&"alpha", clampf(value, 0.0, 1.0))


## Its own colour, flat, under the rim (black by default: a far figure a little lighter than black is a little less stark against a lit window, `DistantHouse`).
func set_base_colour(colour: Color) -> void:
	if material != null:
		material.set_shader_parameter(&"base_colour", Vector3(colour.r, colour.g, colour.b))


## The faint cold light along its edge (0: pure black).
## The rim only above a height in the world (`low`: none under it, `high`: all of it over it).
func set_rim_band(low: float, high: float) -> void:
	if material != null:
		material.set_shader_parameter(&"rim_low_y", low)
		material.set_shader_parameter(&"rim_high_y", maxf(high, low + 0.001))


## No rim over the height `top` in the world (the 8 cm under it fade): a head kept black (`WindowDrop`, `ClearingWatcher`).
func set_rim_top(top: float) -> void:
	if material != null:
		material.set_shader_parameter(&"rim_top_y", top)


func set_rim(strength: float, colour: Color = Color(0.3, 0.36, 0.42), power: float = 2.2) -> void:
	if material != null:
		material.set_shader_parameter(&"rim_power", power)
		material.set_shader_parameter(&"rim_strength", strength)
		material.set_shader_parameter(&"rim_colour", Vector3(colour.r, colour.g, colour.b))


## Draws only what is inside the box `low` to `high` in the frame of `frame` (a node: the house); the frame's own transform is read every time `refresh_clip` is called.
func set_clip(frame: Node3D, low: Vector3, high: Vector3) -> void:
	_frame = frame
	if material != null:
		material.set_shader_parameter(&"clip_on", true)
		material.set_shader_parameter(&"clip_min", low)
		material.set_shader_parameter(&"clip_max", high)
	refresh_clip()


func refresh_clip() -> void:
	if material != null and _frame != null and is_instance_valid(_frame) and _frame.is_inside_tree():
		material.set_shader_parameter(&"frame_inverse", _frame.global_transform.affine_inverse())


var _frame: Node3D = null
