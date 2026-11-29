# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_VoxelBrush
extends MT_Sculpture

enum {NONE, CELLS, PINS}

var anchors: Dictionary = {}


func update(_delta: float) -> void:
	var intents: Array = tables[MT_Intents][id]
	var mode: int = tables[MT_Tool][id] if tables[MT_Tool][id] != null else NONE
	var part = tables[MT_Focus][id]
	for subscriber in subscribers:
		if mode == NONE or part == null:
			anchors.erase(subscriber)
			continue
		var camera = tables[Proxy][subscriber]
		var body = tables[Proxy][part]
		if not camera is Camera or body == null or tables[MT_Cells][part] == null: continue
		for button in 2:
			var bit: int = 1 << intents[button]
			if tables[MT_Pressed][subscriber] & bit:
				var hit: Dictionary = aim(part, camera, body)
				if mode == PINS: mark(part, hit, button == 0)
				else:
					var at = target(hit, button == 1)
					if at != null: anchors[subscriber] = [button, at]
			if tables[MT_Released][subscriber] & bit and anchors.has(subscriber) and anchors[subscriber][0] == button:
				var end = target(aim(part, camera, body), button == 1)
				fill(part, anchors[subscriber][1], end if end != null else anchors[subscriber][1], button == 1)
				anchors.erase(subscriber)

func aim(part: int, camera: Camera, body: Spatial) -> Dictionary:
	var cursor: Vector2 = camera.get_viewport().get_mouse_position()
	var local: Transform = body.global_transform.affine_inverse()
	return hit(part, local.xform(camera.project_ray_origin(cursor)), local.basis.xform(camera.project_ray_normal(cursor)))

func hit(part: int, origin: Vector3, direction: Vector3) -> Dictionary: return MT_Cells.cast(MT_Cells.occupied(tables[MT_Cells][part]), origin, direction, tables[MT_Step][id])

func target(found: Dictionary, remove: bool):
	if found.empty(): return null
	if remove: return null if found.get("ground", false) else found.cell
	return found.cell + found.normal

func fill(part: int, from: Vector3, to: Vector3, remove: bool) -> void:
	var filled: Dictionary = MT_Cells.occupied(tables[MT_Cells][part])
	for at in span(from, to):
		for each in mirrored([at, Vector3.ZERO]):
			if remove: erase(part, each[0])
			elif not filled.has(each[0]):
				filled[each[0]] = true
				place(part, each[0])

func mark(part: int, found: Dictionary, add: bool) -> void:
	if found.empty() or found.get("ground", false) or tables[MT_Pins][part] == null: return
	for each in mirrored([found.cell, found.normal]):
		var pin: Array = [MT_Cells.raw(each[0]), MT_Cells.raw(each[1])]
		var at: int = find(tables[MT_Pins][part], pin)
		if add and at == -1: tables[MT_Pins][part].append(pin)
		elif not add and at != -1: tables[MT_Pins][part].remove(at)

func find(pins: Array, pin: Array) -> int:
	for i in pins.size():
		if MT_Cells.cell(pins[i][0]) == MT_Cells.cell(pin[0]) and MT_Cells.cell(pins[i][1]) == MT_Cells.cell(pin[1]): return i
	return -1

func span(from: Vector3, to: Vector3) -> Array:
	var low: Vector3 = Vector3(min(from.x, to.x), min(from.y, to.y), min(from.z, to.z))
	var high: Vector3 = Vector3(max(from.x, to.x), max(from.y, to.y), max(from.z, to.z))
	var made: Array = []
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			for z in range(low.z, high.z + 1): made.append(Vector3(x, y, z))
	return made

func mirrored(pair: Array) -> Array:
	var axes = tables[MT_Symmetry][id]
	var made: Array = [pair]
	if axes == null: return made
	for axis in 3:
		if axes[axis] == 0.0: continue
		for i in made.size():
			var cell: Vector3 = made[i][0]
			var normal: Vector3 = made[i][1]
			cell[axis] = -cell[axis]
			normal[axis] = -normal[axis]
			made.append([cell, normal])
	return made

func place(part: int, at: Vector3) -> void:
	tables[MT_Cells][part].append(MT_Cells.raw(at))
	unpin(part, Vector3.INF, at)

func erase(part: int, at: Vector3) -> void:
	var cells: Array = tables[MT_Cells][part]
	for i in range(cells.size() - 1, -1, -1):
		if MT_Cells.cell(cells[i]) == at: cells.remove(i)
	unpin(part, at, Vector3.INF)

func unpin(part: int, cell: Vector3, covered: Vector3) -> void:
	var pins = tables[MT_Pins][part]
	if pins == null: return
	for i in range(pins.size() - 1, -1, -1):
		var at: Vector3 = MT_Cells.cell(pins[i][0])
		if at == cell or at + MT_Cells.cell(pins[i][1]) == covered: pins.remove(i)
