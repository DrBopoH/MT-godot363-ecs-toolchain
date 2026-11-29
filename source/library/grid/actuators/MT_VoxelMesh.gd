# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_VoxelMesh
extends MT_Tessellation

var built: Dictionary = {}
var skin: SpatialMaterial = shell()
var mark: SpatialMaterial = marker()


static func shell() -> SpatialMaterial:
	var made: SpatialMaterial = SpatialMaterial.new()
	made.flags_transparent = true
	made.albedo_color = Color(0.35, 0.75, 1.0, 0.35)
	return made

static func marker() -> SpatialMaterial:
	var made: SpatialMaterial = SpatialMaterial.new()
	made.flags_unshaded = true
	made.albedo_color = Color(1.0, 0.55, 0.1)
	return made


func exit(entity: int) -> void: built.erase(entity)

func update(_delta: float) -> void:
	for subscriber in subscribers:
		var cells: Array = tables[MT_Cells][subscriber]
		var pins: Array = tables[MT_Pins][subscriber] if tables[MT_Pins][subscriber] != null else []
		var step: float = tables[MT_Step][subscriber]
		var stamp: int = [cells, pins, step].hash()
		if built.get(subscriber) == stamp: continue
		built[subscriber] = stamp
		var proxy: Spatial = tables[Proxy][subscriber]
		child(proxy, "voxels").mesh = MT_Cells.mesh(cells, step)
		child(proxy, "voxels").material_override = skin
		child(proxy, "pins").mesh = arrows(pins, step)
		child(proxy, "pins").material_override = mark

func child(proxy: Spatial, name: String) -> MeshInstance:
	if not proxy.has_node(name):
		var made: MeshInstance = MeshInstance.new()
		made.name = name
		proxy.add_child(made)
	return proxy.get_node(name) as MeshInstance

func arrows(pins: Array, step: float) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_LINES)
	for pin in pins:
		var normal: Vector3 = MT_Cells.cell(pin[1])
		var base: Vector3 = (MT_Cells.cell(pin[0]) + normal*0.5)*step
		tool.add_vertex(base)
		tool.add_vertex(base + normal*step*0.6)
	var made: ArrayMesh = ArrayMesh.new()
	if not pins.empty(): tool.commit(made)
	return made
