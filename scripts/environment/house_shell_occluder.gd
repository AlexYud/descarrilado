extends OccluderInstance3D
class_name HouseShellOccluder

## An occluder made of a building's own surfaces, not of stand-in boxes: the triangles of the meshes in `surfaces`, where they stand in the
## scene, put into an `ArrayOccluder3D` as the node becomes ready. For Juliana's house (`chapter_01_town.tscn`) they are its shell's walls,
## floor and ceiling, in which the bedroom's window and its doorway are openings: from the bedroom the walls hide the town behind them from
## the viewport, while what the window shows is still drawn. That only happens where the viewport's occlusion culling is on (see
## `Chapter01Town.occlusion_culling`; the project setting stays off). The occluder draws nothing and changes no light or shadow.
## Made from the meshes each time the scene starts, so it follows the house whenever the house is rebuilt (`JulianaHouseBuilder`).

## The meshes whose faces make the occluder (from this node). Only fixed, opaque surfaces belong here: never a door or a window.
@export var surfaces: Array[NodePath] = []


func _ready() -> void:
	rebuild()


## Makes the occluder again from `surfaces` as they stand now, in this node's own space. Returns the number of triangles.
func rebuild() -> int:
	var vertices: PackedVector3Array = PackedVector3Array()
	var to_here: Transform3D = global_transform.affine_inverse()
	for path: NodePath in surfaces:
		var source: MeshInstance3D = get_node_or_null(path) as MeshInstance3D
		if source == null or source.mesh == null:
			push_warning("HouseShellOccluder: no mesh at %s." % path)
			continue

		var into: Transform3D = to_here * source.global_transform
		for corner: Vector3 in source.mesh.get_faces():
			vertices.append(into * corner)

	var indices: PackedInt32Array = PackedInt32Array()
	indices.resize(vertices.size())
	for i: int in vertices.size():
		indices[i] = i

	var shape: ArrayOccluder3D = ArrayOccluder3D.new()
	shape.set_arrays(vertices, indices)
	occluder = shape
	return int(vertices.size() / 3.0)
