# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_VoxelBrush
extends MT_Sculpture

enum {OFF, ADD, ERASE, BOX_ADD, BOX_ERASE, PIN}

var anchor = null


func update(_delta: float) -> void:
	var intents: Array = tables[MT_Intents][id]
	for subscriber in subscribers:
		if not tables[MT_Pressed][subscriber] & (1 << intents[0]): continue
		var part: int = tables[MT_Focus][subscriber]
		var camera = tables[Proxy][subscriber]
		var body = tables[Proxy][part]
		if not camera is Camera or body == null or tables[MT_Cells][part] == null: continue
		var cursor: Vector2 = camera.get_viewport().get_mouse_position()
		var local: Transform = body.global_transform.affine_inverse()
		var origin: Vector3 = local.xform(camera.project_ray_origin(cursor))
		var direction: Vector3 = local.basis.xform(camera.project_ray_normal(cursor))
		apply(part, origin, direction, tables[MT_Tool][id] if tables[MT_Tool][id] != null else ADD)

func apply(part: int, origin: Vector3, direction: Vector3, mode: int) -> void:
	if mode == OFF: return
	var erase: bool = mode == ERASE or mode == BOX_ERASE
	var pin: bool = mode == PIN
	var box: bool = mode == BOX_ADD or mode == BOX_ERASE
	if not box: anchor = null
	var filled: Dictionary = MT_Cells.occupied(tables[MT_Cells][part])
	var hit: Dictionary = MT_Cells.cast(filled, origin, direction, tables[MT_Step][id])
	if hit.empty(): return
	var ground: bool = hit.get("ground", false)
	if pin:
		if not ground and tables[MT_Pins][part] != null:
			for each in mirrored([hit.cell, hit.normal]): toggle(tables[MT_Pins][part], [MT_Cells.raw(each[0]), MT_Cells.raw(each[1])])
		return
	if erase and ground: return
	var target: Vector3 = hit.cell if erase else hit.cell + hit.normal
	var targets: Array = [target]
	if box:
		if anchor == null:
			anchor = target
			return
		targets = span(anchor, target)
		anchor = null
	for at in targets:
		for each in mirrored([at, Vector3.ZERO]):
			if erase: remove(part, each[0])
			elif not filled.has(each[0]):
				filled[each[0]] = true
				place(part, each[0])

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

func remove(part: int, at: Vector3) -> void:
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

func toggle(pins: Array, pin: Array) -> void:
	for i in pins.size():
		if MT_Cells.cell(pins[i][0]) == MT_Cells.cell(pin[0]) and MT_Cells.cell(pins[i][1]) == MT_Cells.cell(pin[1]):
			pins.remove(i)
			return
	pins.append(pin)
