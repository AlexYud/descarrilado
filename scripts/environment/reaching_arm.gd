extends Node3D
class_name ReachingArm

## A forearm ending in an open, reaching hand with fingers, built in code (the project's rigged mannequin has no fingers). Two uses, both
## brief and never a character: the black arm that comes through the signal tower's window at Juliana (`shadow` true: a matte silhouette
## that takes no fog, with fingers a little too long), and the pale arm in the Polaroid of that window (staged only when the picture is
## made).
##
## Its own frame: the wrist is at the origin, the fingers reach along -Z, the back of the hand is up (+Y), the thumb on +X (a left hand;
## scale x by -1 for a right one), and the forearm runs back along +Z for `forearm_length`. All lengths in metres, an adult's.
## No collision, no light, no saved state.

## A silhouette (near-black, matte, no fog) or skin.
@export var shadow: bool = true
@export var skin_colour: Color = Color(0.78, 0.6, 0.5)
@export var shadow_colour: Color = Color(0.012, 0.012, 0.016)
## 1 is a hand's own proportions; the shadow's fingers are longer.
@export var finger_scale: float = 1.0
## How far the fingers are spread (degrees between neighbours) and curled (0 flat, 1 a claw closing).
@export var spread_degrees: float = 13.0
@export_range(0.0, 1.0, 0.01) var curl: float = 0.3
@export var forearm_length: float = 0.3
## The forearm goes on, as an upper arm, this much farther (0: none), bent `elbow_degrees` at the elbow (about X: positive bends it down).
@export var upper_arm_length: float = 0.0
@export var elbow_degrees: float = 35.0

## The four fingers' first joints and the thumb's (so that a scene can close the hand).
var finger_joints: Array[Node3D] = []
var material: Material = null

const FINGER_BASES: Array[Vector3] = [Vector3(-0.031, 0.0, -0.088), Vector3(-0.011, 0.0, -0.096), Vector3(0.01, 0.0, -0.094), Vector3(0.029, 0.0, -0.084)]
const FINGER_LENGTHS: Array[float] = [0.062, 0.082, 0.09, 0.08]
const FINGER_RADIUS: float = 0.0085


func _ready() -> void:
	if get_child_count() == 0:
		build()


## Builds it (again, if it was built).
func build() -> void:
	for child: Node in get_children():
		child.free()
	finger_joints.clear()
	material = _make_material()

	# The forearm: from the wrist back to the elbow, thicker toward the elbow.
	_tapered("Forearm", Vector3(0.0, 0.0, 0.012), Vector3(0.0, 0.004, forearm_length), 0.026, 0.04, self)
	_ball("WristBone", Vector3(0.022, 0.006, 0.01), Vector3(0.014, 0.012, 0.016), self)
	if upper_arm_length > 0.0:
		var elbow: Node3D = Node3D.new()
		elbow.name = "Elbow"
		elbow.position = Vector3(0.0, 0.004, forearm_length)
		elbow.rotation_degrees = Vector3(-elbow_degrees, 0.0, 0.0)
		add_child(elbow)
		_ball("ElbowJoint", Vector3.ZERO, Vector3(0.043, 0.043, 0.043), elbow)
		_tapered("UpperArm", Vector3.ZERO, Vector3(0.0, 0.0, upper_arm_length), 0.042, 0.05, elbow)

	# The hand: a flat palm, a heel, the knuckles.
	_ball("Palm", Vector3(0.0, 0.0, -0.048), Vector3(0.044, 0.014, 0.05), self)
	_ball("Heel", Vector3(0.004, -0.002, -0.012), Vector3(0.032, 0.015, 0.024), self)
	for i: int in FINGER_BASES.size():
		_ball("Knuckle%d" % i, FINGER_BASES[i] + Vector3(0.0, 0.004, 0.004), Vector3(0.0105, 0.0095, 0.011), self)

	# Four fingers of three bones each, fanned out from the middle one and curled a little more toward their tips.
	for i: int in FINGER_BASES.size():
		var yaw: float = (float(i) - 1.6) * spread_degrees
		_finger("Finger%d" % i, FINGER_BASES[i], yaw, FINGER_LENGTHS[i] * finger_scale, FINGER_RADIUS, [0.45, 0.3, 0.25], curl * 62.0)
	# The thumb, out to the side from the heel of the hand, two bones.
	_finger("Thumb", Vector3(0.036, -0.004, -0.03), -52.0 - spread_degrees, 0.066 * finger_scale, FINGER_RADIUS * 1.2, [0.55, 0.45], curl * 40.0, -28.0)


func _finger(finger_name: String, at: Vector3, yaw_degrees: float, length: float, radius: float, shares: Array, curl_degrees: float, roll_degrees: float = 0.0) -> void:
	var joint: Node3D = Node3D.new()
	joint.name = finger_name
	joint.position = at
	# (Fingers reach along -Z: a positive yaw about Y turns -Z toward -X, the little finger's side.)
	joint.rotation_degrees = Vector3(-curl_degrees, -yaw_degrees, roll_degrees)
	add_child(joint)
	finger_joints.append(joint)
	var parent: Node3D = joint
	var thickness: float = radius
	for bone: int in shares.size():
		var bone_length: float = length * float(shares[bone])
		_tapered("Bone%d" % bone, Vector3.ZERO, Vector3(0.0, 0.0, -bone_length), thickness, thickness * 0.86, parent)
		_ball("Joint%d" % bone, Vector3(0.0, 0.0, -bone_length), Vector3.ONE * thickness * 0.9, parent)
		if bone < shares.size() - 1:
			var next: Node3D = Node3D.new()
			next.name = "Bend%d" % bone
			next.position = Vector3(0.0, 0.0, -bone_length)
			next.rotation_degrees = Vector3(-curl_degrees * 1.15, 0.0, 0.0)
			parent.add_child(next)
			parent = next
			thickness *= 0.86


func _make_material() -> Material:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.roughness = 1.0
	made.metallic_specular = 0.0
	if shadow:
		made.albedo_color = shadow_colour
		made.disable_fog = true
		made.disable_receive_shadows = true
	else:
		made.albedo_color = skin_colour
		made.roughness = 0.7
	return made


## A round bar from `from` to `to` (in `parent`'s frame), `radius_from` thick at its start and `radius_to` at its end.
func _tapered(part_name: String, from: Vector3, to: Vector3, radius_from: float, radius_to: float, parent: Node3D) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.height = from.distance_to(to)
	mesh.bottom_radius = radius_from
	mesh.top_radius = radius_to
	mesh.radial_segments = 10
	mesh.rings = 1
	var part: MeshInstance3D = MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var along: Vector3 = (to - from).normalized()
	var side: Vector3 = along.cross(Vector3.UP if absf(along.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT).normalized()
	part.transform = Transform3D(Basis(side, along, side.cross(along)), (from + to) * 0.5)
	parent.add_child(part)
	return part


func _ball(part_name: String, at: Vector3, half_size: Vector3, parent: Node3D) -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var part: MeshInstance3D = MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	part.transform = Transform3D(Basis.from_scale(half_size), at)
	parent.add_child(part)
	return part
