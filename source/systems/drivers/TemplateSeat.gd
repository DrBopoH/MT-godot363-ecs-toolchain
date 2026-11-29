# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name TemplateSeat
extends Seating


func enter(event: int) -> void:
	var joined: Array = tables[NetJoined][event]
	var components: Array = [Controlled.new(joined[0]), Player.new(joined[1])]
	for component in tables[Template][id]:
		var value = component.value
		if typeof(value) in [TYPE_ARRAY, TYPE_DICTIONARY]: value = value.duplicate(true)
		components.append(component.get_script().new(value))
	requests.spawning.append(components)
