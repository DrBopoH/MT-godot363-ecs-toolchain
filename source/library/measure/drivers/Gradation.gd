# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name Gradation
extends Functor


func needs() -> Array: return [Increments, Bounds, tables[Subject][id]] if tables.has(Subject) and tables[Subject][id] != null else [Increments, Bounds, Subject]

func owns() -> Array: return [Step, Subject]


func update(_delta: float) -> void:
	var step: float = tables[Step][id]
	var values: Array = tables[tables[Subject][id]]
	for subscriber in subscribers:
		var count: int = tables[Increments][subscriber]
		if count == 0: continue
		var bounds: Vector2 = tables[Bounds][subscriber]
		values[subscriber] = clamp(advance(values[subscriber], count*step, bounds), bounds.x, bounds.y)

func advance(value: float, _steps: float, _bounds: Vector2) -> float: return value
