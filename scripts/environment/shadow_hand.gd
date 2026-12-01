extends Node3D
class_name ShadowHand

## The project's rigged basic model (`basic_model_rigged.tscn`) reduced to one arm: its left arm and hand, drawn as a pure black silhouette (unlit, no fog) and faded out at the shoulder, so that
## nothing of the body, the head or the other arm is ever seen. Used for the hand that comes through the signal tower's window (`TowerCameraSequence`). The model's hand is a modelled hand (flat, four
## fingers and a thumb, no finger bones), so it is not posed: the whole arm is placed. `arm_scale` makes it longer than a person's (a little wrong).
##
## Its own frame (the same as `ReachingArm`'s): the wrist at the origin, the fingers reach along -Z, the back of the hand is up (+Y), the thumb on +X, the forearm and arm run back along +Z. No collision, no light.

const MODEL: String = "res://assets/models/characters/basic_model/basic_model_rigged.tscn"
const PREFIX: String = "mixamorig_"

const SHADER_CODE: String = """
shader_type spatial;
render_mode blend_mix, unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_opaque;

uniform vec3 wrist = vec3(0.0);
uniform vec3 back = vec3(0.0, 0.0, 1.0);
uniform float cut_start = 0.5;
uniform float cut_end = 0.65;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float behind = dot(world_position - wrist, back);
	ALBEDO = vec3(0.012, 0.012, 0.016);
	ALPHA = 1.0 - smoothstep(cut_start, cut_end, behind);
}
"""

## How much longer than the model's own arm (1 is the model's).
@export var arm_scale: float = 1.3

## The distance from the wrist to the fingertips (metres, at this scale), and the arm's visible length behind the wrist.
var hand_length: float = 0.0
var arm_length: float = 0.0

var _material: ShaderMaterial = null


func _ready() -> void:
	if get_child_count() == 0:
		build()


func build() -> void:
	for child: Node in get_children():
		child.free()

	var model: Node3D = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(model)
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	var hand: int = skeleton.find_bone(PREFIX + "LeftHand")
	var shoulder: int = skeleton.find_bone(PREFIX + "LeftArm")
	var in_model: Transform3D = model.global_transform.affine_inverse() * skeleton.global_transform
	var wrist_at: Vector3 = in_model * skeleton.get_bone_global_rest(hand).origin
	var shoulder_at: Vector3 = in_model * skeleton.get_bone_global_rest(shoulder).origin
	arm_length = wrist_at.distance_to(shoulder_at) * arm_scale
	# Its left arm reaches along the model's +X with the thumb on +Z and the back of the hand up: turned a quarter about Y that is this frame (fingers -Z, thumb +X).
	@warning_ignore("shadowed_variable_base_class")
	var basis: Basis = Basis(Vector3.UP, deg_to_rad(90.0)) * Basis.from_scale(Vector3.ONE * arm_scale)
	model.transform = Transform3D(basis, -(basis * wrist_at))
	hand_length = 0.2 * arm_scale

	var shader: Shader = Shader.new()
	shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter(&"cut_start", arm_length * 0.8)
	_material.set_shader_parameter(&"cut_end", arm_length + 0.04)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.material_override = _material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.extra_cull_margin = 2.0


func _process(_delta: float) -> void:
	if _material != null:
		_material.set_shader_parameter(&"wrist", global_position)
		_material.set_shader_parameter(&"back", global_basis * Vector3(0.0, 0.0, 1.0))
