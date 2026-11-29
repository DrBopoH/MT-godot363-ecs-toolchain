# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name RaycastClamp
extends Occlusion


func update(_delta: float) -> void:
	var positions: Array = tables[Position]
	var margin: Vector3 = tables[Offset][id]
	for subscriber in subscribers:
		var target: int = tables[Target][subscriber]
		var body = tables[Proxy][target]
		if body == null: continue
		var origin: Vector3 = positions[target]
		var hit: Dictionary = body.get_world().direct_space_state.intersect_ray(origin, positions[subscriber], [body] if body is CollisionObject else [])
		if hit.empty(): continue
		var back: Vector3 = (origin - hit.position).normalized()
		var frame: Basis = Basis(back.cross(Vector3.UP).normalized() if abs(back.y) < 0.99 else Vector3.RIGHT, Vector3.UP, back).orthonormalized()
		positions[subscriber] = hit.position + frame.xform(margin)
