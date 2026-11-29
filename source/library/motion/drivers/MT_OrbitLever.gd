# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_OrbitLever
extends MT_Attachment


func update(_delta: float) -> void:
	var positions: Array = tables[MT_Position]
	var orientations: Array = tables[MT_Orientation]
	var distances: Array = tables[MT_Distance]
	for subscriber in subscribers:
		var target: int = tables[MT_Target][subscriber]
		var turn: Vector3 = orientations[target] if orientations[target] != null else Vector3.ZERO
		var lever: Vector3 = tables[MT_Offset][subscriber]
		if distances[subscriber] != null: lever = lever.normalized()*distances[subscriber]
		positions[subscriber] = positions[target] + Basis(turn).xform(lever)
		if orientations[subscriber] != null: orientations[subscriber] = turn
