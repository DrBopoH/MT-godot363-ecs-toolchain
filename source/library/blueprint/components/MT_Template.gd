# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Template
extends Reference

var value


func _init(_value) -> void: value = _value


static func instance(components: Array) -> Array:
	var made: Array = []
	for component in components:
		var value = component.value
		if typeof(value) in [TYPE_ARRAY, TYPE_DICTIONARY]: value = value.duplicate(true)
		made.append(component.get_script().new(value))
	return made
