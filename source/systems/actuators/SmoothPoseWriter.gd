# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name SmoothPoseWriter
extends Posing


func owns() -> Array: return [Smoothing]

func enter(entity: int) -> void:
	var proxy: Spatial = tables[Proxy][entity]
	proxy.global_transform = tables[Pose][entity]
	proxy.reset_physics_interpolation()

func update(delta: float) -> void:
	var weight: float = min(tables[Smoothing][id]*delta, 1.0)
	var poses: Array = tables[Pose]
	var proxies: Array = tables[Proxy]
	for subscriber in subscribers: proxies[subscriber].global_transform = proxies[subscriber].global_transform.interpolate_with(poses[subscriber], weight)
