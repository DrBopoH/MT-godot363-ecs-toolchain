# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name OrbitLever
extends Attachment


func update(_delta: float) -> void:
	var positions: Array = tables[Position]
	var orientations: Array = tables[Orientation]
	var distances: Array = tables[Distance]
	for subscriber in subscribers:
		var target: int = tables[Target][subscriber]
		var turn: Vector3 = orientations[target] if orientations[target] != null else Vector3.ZERO
		var lever: Vector3 = tables[Offset][subscriber]
		if distances[subscriber] != null: lever = lever.normalized()*distances[subscriber]
		positions[subscriber] = positions[target] + Basis(turn).xform(lever)
		if orientations[subscriber] != null: orientations[subscriber] = turn
