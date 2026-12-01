class_name GestureCurve
extends RefCounted

## A small keyframed curve for authored first-person gestures (sitting, standing, bending to the firewood): a list of keys `[time, value]` or `[time, value, stiffness]` and a smooth value at any time between them.
## It is a cubic Hermite spline through the keys whose tangents come from the neighbouring keys, so the motion keeps its speed through a key and never stops dead at one, unless that is asked for: a key's
## `stiffness` is 1 by default (a smooth pass) and 0 for a place where the body really comes to rest (a pause, the end of a movement), anything between for a soft one. The values are `Vector3`s (use one channel
## for a number, several for an offset): the owner reads as many curves as it needs at the same time `t`.
##
## Nothing here knows about the player: the owner (`CampWaiting`, `CampLife`) turns the values into the movement controller's gesture offsets and the view's angles, so the timing lives in the key lists, where it can
## be tuned, not in a chain of tweens.

var times: PackedFloat32Array = PackedFloat32Array()
var values: Array[Vector3] = []
var stiffness: PackedFloat32Array = PackedFloat32Array()


## `keys`: `[[t, Vector3], [t, Vector3, stiffness], ...]` with rising times.
static func make(keys: Array) -> GestureCurve:
	var curve: GestureCurve = GestureCurve.new()
	for key: Array in keys:
		curve.times.append(float(key[0]))
		curve.values.append(key[1] as Vector3)
		curve.stiffness.append(float(key[2]) if key.size() > 2 else 1.0)
	return curve


## The scalar curve of `[[t, float], ...]`.
static func scalar(keys: Array) -> GestureCurve:
	var vector_keys: Array = []
	for key: Array in keys:
		var converted: Array = [key[0], Vector3(float(key[1]), 0.0, 0.0)]
		if key.size() > 2:
			converted.append(key[2])
		vector_keys.append(converted)
	return make(vector_keys)


func duration() -> float:
	return times[times.size() - 1] if not times.is_empty() else 0.0


## The value at `t` (held at the first key before it and at the last after it).
func sample(t: float) -> Vector3:
	var count: int = times.size()
	if count == 0:
		return Vector3.ZERO

	if t <= times[0] or count == 1:
		return values[0]

	if t >= times[count - 1]:
		return values[count - 1]

	var i: int = 0
	while i < count - 2 and t > times[i + 1]:
		i += 1

	var t0: float = times[i]
	var t1: float = times[i + 1]
	var span: float = maxf(t1 - t0, 0.0001)
	var u: float = (t - t0) / span
	var m0: Vector3 = _tangent(i) * span
	var m1: Vector3 = _tangent(i + 1) * span
	var u2: float = u * u
	var u3: float = u2 * u
	return (
		values[i] * (2.0 * u3 - 3.0 * u2 + 1.0)
		+ m0 * (u3 - 2.0 * u2 + u)
		+ values[i + 1] * (-2.0 * u3 + 3.0 * u2)
		+ m1 * (u3 - u2)
	)


## The velocity through key `i`: the slope between its neighbours, softened to nothing where the key asks to come to rest.
func _tangent(i: int) -> Vector3:
	var count: int = times.size()
	if i <= 0 or i >= count - 1:
		return Vector3.ZERO

	var slope: Vector3 = (values[i + 1] - values[i - 1]) / maxf(times[i + 1] - times[i - 1], 0.0001)
	return slope * clampf(stiffness[i], 0.0, 1.0)
