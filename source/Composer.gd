# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name Composer
extends Reference

var components: Components = Components.new()
var requests: Requests = Requests.new()
var pipeline: Pipeline


func _init(_pipeline: Pipeline) -> void: pipeline = _pipeline


func flush() -> void:
	for values in requests.spawning: spawn(values)
	requests.spawning.clear()
	for entry in requests.appearing: add(entry[0], entry[1])
	requests.appearing.clear()
	for entry in requests.removing: remove(entry[0], entry[1])
	requests.removing.clear()
	if requests.dying.empty(): return
	var vacant: Dictionary = {}
	for id in components.free: vacant[id] = true
	var doomed: Dictionary = {}
	for id in requests.dying:
		if not vacant.has(id): doomed[id] = true
	requests.dying.clear()
	bury(doomed)


func adopt(system: Functor) -> void:
	for id in components.count:
		if fits(system, id): subscribe(system, id)

func fits(system: Functor, id: int) -> bool:
	if system.needs().empty(): return false
	for component in system.needs():
		if system.tables[component][id] == null: return false
	return true

func subscribe(system: Functor, id: int) -> void:
	system.subscribers.append(id)
	system.enter(id)

func unsubscribe(system: Functor, id: int) -> void:
	system.exit(id)
	system.subscribers.erase(id)


func spawn(values) -> int:
	var id: int = components.spawn()
	for component in values: components.declare(component.get_script())[id] = component.value
	for system in pipeline.systems:
		if fits(system, id): subscribe(system, id)
	return id

func add(id: int, component: Reference) -> void:
	var key: GDScript = component.get_script()
	var table: Array = components.declare(key)
	var present: bool = table[id] != null
	table[id] = component.value
	if present: return
	for system in pipeline.systems:
		if system.needs().has(key) and fits(system, id): subscribe(system, id)

func remove(id: int, component: GDScript) -> void:
	for system in pipeline.systems:
		if system.needs().has(component) and fits(system, id): unsubscribe(system, id)
	components.table(component)[id] = null

func kill(id: int) -> void:
	if not components.free.has(id): bury({id: true})

func bury(doomed: Dictionary) -> void:
	for link in components.links:
		var referrers: Array = components.tables[link]
		for referrer in components.count:
			var target = referrers[referrer]
			if target != null and doomed.has(target): remove(referrer, link)
	for id in doomed:
		for system in pipeline.systems:
			if fits(system, id): unsubscribe(system, id)
		for component in components.tables: components.tables[component][id] = null
		components.release(id)
