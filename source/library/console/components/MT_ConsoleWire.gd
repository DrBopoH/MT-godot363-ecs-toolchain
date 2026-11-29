# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ConsoleWire
extends Reference

enum {INBOX, OUTBOX, CLIENTS, LOGS}

const EVERYONE: int = 0

var value: Array


func _init(_value: Array) -> void: value = fill(_value)


static func fill(wire: Array) -> Array:
	var blank: Array = [[], [], {}, {}]
	for slot in range(wire.size(), blank.size()): wire.append(blank[slot])
	return wire

static func reply(wire: Array, client: int, text) -> void:
	if client != EVERYONE: wire[OUTBOX].append([client, text])
	else:
		for each in wire[CLIENTS]: wire[OUTBOX].append([each, text])

static func after(words: Array, from: int) -> Array: return words.slice(from, words.size() - 1) if words.size() > from else []

static func text(words: Array, from: int) -> String: return PoolStringArray(after(words, from)).join(" ")

static func handles(usage: Array, name: String) -> bool:
	for entry in usage:
		if entry[0] == name: return true
	return false

static func resolve(name: String) -> GDScript:
	if name.begins_with("res://"): return load(name) as GDScript
	for entry in ProjectSettings.get_setting("_global_script_classes"):
		if entry["class"] == name: return load(entry["path"]) as GDScript
	return null

static func title(script: Script) -> String:
	if script == null: return "-"
	for entry in ProjectSettings.get_setting("_global_script_classes"):
		if entry["path"] == script.resource_path: return entry["class"]
	return script.resource_path.get_file().get_basename() if not script.resource_path.empty() else "inner"

static func decode(component: GDScript, text: String):
	var parsed: JSONParseResult = JSON.parse(text)
	var raw = parsed.result if parsed.error == OK else text
	return MT_BlueprintLoader.decode(component, raw)

static func values(words: Array) -> Array:
	var made: Array = []
	for word in words:
		var pair: PoolStringArray = word.split("=", true, 1)
		if pair.size() != 2: continue
		var component: GDScript = resolve(pair[0])
		if component != null: made.append(component.new(decode(component, pair[1])))
	return made
