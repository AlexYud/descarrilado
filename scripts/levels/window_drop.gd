extends Node3D
class_name WindowDrop

## Sophia, dropped on a rope past the signal tower's east window: the one thing the third shutter's flash shows (`TowerCameraSequence._final_vision`). It replaces the hanging body far off in the forest
## (2026-12-06: `ForestApparition`, removed): nothing is out there before; in the flash a body falls from above the window, close outside the glass, and stops dead at the end of its rope, in front of her.
##
## Built hidden when she stands at the window (`build`), from:
##   - the rigged silhouette (`SilhouetteFigure`, pose `hanging`, re-posed here: `_pose_body`), flat black (unshaded: no light shows its face or its low-poly body), FACING her (`TURN`: a slight three-quarter
##     turn at most), with a faint near-neutral rim kept below the neck (`SilhouetteFigure.set_rim_top`: the head is black). The pose (2026-12-06, second pass): the head bent hard over to one side and a
##     little forward (`HANG_EULER`), the shoulders dropped and rolled forward unevenly, the arms hanging by gravity at the sides and a little in front, the elbows loose, the hands down, the legs not
##     a pair and the toes pointing down. The arms are AIMED (`_aim`: each arm bone turned so that it points along a direction in the figure's frame, `ARM_HANG`), not given Euler angles: the model's
##     rest pose is an A-pose (the upper arm already 27 degrees down) with every bone's rest axes the figure's own (+X its left, +Y up, +Z its front), so the old angles (`_pose_hanging` 70, `loll`
##     52 to 72, over that slope) took each arm past the vertical and, with the spine's forward bend and a positive X turn, BEHIND the back (the hands met 0.2 m behind the spine);
##   - the same rope as before: a knot under the ear, a noose round the neck and the rope straight up out of the picture (it falls with her and is taut when it catches);
##   - one cold light (`lamp`) out past her, low, lighting the trees and the air beyond (and a pale glow, `mist`, behind her waist: the shoulders and the hanging arms are cut out against it, the head higher up against darker air, a shape rather than a model): she is a black shape against them, with no light on her front;
## all of it on one pivot (`rig`) at the top of the rope, so that the residual swing is a pendulum from there and the twist is about the rope.
##
## **The drop** (`drop`, under the flash): from `drop_height` metres above where it is caught (all of it above the top of the picture: the feet are the first thing seen), down to it in `drop_seconds`,
## coming in already fast and still accelerating (`FALL_START_SHARE`), and closing on the glass as it falls (`APPROACH`: it looms); the arms loose, the forearms trailing up, and the knees drawn up as it falls
## (`ARM_FALL`, `FALL_EULER`). Then the rope: a hard stop with a short downward jolt and rebound (`JOLT_*`), the arms whipping down and forward past where they hang and the shoulders dropping
## (`FOLLOW_*`), the head snapped further over (`HEAD_SNAP_*`), a small swing on toward the window (`SWING_*`: the pendulum from the rope's top) and a little twist, all of it gone within half a second.
## Authored curves on the pivot and on the bones: no physics.
## `caught` is true from the frame the rope catches it. `conceal` hides everything (in the dark: the caller puts the light out first).

## How far it is turned from facing her (degrees about the rope): a slight three-quarter turn.
const TURN: float = 12.0
## The model's pelvis to the neck (metres).
const NECK_ABOVE_PELVIS: float = 0.62
## The body as it hangs (degrees, Euler in each bone's frame, which at rest is the figure's: +X its left, +Y up, +Z its front): the pelvis and the upper back a little forward and curved toward the knot's
## side; the neck and the head bent hard over to her right (away from the knot) and down, the face turned down after them; the left shoulder (the knot's side) held up a touch, the right one dropped,
## both rolled forward; the left knee bent a little, the right leg straighter and turned in, the toes pointing down by different amounts.
const HANG_EULER: Dictionary = {
	"Hips": Vector3(3.0, 0.0, 0.0), "Spine": Vector3(4.0, 0.0, -1.0), "Spine1": Vector3(5.0, 0.0, -2.0), "Spine2": Vector3(5.0, 0.0, -2.0),
	"Neck": Vector3(12.0, -6.0, 22.0), "Head": Vector3(16.0, -10.0, 20.0),
	"LeftShoulder": Vector3(0.0, -10.0, 3.0), "RightShoulder": Vector3(0.0, 12.0, 9.0),
	"LeftUpLeg": Vector3(-6.0, 0.0, -2.0), "LeftLeg": Vector3(12.0, 0.0, 0.0), "LeftFoot": Vector3(48.0, 0.0, 0.0),
	"RightUpLeg": Vector3(-1.0, 6.0, 3.0), "RightLeg": Vector3(4.0, 0.0, 0.0), "RightFoot": Vector3(62.0, 8.0, 0.0),
}
## Falling, added over `HANG_EULER` (at the fall's weight): the head carried up a little, the shoulders up, the knees drawn up.
const FALL_EULER: Dictionary = {
	"Neck": Vector3(-6.0, 0.0, -8.0), "Head": Vector3(-6.0, 0.0, -6.0),
	"LeftShoulder": Vector3(0.0, 0.0, 10.0), "RightShoulder": Vector3(0.0, 0.0, -10.0),
	"LeftUpLeg": Vector3(-14.0, 0.0, -4.0), "LeftLeg": Vector3(24.0, 0.0, 0.0), "RightUpLeg": Vector3(-8.0, 0.0, 4.0), "RightLeg": Vector3(16.0, 0.0, 0.0),
}
## The arms, as directions in the figure's frame (gravity's, whatever the spine does): hanging (the upper arms down at the sides and a little forward, the forearms more forward (the elbows loose), the hands
## down; the right arm a little further in front and more bent than the left), and in the fall loose and trailing: the upper arms out and down, the elbows bent, the forearms and the hands carried up
## and OUT after them by the air (out, not forward: swinging down to hang at the catch they pass the sides, not reach for the glass) (never the model's spread rest pose, which would show it for what it is).
const ARM_HANG: Dictionary = {
	"LeftArm": Vector3(0.15, -1.0, 0.12), "LeftForeArm": Vector3(0.06, -1.0, 0.32), "LeftHand": Vector3(0.02, -1.0, 0.22),
	"RightArm": Vector3(-0.1, -1.0, 0.16), "RightForeArm": Vector3(-0.03, -1.0, 0.42), "RightHand": Vector3(0.0, -1.0, 0.3),
}
const ARM_FALL: Dictionary = {
	"LeftArm": Vector3(0.65, -0.72, 0.12), "LeftForeArm": Vector3(0.7, 0.25, 0.2), "LeftHand": Vector3(0.55, 0.5, 0.15),
	"RightArm": Vector3(-0.55, -0.78, 0.18), "RightForeArm": Vector3(-0.6, 0.1, 0.35), "RightHand": Vector3(-0.45, 0.35, 0.3),
}
## The arm bones in the order they are aimed (each after its parent), and the bone each one points at (the hands have none: no fingers in this rig; a hand points on along its forearm at rest).
const ARM_CHAIN: Array[String] = ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]
const ARM_TIP: Dictionary = {"LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "LeftHand": "", "RightArm": "RightForeArm", "RightForeArm": "RightHand", "RightHand": ""}
## How long the rope is above the knot (it goes up out of the picture: the window's head is about 0.3 m over the knot).
const ROPE_ABOVE_KNOT: float = 2.6
const ROPE: Color = Color(0.34, 0.29, 0.22)
const ROPE_RADIUS: float = 0.017
const NOOSE_RADIUS: float = 0.072
## The fall: the share of its distance covered at a steady speed (the rest is gravity's): it comes in already fast, and is fastest as the rope catches it.
const FALL_START_SHARE: float = 0.4
## How much farther from the window it is as it starts to fall (metres): it closes on the glass as it comes down.
const APPROACH: float = 0.3
## The rope's catch: how far it jolts on down (metres), how fast it rebounds (Hz) and how quickly that dies (seconds).
const JOLT_DEPTH: float = 0.1
const JOLT_HZ: float = 4.5
const JOLT_DECAY: float = 0.09
## The swing on toward the window from the rope's top (degrees at its most, and when that is, seconds after the catch), and the twist about the rope (degrees, Hz, seconds).
const SWING_DEGREES: float = 2.6
const SWING_PEAK: float = 0.14
const TWIST_DEGREES: float = 5.0
const TWIST_HZ: float = 1.1
const TWIST_DECAY: float = 0.3
## The limbs at the catch: the fall's float gone this fast (seconds), the arms whipped forward (a share of their length, at its most `FOLLOW_PEAK` s after) and the shoulders dropped (degrees), the head
## snapped further over (degrees, at its most `HEAD_SNAP_PEAK` s after).
const LIMB_SETTLE: float = 0.05
const FOLLOW_FORWARD: float = 0.2
const FOLLOW_PEAK: float = 0.08
const FOLLOW_SHOULDER: float = 8.0
const HEAD_SNAP_DEGREES: float = 10.0
const HEAD_SNAP_PEAK: float = 0.05
## The light: its colour (a near-neutral cold), how far it reaches, and where it is (metres past her along the line from the window, and below her chest).
const LAMP_COLOUR: Color = Color(0.84, 0.87, 0.92)
const LAMP_RANGE: float = 9.0
const LAMP_BEYOND: float = 3.2
const LAMP_BELOW: float = 0.6
const MIST_SIZE: float = 3.2
const MIST_STRENGTH: float = 0.34

var figure: SilhouetteFigure = null
var rig: Node3D = null
var lamp: OmniLight3D = null
var mist: MeshInstance3D = null
var mist_material: StandardMaterial3D = null
## Where the rope's top is when it has caught her (world), and the knot then.
var rope_top: Vector3 = Vector3.ZERO
var knot: Vector3 = Vector3.ZERO
var drop_height: float = 2.1
var drop_seconds: float = 0.17
var caught: bool = false
var dropping: bool = false

var _full_light: float = 6.0
var _clock: float = 0.0
var _flat: Vector3 = Vector3.FORWARD
var _across: Vector3 = Vector3.RIGHT


## Builds it, hidden: `eye` and `forward` (her eye and the way she looks, out of the window); the body `distance` metres ahead of the eye and `lateral` to the side (negative: left), its neck
## `neck_above_eye` over the eye's height when the rope has caught it, falling from `height` metres above that in `seconds`.
func build(eye: Vector3, forward: Vector3, distance: float, lateral: float, neck_above_eye: float, height: float, seconds: float) -> void:
	drop_height = maxf(height, 0.1)
	drop_seconds = maxf(seconds, 0.05)
	_flat = Vector3(forward.x, 0.0, forward.z).normalized()
	_across = _flat.cross(Vector3.UP)
	# (Turned a little to its own right (her left), its left shoulder the nearer; the head falls the other way from the knot, toward her left, clear of the window's post.)
	var side: float = -1.0
	var body_at: Vector3 = eye + _flat * distance + _across * lateral
	var pelvis_y: float = eye.y + neck_above_eye - NECK_ABOVE_PELVIS
	rig = Node3D.new()
	rig.name = "Rig"
	add_child(rig)
	rig.global_transform = Transform3D(Basis.IDENTITY, Vector3(body_at.x, pelvis_y + NECK_ABOVE_PELVIS + ROPE_ABOVE_KNOT, body_at.z))
	figure = SilhouetteFigure.new()
	figure.name = "Figure"
	figure.pose = &"hanging"
	rig.add_child(figure)
	# As it hangs, caught: where the knot is is taken from this.
	_pose_body(0.0, 0.0, 0.0)
	var facing: Basis = Basis.looking_at(_flat, Vector3.UP) * Basis(Vector3.UP, deg_to_rad(TURN * side))
	figure.global_transform = Transform3D(facing, Vector3(body_at.x, pelvis_y, body_at.z))
	# The knot under the ear; the body moved (level) so that the knot is right under the rope.
	knot = _knot_point()
	figure.global_position += Vector3(body_at.x - knot.x, 0.0, body_at.z - knot.z)
	knot = _knot_point()
	rope_top = Vector3(knot.x, knot.y + ROPE_ABOVE_KNOT, knot.z)
	var figure_at: Transform3D = figure.global_transform
	rig.global_position = rope_top
	figure.global_transform = figure_at
	var hemp: StandardMaterial3D = StandardMaterial3D.new()
	hemp.albedo_color = ROPE
	hemp.roughness = 1.0
	_limb(rope_top, knot, ROPE_RADIUS, ROPE_RADIUS, hemp)
	_noose(hemp)
	figure.set_rim(0.16, Color(0.28, 0.3, 0.32), 3.5)
	figure.set_rim_top(_bone_world("Neck").y + 0.02)
	figure.material.render_priority = 1
	# The light past her, low, and the glow behind her waist: what she is seen against. Nothing lights her front.
	lamp = OmniLight3D.new()
	lamp.name = "Flash"
	lamp.light_color = LAMP_COLOUR
	lamp.light_energy = 0.0
	lamp.omni_range = LAMP_RANGE
	lamp.omni_attenuation = 1.2
	lamp.light_specular = 0.2
	lamp.light_volumetric_fog_energy = 0.0
	lamp.shadow_enabled = false
	add_child(lamp)
	lamp.global_position = Vector3(body_at.x, pelvis_y + NECK_ABOVE_PELVIS - LAMP_BELOW, body_at.z) + _flat * LAMP_BEYOND
	_make_mist(Vector3(body_at.x, pelvis_y + 0.1, body_at.z) + _flat * 2.4 - _across * side * 0.15, MIST_SIZE)
	_pose_at(0.0)
	visible = false


## The point the rope has caught her at, now (the chest: what is in the middle of the picture), for the tests.
func chest() -> Vector3:
	return _bone_world("Spine2")


## Shown, under the flash, and falling: the whole fall and the catch run on its own clock from here.
func drop(energy: float) -> void:
	visible = true
	set_light(energy)
	_clock = 0.0
	caught = false
	dropping = true
	_pose_at(0.0)


## The cold light's strength (0: out), and the glow with it.
func set_light(energy: float) -> void:
	if lamp != null:
		lamp.light_energy = energy
	if mist_material != null:
		mist_material.albedo_color.a = clampf(energy / _full_light, 0.0, 1.0) * MIST_STRENGTH


## Gone, in the dark: the light is put out first (the caller fades it) and then everything is hidden.
func conceal() -> void:
	set_light(0.0)
	dropping = false
	visible = false


func _process(delta: float) -> void:
	if not dropping or rig == null:
		return
	_clock += delta
	_pose_at(_clock)


## Everything at `t` seconds after the drop began: the fall, then the catch and what is left of the motion.
func _pose_at(t: float) -> void:
	var drop_y: float = 0.0
	var out: float = 0.0
	var swing: float = 0.0
	var twist: float = 0.0
	var fall: float = 1.0
	var follow: float = 0.0
	var snap: float = 0.0
	if t < drop_seconds:
		var p: float = clampf(t / drop_seconds, 0.0, 1.0)
		drop_y = drop_height * (1.0 - (FALL_START_SHARE * p + (1.0 - FALL_START_SHARE) * p * p))
		out = APPROACH * (1.0 - p)
	else:
		if not caught:
			caught = true
		var s: float = t - drop_seconds
		# The rope: on down a little past the point, back up, and still.
		drop_y = -JOLT_DEPTH * exp(-s / JOLT_DECAY) * sin(TAU * JOLT_HZ * s)
		# On toward the glass (negative: toward her) and back; a little twist.
		swing = -SWING_DEGREES * _pulse(s, SWING_PEAK)
		twist = TWIST_DEGREES * exp(-s / TWIST_DECAY) * sin(TAU * TWIST_HZ * s)
		fall = exp(-s / LIMB_SETTLE)
		follow = _pulse(s, FOLLOW_PEAK)
		snap = _pulse(s, HEAD_SNAP_PEAK)
	rig.global_transform = Transform3D(Basis(_across, deg_to_rad(swing)) * Basis(Vector3.UP, deg_to_rad(twist)), rope_top + Vector3.UP * drop_y + _flat * out)
	_pose_body(fall, follow, snap)


## 0 at `s` 0, 1 at `peak`, dying away after it.
func _pulse(s: float, peak: float) -> float:
	return (s / peak) * exp(1.0 - s / peak)


## The whole body: `HANG_EULER` (with `FALL_EULER` at `fall`, the shoulders dropped by `follow` and the head snapped over by `snap`), then the arms aimed between hanging and trailing (`fall`), whipped
## forward by `follow`.
func _pose_body(fall: float, follow: float, snap: float) -> void:
	var sk: Skeleton3D = figure.skeleton
	for bone_name: String in HANG_EULER:
		var degrees: Vector3 = (HANG_EULER[bone_name] as Vector3) + (FALL_EULER.get(bone_name, Vector3.ZERO) as Vector3) * fall
		if bone_name == "LeftShoulder":
			degrees.z -= FOLLOW_SHOULDER * follow
		elif bone_name == "RightShoulder":
			degrees.z += FOLLOW_SHOULDER * follow
		elif bone_name == "Neck":
			degrees.z += HEAD_SNAP_DEGREES * 0.6 * snap
		elif bone_name == "Head":
			degrees.z += HEAD_SNAP_DEGREES * 0.4 * snap
		var bone: int = sk.find_bone(SilhouetteFigure.PREFIX + bone_name)
		if bone >= 0:
			sk.set_bone_pose_rotation(bone, Basis.from_euler(degrees * (PI / 180.0)).get_rotation_quaternion())
	for bone_name: String in ARM_CHAIN:
		var direction: Vector3 = (ARM_HANG[bone_name] as Vector3).normalized().lerp((ARM_FALL[bone_name] as Vector3).normalized(), fall) + Vector3(0.0, 0.0, FOLLOW_FORWARD * follow)
		_aim(bone_name, direction)


## Turns the bone `bone_name` so that it points (from its joint to `ARM_TIP`'s) along `direction` in the figure's frame: the shortest turn from its rest direction (the rest axes are the figure's), made
## local to its parent as posed now.
func _aim(bone_name: String, direction: Vector3) -> void:
	var sk: Skeleton3D = figure.skeleton
	var bone: int = sk.find_bone(SilhouetteFigure.PREFIX + bone_name)
	var parent: int = sk.get_bone_parent(bone)
	if bone < 0 or parent < 0 or direction.length() < 0.001:
		return
	var tip: int = sk.find_bone(SilhouetteFigure.PREFIX + str(ARM_TIP[bone_name])) if str(ARM_TIP[bone_name]) != "" else -1
	var rest: Vector3 = (sk.get_bone_global_rest(tip).origin - sk.get_bone_global_rest(bone).origin) if tip >= 0 else (sk.get_bone_global_rest(bone).origin - sk.get_bone_global_rest(parent).origin)
	rest = rest.normalized()
	var parent_turn: Quaternion = sk.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, parent_turn.inverse() * Quaternion(rest, direction.normalized()))


## The bone `bone_name`'s origin in the world (the posed figure).
func _bone_world(bone_name: String) -> Vector3:
	var skeleton: Skeleton3D = figure.skeleton
	var bone: int = skeleton.find_bone(SilhouetteFigure.PREFIX + bone_name)
	if bone < 0:
		return figure.global_position + Vector3.UP * NECK_ABOVE_PELVIS
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


## Where the knot sits: at the top of the neck, under the ear on the side away from where the head has fallen (the rope pulls up on that side), a little behind.
func _knot_point() -> Vector3:
	var neck: Vector3 = _bone_world("Neck")
	var head: Vector3 = _bone_world("Head")
	var right: Vector3 = figure.global_basis.x.normalized()
	var lean: float = signf((head - neck).dot(right))
	if lean == 0.0:
		lean = 1.0
	var back: Vector3 = -figure.global_basis.z.normalized()
	return head.lerp(neck, 0.2) - right * lean * NOOSE_RADIUS * 0.9 + back * 0.02 + Vector3.UP * 0.03


## The noose: a loop of the same rope round the neck, tilted up toward the knot, and the knot itself, a thick wrap (on the rig: they move with her).
func _noose(hemp: Material) -> void:
	var neck: Vector3 = _bone_world("Neck").lerp(_bone_world("Head"), 0.45)
	var loop: TorusMesh = TorusMesh.new()
	loop.inner_radius = NOOSE_RADIUS - ROPE_RADIUS * 1.6
	loop.outer_radius = NOOSE_RADIUS
	loop.rings = 16
	loop.ring_segments = 6
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.name = "Noose"
	ring.mesh = loop
	ring.material_override = hemp
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(ring)
	var middle: Vector3 = Vector3(neck.x, (neck.y + knot.y) * 0.5 - 0.02, neck.z)
	var to_knot: Vector3 = knot - middle
	var flat_to_knot: Vector3 = Vector3(to_knot.x, 0.0, to_knot.z)
	var tilt_axis: Vector3 = Vector3.UP.cross(flat_to_knot).normalized() if flat_to_knot.length() > 0.001 else Vector3.RIGHT
	ring.global_transform = Transform3D(Basis(tilt_axis, deg_to_rad(-28.0)), middle + flat_to_knot.normalized() * 0.005)
	var knot_mesh: CylinderMesh = CylinderMesh.new()
	knot_mesh.top_radius = ROPE_RADIUS * 1.9
	knot_mesh.bottom_radius = ROPE_RADIUS * 2.1
	knot_mesh.height = 0.07
	knot_mesh.radial_segments = 6
	knot_mesh.rings = 1
	var tie: MeshInstance3D = MeshInstance3D.new()
	tie.name = "Knot"
	tie.mesh = knot_mesh
	tie.material_override = hemp
	tie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(tie)
	tie.global_position = knot + Vector3.DOWN * 0.01


## A rope (a cylinder) from `from` to `to` (world), on the rig.
func _limb(from: Vector3, to: Vector3, radius_from: float, radius_to: float, material: Material) -> void:
	var length: float = from.distance_to(to)
	if length < 0.01:
		return

	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.bottom_radius = radius_from
	mesh.top_radius = radius_to
	mesh.height = length
	mesh.radial_segments = 6
	mesh.rings = 1
	var limb: MeshInstance3D = MeshInstance3D.new()
	limb.name = "Rope"
	limb.mesh = mesh
	limb.material_override = material
	limb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(limb)
	var up: Vector3 = (to - from).normalized()
	var axis: Vector3 = Vector3.UP.cross(up)
	var turn: Basis = Basis.IDENTITY
	if axis.length() > 0.0001:
		turn = Basis(axis.normalized(), Vector3.UP.angle_to(up))
	elif up.y < 0.0:
		turn = Basis(Vector3.RIGHT, PI)
	limb.global_transform = Transform3D(turn, (from + to) * 0.5)


## The pale glow the light makes in the air behind her, a soft round billboard: what makes the black shape readable. Depth-tested; drawn before the figure.
func _make_mist(at: Vector3, size: float) -> void:
	var glow: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in 128:
		for x: int in 128:
			var d: float = Vector2(float(x) - 63.5, float(y) - 63.5).length() / 64.0
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			glow.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	mist_material = StandardMaterial3D.new()
	mist_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mist_material.disable_fog = true
	mist_material.render_priority = -1
	mist_material.albedo_texture = ImageTexture.create_from_image(glow)
	mist_material.albedo_color = Color(0.4, 0.43, 0.45, 0.0)
	mist = MeshInstance3D.new()
	mist.name = "Mist"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	mist.mesh = quad
	mist.material_override = mist_material
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
	mist.global_position = at
