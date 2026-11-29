# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_DirectTranslator
extends MT_Translation


func update(_delta: float) -> void:
	var positions: Array = tables[MT_Position]
	var proxies: Array = tables[Proxy]
	for subscriber in subscribers: proxies[subscriber].translation = positions[subscriber]

func enter(entity: int) -> void:
	var proxy: Spatial = tables[Proxy][entity]
	proxy.translation = tables[MT_Position][entity]
	proxy.reset_physics_interpolation()
