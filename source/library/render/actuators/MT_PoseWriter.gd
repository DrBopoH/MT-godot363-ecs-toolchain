# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_PoseWriter
extends MT_Placement


func enter(entity: int) -> void:
	var proxy: Spatial = tables[Proxy][entity]
	proxy.global_transform = tables[MT_Pose][entity]
	proxy.reset_physics_interpolation()

func update(_delta: float) -> void:
	var proxies: Array = tables[Proxy]
	var poses: Array = tables[MT_Pose]
	for subscriber in subscribers: proxies[subscriber].global_transform = poses[subscriber]
