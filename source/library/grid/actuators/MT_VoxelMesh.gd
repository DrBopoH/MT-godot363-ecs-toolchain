# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_VoxelMesh
extends MT_Tessellation

var built: Dictionary = {}
const COLORS: Array = [Color(0.35, 0.75, 1.0, 0.35), Color(0.1, 0.25, 0.4), Color(0.36, 0.72, 0.2), Color(0.36, 0.72, 0.2, 0.35)]

var skin: SpatialMaterial = shell()
var edge: SpatialMaterial = line(COLORS[1])
var mark: SpatialMaterial = line(COLORS[2])
var pad: SpatialMaterial = line(COLORS[3])
var painted: Array = COLORS


static func shell() -> SpatialMaterial:
	var made: SpatialMaterial = SpatialMaterial.new()
	made.flags_transparent = true
	made.params_depth_draw_mode = SpatialMaterial.DEPTH_DRAW_ALWAYS
	made.albedo_color = COLORS[0]
	return made

static func line(color: Color) -> SpatialMaterial:
	var made: SpatialMaterial = SpatialMaterial.new()
	made.flags_unshaded = true
	made.flags_transparent = true
	made.render_priority = 1
	made.albedo_color = color
	return made


func exit(entity: int) -> void: built.erase(entity)

func update(_delta: float) -> void:
	var colors = tables[MT_Palette][id]
	if colors != null and colors != painted:
		painted = colors
		for i in 4: [skin, edge, mark, pad][i].albedo_color = colors[i] if typeof(colors[i]) == TYPE_COLOR else Color(colors[i][0], colors[i][1], colors[i][2], colors[i][3] if colors[i].size() > 3 else 1.0)
	for subscriber in subscribers:
		var cells: Array = tables[MT_Cells][subscriber]
		var pins: Array = tables[MT_Pins][subscriber] if tables[MT_Pins][subscriber] != null else []
		var step: float = tables[MT_Step][id]
		var margin: float = tables[MT_Distance][id] if tables[MT_Distance][id] != null else 0.1
		var stamp: int = [cells, pins, step, margin].hash()
		if built.get(subscriber) == stamp: continue
		built[subscriber] = stamp
		var proxy: Spatial = tables[Proxy][subscriber]
		child(proxy, "voxels").mesh = MT_Cells.mesh(cells, step)
		child(proxy, "voxels").material_override = skin
		child(proxy, "edges").mesh = MT_Cells.edges(cells, step)
		child(proxy, "edges").material_override = edge
		child(proxy, "pins").mesh = arrows(pins, step, margin)
		child(proxy, "pins").material_override = mark
		child(proxy, "pads").mesh = pads(pins, step, margin)
		child(proxy, "pads").material_override = pad

func child(proxy: Spatial, name: String) -> MeshInstance:
	if not proxy.has_node(name):
		var made: MeshInstance = MeshInstance.new()
		made.name = name
		proxy.add_child(made)
	return proxy.get_node(name) as MeshInstance

func arrows(pins: Array, step: float, margin: float) -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_LINES)
	for pin in pins:
		var normal: Vector3 = MT_Cells.cell(pin[1])
		var base: Vector3 = (MT_Cells.cell(pin[0]) + normal*0.5)*step + normal*0.002
		surface.add_vertex(base)
		surface.add_vertex(base + normal*step*0.6)
		MT_Cells.outline(frame(pin, step, margin), surface)
	var made: ArrayMesh = ArrayMesh.new()
	if not pins.empty(): surface.commit(made)
	return made

func frame(pin: Array, step: float, margin: float) -> Array:
	var normal: Vector3 = MT_Cells.cell(pin[1])
	var base: Vector3 = (MT_Cells.cell(pin[0]) + normal*0.5)*step + normal*0.002
	var u: Vector3 = (Vector3.UP if abs(normal.y) < 0.5 else Vector3.RIGHT).cross(normal)*(0.5 - margin)*step
	var v: Vector3 = normal.cross(u)
	return [base - u - v, base + u - v, base + u + v, base - u + v]

func pads(pins: Array, step: float, margin: float) -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pin in pins:
		var corners: Array = frame(pin, step, margin)
		for i in [0, 2, 1, 0, 3, 2]: surface.add_vertex(corners[i])
	var made: ArrayMesh = ArrayMesh.new()
	if not pins.empty(): surface.commit(made)
	return made
