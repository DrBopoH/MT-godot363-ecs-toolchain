# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name Pipeline
extends Reference

var positions: Dictionary = {}
var systems: Array = []


func open(position: GDScript, system: Reference) -> void:
	positions[position] = systems.size()
	systems.append(system)

func close(position: GDScript) -> Reference:
	var index: int = positions[position]
	var system: Reference = systems[index]
	systems.remove(index)
	positions.erase(position)
	for key in positions:
		if positions[key] > index: positions[key]-= 1
	return system

func swap(position: GDScript, system: Reference) -> Reference:
	var old: Reference = systems[positions[position]]
	systems[positions[position]] = system
	return old


func update(delta: float, paused: bool = false) -> void:
	for system in systems:
		if not paused or system.always(): system.update(delta)
