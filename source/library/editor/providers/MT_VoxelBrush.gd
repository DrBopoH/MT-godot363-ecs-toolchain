# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_VoxelBrush
extends MT_Sculpture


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
		var held: int = tables[MT_Held][subscriber]
		apply(part, origin, direction, held & (1 << intents[1]) != 0, held & (1 << intents[2]) != 0)

func apply(part: int, origin: Vector3, direction: Vector3, erase: bool, pin: bool) -> void:
	var cells: Array = tables[MT_Cells][part]
	var filled: Dictionary = MT_Cells.occupied(cells)
	var hit: Dictionary = MT_Cells.cast(filled, origin, direction, tables[MT_Step][part])
	if hit.empty(): return
	var at: Vector3 = hit.cell
	if hit.get("ground", false):
		if not erase and not pin: place(part, at + hit.normal)
		return
	if pin:
		if tables[MT_Pins][part] == null: return
		toggle(tables[MT_Pins][part], [MT_Cells.raw(at), MT_Cells.raw(hit.normal)])
	elif erase:
		for i in cells.size():
			if MT_Cells.cell(cells[i]) == at:
				cells.remove(i)
				unpin(part, at, Vector3.ZERO)
				return
	else: place(part, at + hit.normal)

func place(part: int, at: Vector3) -> void:
	tables[MT_Cells][part].append(MT_Cells.raw(at))
	unpin(part, Vector3.INF, at)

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
