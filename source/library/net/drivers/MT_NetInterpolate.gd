# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetInterpolate
extends MT_Interpolation


static func smooth(value) -> bool: return typeof(value) in [TYPE_VECTOR3, TYPE_TRANSFORM, TYPE_REAL]

static func at(entries: Array, moment: float) -> int:
	var found: int = -1
	for i in entries.size():
		if entries[i][0] <= moment: found = i
	return found

static func reckon(positions: Array, velocities: Array, moment: float, step: float) -> Vector3:
	var p: int = at(positions, moment)
	if p == -1: return positions[0][1]
	if p < positions.size() - 1:
		var a: Array = positions[p]
		var b: Array = positions[p + 1]
		return lerp(a[1], b[1], (moment - a[0])/float(b[0] - a[0]))
	var v: int = at(velocities, positions[p][0])
	var velocity: Vector3 = velocities[v][1] if v != -1 else Vector3.ZERO
	return positions[p][1] + velocity*step*(moment - positions[p][0])

static func blend(a, b, weight: float):
	if typeof(a) == TYPE_TRANSFORM: return a.interpolate_with(b, weight)
	return lerp(a, b, weight)


var step: float = 0.0
var motion: Array = [-1, -1]


func update(delta: float) -> void:
	step = delta
	var clock: Array = tables[MT_NetClock][id]
	var target: float = clock[0] - tables[MT_NetDelay][id]
	if clock[1] == 0.0 or abs(target - clock[1]) > 10.0: clock[1] = target
	else: clock[1]+= 1.0 + clamp((target - clock[1])*0.05, -0.25, 0.25)
	var fields: Array = tables[MT_NetFields][id]
	motion = [fields.find(MT_Position), fields.find(MT_Velocity)]
	for subscriber in subscribers:
		if tables[MT_Predicted][subscriber] != null: continue
		var history: Dictionary = tables[MT_NetHistory][subscriber]
		for slot in history:
			var entries: Array = history[slot]
			var last: Array = entries[-1]
			if last.size() == 3 or not smooth(last[1]): continue
			if last[0] <= clock[1]: settle(subscriber, slot, fields[slot], history, clock[1])
			else: sample(subscriber, fields[slot], entries, clock[1])

func settle(entity: int, slot: int, field: GDScript, history: Dictionary, render: float) -> void:
	var entries: Array = history[slot]
	var last: Array = entries[-1]
	if slot == motion[0] and history.has(motion[1]): tables[field][entity] = reckon(entries, history[motion[1]], render, step)
	else: tables[field][entity] = last[1]
	last.append(true)
	entries.resize(0)
	entries.append(last)

func sample(entity: int, field: GDScript, entries: Array, render: float) -> void:
	var before: int = -1
	for i in entries.size():
		if entries[i][0] <= render: before = i
	if before == -1:
		tables[field][entity] = entries[0][1]
		return
	var a: Array = entries[before]
	var b: Array = entries[before + 1]
	tables[field][entity] = blend(a[1], b[1], (render - a[0])/float(b[0] - a[0]))
	for i in before: entries.pop_front()
