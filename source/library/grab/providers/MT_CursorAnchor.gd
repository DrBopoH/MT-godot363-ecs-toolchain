# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_CursorAnchor
extends MT_Aim


func update(_delta: float) -> void:
	for subscriber in subscribers:
		var camera: Camera = tables[Proxy][tables[MT_Grabber][subscriber]]
		var cursor: Vector2 = camera.get_viewport().get_mouse_position()
		tables[MT_Position][subscriber] = camera.project_ray_origin(cursor) + camera.project_ray_normal(cursor)*tables[MT_Reach][subscriber]
