# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Snapshots
extends MT_History

var stacks: Dictionary = {}
var watched: int = -1


func update(_delta: float) -> void:
	var focus = tables[MT_Focus][id]
	if watched != -1 and focus != watched: record(watched)
	watched = focus if focus != null else -1
	if watched == -1: return
	record(watched)
	var intents: Array = tables[MT_Intents][id]
	var pressed: int = 0
	for subscriber in subscribers: pressed|= tables[MT_Pressed][subscriber]
	if pressed & (1 << intents[0]): step(watched, "undo", "redo")
	elif pressed & (1 << intents[1]) or intents.size() > 2 and pressed & (1 << intents[2]): step(watched, "redo", "undo")

func stack(entity: int) -> Dictionary:
	if not stacks.has(entity): stacks[entity] = {"undo": [], "redo": [], "last": {}, "stamp": 0}
	return stacks[entity]

func all() -> Dictionary: return tables[MT_Deck][id].get_ref().composer.components.tables

func snapshot(entity: int) -> Dictionary:
	var made: Dictionary = {}
	var everything: Dictionary = all()
	for key in everything:
		var value = everything[key][entity]
		if value == null or typeof(value) == TYPE_OBJECT and not value is Resource: continue
		made[key] = value.duplicate(true) if typeof(value) in [TYPE_ARRAY, TYPE_DICTIONARY] else value
	return made

func record(entity: int) -> void:
	var history: Dictionary = stack(entity)
	var now: Dictionary = snapshot(entity)
	var stamp: int = now.hash()
	if stamp == history.stamp: return
	if history.stamp != 0:
		history.undo.append(history.last)
		history.redo.clear()
	history.last = now
	history.stamp = stamp

func step(entity: int, from: String, to: String) -> void:
	var history: Dictionary = stack(entity)
	if history[from].empty(): return
	history[to].append(history.last)
	var state: Dictionary = history[from].pop_back()
	var everything: Dictionary = all()
	for key in everything:
		var value = everything[key][entity]
		if value != null and not state.has(key) and not (typeof(value) == TYPE_OBJECT and not value is Resource): requests.removing.append([entity, key])
	for key in state:
		var value = state[key].duplicate(true) if typeof(state[key]) in [TYPE_ARRAY, TYPE_DICTIONARY] else state[key]
		if not everything.has(key) or everything[key][entity] == null: requests.appearing.append([entity, key.new(value)])
		else: everything[key][entity] = value
	history.last = state
	history.stamp = state.hash()
