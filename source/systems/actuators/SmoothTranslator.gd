# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name SmoothTranslator
extends Translator


func owns() -> Array: return [Smoothing]

func enter(entity: int) -> void:
	var proxy: Spatial = tables[Proxy][entity]
	proxy.translation = tables[Position][entity]
	proxy.reset_physics_interpolation()

func update(delta: float) -> void:
	var weight: float = min(tables[Smoothing][id]*delta, 1.0)
	var positions: Array = tables[Position]
	var proxies: Array = tables[Proxy]
	for subscriber in subscribers: proxies[subscriber].translation = proxies[subscriber].translation.linear_interpolate(positions[subscriber], weight)
