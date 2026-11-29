# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name PoseReader
extends Perception


func enter(entity: int) -> void:
	var body: Spatial = tables[Proxy][entity]
	body.global_transform = tables[Pose][entity]
	body.reset_physics_interpolation()

func update(_delta: float) -> void:
	var proxies: Array = tables[Proxy]
	var poses: Array = tables[Pose]
	for subscriber in subscribers: poses[subscriber] = proxies[subscriber].global_transform
