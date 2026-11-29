# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ScrollStep
extends MT_Increment


func update(_delta: float) -> void:
	var intents: Array = tables[MT_Intents][id]
	var closer: int = 1 << intents[0]
	var farther: int = 1 << intents[1]
	for subscriber in subscribers:
		var pressed: int = tables[MT_Pressed][subscriber]
		tables[MT_Increments][subscriber] = int(pressed & farther != 0) - int(pressed & closer != 0)
