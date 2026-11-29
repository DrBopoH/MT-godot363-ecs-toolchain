# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_MeshSkin
extends MT_Skin

var built: Dictionary = {}


func exit(entity: int) -> void: built.erase(entity)

func update(_delta: float) -> void:
	for subscriber in subscribers:
		var mesh: Mesh = tables[MT_Mesh][subscriber]
		var materials: Array = tables[MT_Materials][subscriber] if tables[MT_Materials][subscriber] != null else []
		var stamp: int = [mesh.get_instance_id() if mesh != null else 0, materials].hash()
		if built.get(subscriber) == stamp: continue
		built[subscriber] = stamp
		var proxy: Spatial = tables[Proxy][subscriber]
		if not proxy.has_node("mesh"):
			var made: MeshInstance = MeshInstance.new()
			made.name = "mesh"
			proxy.add_child(made)
		var view: MeshInstance = proxy.get_node("mesh")
		view.mesh = mesh
		for surface in (mesh.get_surface_count() if mesh != null else 0):
			var path = materials[surface] if surface < materials.size() else ""
			view.set_surface_material(surface, load(path) if typeof(path) == TYPE_STRING and ResourceLoader.exists(path) else null)
