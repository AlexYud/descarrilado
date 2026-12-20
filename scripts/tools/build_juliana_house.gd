extends Node

## Bakes Juliana's house (`JulianaHouseBuilder`) into `chapter_01_juliana_house.tscn`: builds it outside the tree (so no runtime script of an
## instanced part, the door or the drawer, runs and changes what is saved), packs it and saves the scene. The same as pressing "Rebuild the
## house" in the inspector with the scene open. Run it with a renderer so the meshes keep their data:
##   godot --path . res://scripts/tools/build_juliana_house.tscn
## It prints the node and surface counts, then quits (non-zero if the save failed).

func _ready() -> void:
	var house: JulianaHouseBuilder = JulianaHouseBuilder.new()
	house.name = "JulianaHouse"
	house.rebuild(house)

	var nodes: int = 0
	var surfaces: int = 0
	for node: Node in house.find_children("*", "", true, false):
		nodes += 1
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
			surfaces += (node as MeshInstance3D).mesh.get_surface_count()

	var packed: PackedScene = PackedScene.new()
	var packed_result: Error = packed.pack(house)
	var saved: Error = ResourceSaver.save(packed, JulianaHouseBuilder.SCENE_PATH) if packed_result == OK else packed_result
	print("JULIANA_HOUSE_BAKE: %s (%d nodes, %d mesh surfaces) -> %s" % [error_string(saved), nodes, surfaces, JulianaHouseBuilder.SCENE_PATH])
	house.free()
	get_tree().quit(0 if saved == OK else 1)
