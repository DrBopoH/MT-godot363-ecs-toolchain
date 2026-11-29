# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Cells
extends Reference

const SIDES: Array = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]

var value: Array


func _init(_value: Array) -> void: value = _value


static func cell(raw) -> Vector3: return Vector3(round(raw[0]), round(raw[1]), round(raw[2]))

static func raw(at: Vector3) -> Array: return [int(at.x), int(at.y), int(at.z)]

static func occupied(cells: Array) -> Dictionary:
	var made: Dictionary = {}
	for entry in cells: made[cell(entry)] = true
	return made

static func bounds(filled: Dictionary) -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	for at in filled:
		if first: box = AABB(at, Vector3.ZERO)
		else: box = box.expand(at)
		first = false
	return box.grow(1.0)

static func outside(filled: Dictionary) -> Dictionary:
	var box: AABB = bounds(filled)
	var reached: Dictionary = {box.position: true}
	var queue: Array = [box.position]
	var low: Vector3 = box.position
	var high: Vector3 = box.end
	while not queue.empty():
		var at: Vector3 = queue.pop_back()
		for side in SIDES:
			var next: Vector3 = at + side
			if reached.has(next) or filled.has(next): continue
			if next.x < low.x or next.y < low.y or next.z < low.z or next.x > high.x or next.y > high.y or next.z > high.z: continue
			reached[next] = true
			queue.append(next)
	return reached

static func faces(filled: Dictionary) -> Array:
	var open: Dictionary = outside(filled)
	var made: Array = []
	for at in filled:
		for side in SIDES:
			if open.has(at + side): made.append([at, side])
	return made

static func reachable(cells: Array, pins: Array) -> Array:
	var filled: Dictionary = occupied(cells)
	var open: Dictionary = outside(filled)
	var kept: Array = []
	for pin in pins:
		var at: Vector3 = cell(pin[0])
		if filled.has(at) and open.has(at + cell(pin[1])): kept.append(pin)
	return kept

static func cast(filled: Dictionary, origin: Vector3, direction: Vector3, step: float, limit: int = 256) -> Dictionary:
	var from: Vector3 = origin/step + Vector3(0.5, 0.5, 0.5)
	var at: Vector3 = from.floor()
	var heading: Vector3 = direction.normalized()
	var stride: Vector3 = Vector3(sign(heading.x), sign(heading.y), sign(heading.z))
	var delta: Vector3 = Vector3(abs(1.0/heading.x) if heading.x != 0.0 else INF, abs(1.0/heading.y) if heading.y != 0.0 else INF, abs(1.0/heading.z) if heading.z != 0.0 else INF)
	var edge: Vector3 = Vector3(
		((at.x + 1.0 - from.x) if stride.x > 0.0 else (from.x - at.x))*delta.x,
		((at.y + 1.0 - from.y) if stride.y > 0.0 else (from.y - at.y))*delta.y,
		((at.z + 1.0 - from.z) if stride.z > 0.0 else (from.z - at.z))*delta.z)
	var normal: Vector3 = Vector3.ZERO
	for i in limit:
		if filled.has(at): return {"cell": at, "normal": normal}
		if edge.x < edge.y and edge.x < edge.z:
			at.x+= stride.x
			edge.x+= delta.x
			normal = Vector3(-stride.x, 0, 0)
		elif edge.y < edge.z:
			at.y+= stride.y
			edge.y+= delta.y
			normal = Vector3(0, -stride.y, 0)
		else:
			at.z+= stride.z
			edge.z+= delta.z
			normal = Vector3(0, 0, -stride.z)
	var floor_y: float = -0.5*step
	if heading.y < 0.0 and origin.y > floor_y:
		var ground: Vector3 = origin + heading*((origin.y - floor_y)/-heading.y)
		var below: Vector3 = ((ground - Vector3.UP*0.01*step)/step + Vector3(0.5, 0.5, 0.5)).floor()
		return {"cell": below, "normal": Vector3.UP, "ground": true}
	return {}

static func quads(filled: Dictionary, step: float) -> Array:
	var made: Array = []
	for face in faces(filled):
		var center: Vector3 = (face[0] + face[1]*0.5)*step
		var side: Vector3 = face[1]
		var u: Vector3 = (Vector3.UP if abs(side.y) < 0.5 else Vector3.RIGHT).cross(side)*0.5*step
		var v: Vector3 = side.cross(u)
		made.append([side, [center - u - v, center + u - v, center + u + v, center - u + v]])
	return made

static func mesh(cells: Array, step: float) -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for quad in quads(occupied(cells), step):
		surface.add_normal(quad[0])
		for i in [0, 2, 1, 0, 3, 2]: surface.add_vertex(quad[1][i])
	var made: ArrayMesh = ArrayMesh.new()
	if not cells.empty(): surface.commit(made)
	return made

static func outline(corners: Array, surface: SurfaceTool) -> void:
	for i in 4:
		surface.add_vertex(corners[i])
		surface.add_vertex(corners[(i + 1)%4])

static func edges(cells: Array, step: float) -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_LINES)
	for quad in quads(occupied(cells), step):
		var lift: Vector3 = quad[0]*0.002
		outline([quad[1][0] + lift, quad[1][1] + lift, quad[1][2] + lift, quad[1][3] + lift], surface)
	var made: ArrayMesh = ArrayMesh.new()
	if not cells.empty(): surface.commit(made)
	return made

static func shape(cells: Array, step: float) -> ConcavePolygonShape:
	var points: PoolVector3Array = PoolVector3Array()
	for quad in quads(occupied(cells), step):
		for i in [0, 2, 1, 0, 3, 2]: points.append(quad[1][i])
	var made: ConcavePolygonShape = ConcavePolygonShape.new()
	made.set_faces(points)
	return made
