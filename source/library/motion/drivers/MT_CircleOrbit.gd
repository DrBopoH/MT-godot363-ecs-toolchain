# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_CircleOrbit
extends MT_Revolution


func update(delta: float) -> void:
	var positions: Array = tables[MT_Position]
	var orientations: Array = tables[MT_Orientation]
	for subscriber in subscribers:
		var center: Vector3 = tables[MT_Orbit][subscriber]
		var offset: Vector3 = positions[subscriber] - center
		var radius: float = Vector2(offset.x, offset.z).length()
		if radius == 0.0: continue
		var angle: float = atan2(offset.x, offset.z) + tables[MT_Speed][subscriber]*delta/radius
		positions[subscriber] = center + Vector3(sin(angle)*radius, offset.y, cos(angle)*radius)
		orientations[subscriber] = Vector3(-atan2(offset.y, radius), angle, 0)
