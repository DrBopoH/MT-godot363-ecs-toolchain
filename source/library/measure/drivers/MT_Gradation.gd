# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Gradation
extends Functor


func needs() -> Array: return [MT_Increments, MT_Range, tables[MT_Subject][id]] if tables.has(MT_Subject) and tables[MT_Subject][id] != null else [MT_Increments, MT_Range, MT_Subject]

func owns() -> Array: return [MT_Step, MT_Subject]


func update(_delta: float) -> void:
	var step: float = tables[MT_Step][id]
	var values: Array = tables[tables[MT_Subject][id]]
	for subscriber in subscribers:
		var count: int = tables[MT_Increments][subscriber]
		if count == 0: continue
		var bounds: Vector2 = tables[MT_Range][subscriber]
		values[subscriber] = clamp(advance(values[subscriber], count*step, bounds), bounds.x, bounds.y)

func advance(value: float, _steps: float, _bounds: Vector2) -> float: return value
