# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetInterpolate
extends Interpolation


static func smooth(value) -> bool: return typeof(value) in [TYPE_VECTOR3, TYPE_TRANSFORM, TYPE_REAL]

static func blend(a, b, weight: float):
	if typeof(a) == TYPE_TRANSFORM: return a.interpolate_with(b, weight)
	return lerp(a, b, weight)


func update(_delta: float) -> void:
	var clock: Array = tables[NetClock][id]
	var target: float = clock[0] - tables[NetDelay][id]
	if clock[1] == 0.0 or abs(target - clock[1]) > 10.0: clock[1] = target
	else: clock[1]+= 1.0 + clamp((target - clock[1])*0.05, -0.25, 0.25)
	var fields: Array = tables[NetFields][id]
	for subscriber in subscribers:
		if tables[Predicted][subscriber] != null: continue
		var history: Dictionary = tables[NetHistory][subscriber]
		for slot in history: sample(subscriber, fields[slot], history[slot], clock[1])

func sample(entity: int, field: GDScript, entries: Array, render: float) -> void:
	if not smooth(entries[0][1]): return
	var before: int = -1
	for i in entries.size():
		if entries[i][0] <= render: before = i
	if before == -1:
		tables[field][entity] = entries[0][1]
		return
	if before == entries.size() - 1:
		tables[field][entity] = entries[before][1]
		return
	var a: Array = entries[before]
	var b: Array = entries[before + 1]
	tables[field][entity] = blend(a[1], b[1], (render - a[0])/float(b[0] - a[0]))
	for i in before: entries.pop_front()
