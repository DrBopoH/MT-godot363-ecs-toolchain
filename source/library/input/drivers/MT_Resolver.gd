# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Resolver
extends MT_Resolution


func update(delta: float) -> void:
	var mask: int = tables[MT_Mask][id]
	var threshold: float = tables[MT_Threshold][id]
	for subscriber in subscribers:
		var held: int = tables[MT_Held][subscriber]
		var released: int = tables[MT_Released][subscriber]
		var durations: Dictionary = tables[MT_Durations][subscriber]
		tables[MT_Clicked][subscriber] = 0
		for intent in 64:
			var bit: int = 1 << intent
			if not mask & bit: continue
			if held & bit:
				durations[intent] = durations.get(intent, 0.0) + delta
				if durations[intent] >= threshold: tables[MT_Sustained][subscriber]|= bit
			if released & bit:
				if durations.get(intent, 0.0) < threshold: tables[MT_Clicked][subscriber]|= bit
				durations.erase(intent)
				tables[MT_Sustained][subscriber]&= ~bit
