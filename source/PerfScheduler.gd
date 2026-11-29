# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name PerfScheduler
extends Scheduler

var samples: Dictionary = {}
var births: int = 0
var deaths: int = 0
var ticks: int = 0


func _init(root: Node = null).(root) -> void: pass


func update(delta: float) -> void:
	var paused: bool = halted()
	for system in pipeline.systems:
		if paused and not system.always(): continue
		var start: int = OS.get_ticks_usec()
		system.update(delta)
		record(system, OS.get_ticks_usec() - start)
	births+= composer.requests.spawning.size()
	deaths+= composer.requests.dying.size()
	var start: int = OS.get_ticks_usec()
	composer.flush()
	settle()
	record("flush", OS.get_ticks_usec() - start)
	ticks+= 1

func record(key, time: int) -> void:
	if not samples.has(key): samples[key] = []
	samples[key].append(time)


func sample() -> Dictionary:
	var names: Dictionary = {}
	for position in pipeline.positions: names[pipeline.systems[pipeline.positions[position]]] = position.resource_path.get_file().get_basename()
	var rows: Array = []
	for key in samples:
		var times: Array = samples[key]
		times.sort()
		var total: int = 0
		for time in times: total+= time
		rows.append({"name": names.get(key, str(key)), "avg": total/max(times.size(), 1), "p95": times[int(times.size()*0.95)], "max": times[-1]})
	var result: Dictionary = {"ticks": ticks, "births": births, "deaths": deaths, "systems": rows}
	samples.clear()
	births = 0
	deaths = 0
	ticks = 0
	return result
