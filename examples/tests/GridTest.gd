# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference


func test_hollow_box_hides_inner_faces_and_pins() -> bool:
	var cells: Array = []
	for x in 3:
		for y in 3:
			for z in 3:
				if Vector3(x, y, z) != Vector3(1, 1, 1): cells.append([x, y, z])
	var filled: Dictionary = MT_Cells.occupied(cells)
	var pins: Array = [[[0, 1, 1], [-1, 0, 0]], [[1, 1, 0], [0, 0, 1]], [[0, 0, 0], [1, 0, 0]]]
	var kept: Array = MT_Cells.reachable(cells, pins)
	return MT_Cells.faces(filled).size() == 54 and kept.size() == 1 and kept[0] == pins[0]

func test_ray_walks_cells_and_falls_to_the_floor() -> bool:
	var filled: Dictionary = MT_Cells.occupied([[0, 0, 0]])
	var hit: Dictionary = MT_Cells.cast(filled, Vector3(0, 0, 3), Vector3(0, 0, -1), 1.0)
	var floor_hit: Dictionary = MT_Cells.cast({}, Vector3(2, 3, 0), Vector3(0, -1, 0), 1.0)
	return hit.cell == Vector3.ZERO and hit.normal == Vector3.BACK and floor_hit.cell == Vector3(2, -1, 0) and floor_hit.normal == Vector3.UP and floor_hit.ground

func test_mesh_and_shape_cover_outer_faces() -> bool:
	var cells: Array = [[0, 0, 0], [1, 0, 0]]
	var mesh: ArrayMesh = MT_Cells.mesh(cells, 0.5)
	var shape: ConcavePolygonShape = MT_Cells.shape(cells, 0.5)
	return mesh.get_surface_count() == 1 and mesh.surface_get_array_len(0) == 60 and shape.get_faces().size() == 60

func test_brush_places_erases_and_pins() -> bool:
	var brush: MT_VoxelBrush = MT_VoxelBrush.new()
	var deck: Scheduler = Scheduler.new()
	deck.open(MT_VoxelMesh, [MT_Step.new(1.0)])
	brush = deck.open(MT_VoxelBrush, [MT_Intents.new([0]), MT_Step.new(1.0)])
	var part: int = deck.composer.spawn([MT_Cells.new([]), MT_Pins.new([])])
	brush.apply(part, Vector3(0, 5, 0), Vector3.DOWN, MT_VoxelBrush.ADD)
	brush.apply(part, Vector3(0, 5, 0), Vector3.DOWN, MT_VoxelBrush.ADD)
	var cells: Array = deck.composer.components.table(MT_Cells)[part]
	var two: bool = cells.size() == 2 and MT_Cells.cell(cells[1]) == Vector3(0, 1, 0)
	brush.apply(part, Vector3(0, 5, 0), Vector3.DOWN, MT_VoxelBrush.PIN)
	var pins: Array = deck.composer.components.table(MT_Pins)[part]
	var pinned: bool = pins.size() == 1 and MT_Cells.cell(pins[0][1]) == Vector3.UP
	brush.apply(part, Vector3(0, 5, 0), Vector3.DOWN, MT_VoxelBrush.ERASE)
	var unpinned: bool = pins.empty()
	brush.apply(part, Vector3(0, 5, 0), Vector3.DOWN, MT_VoxelBrush.PIN)
	var again: bool = pins.size() == 1
	brush.apply(part, Vector3(0, 5, 0), Vector3.DOWN, MT_VoxelBrush.ADD)
	return two and pinned and cells.size() == 2 and unpinned and again and pins.empty()

func test_box_and_mirror_fill() -> bool:
	var deck: Scheduler = Scheduler.new()
	var brush: MT_VoxelBrush = deck.open(MT_VoxelBrush, [MT_Intents.new([0]), MT_Step.new(1.0), MT_Symmetry.new(Vector3(1, 0, 0))])
	var part: int = deck.composer.spawn([MT_Cells.new([]), MT_Pins.new([])])
	brush.apply(part, Vector3(1, 5, 0), Vector3.DOWN, MT_VoxelBrush.BOX_ADD)
	brush.apply(part, Vector3(2, 5, 1), Vector3.DOWN, MT_VoxelBrush.BOX_ADD)
	var filled: Dictionary = MT_Cells.occupied(deck.composer.components.table(MT_Cells)[part])
	return filled.size() == 8 and filled.has(Vector3(-2, 0, 1)) and filled.has(Vector3(1, 0, 0))
