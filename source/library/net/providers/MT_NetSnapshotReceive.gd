# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetSnapshotReceive
extends MT_NetReception

const KEEP: int = 16

var links: Array = []
var columns: Array = []
var pending: Array = []


func enter(entity: int) -> void: tables[MT_NetIndex][id][tables[MT_NetId][entity]] = entity

func exit(entity: int) -> void: tables[MT_NetIndex][id].erase(tables[MT_NetId][entity])


func update(_delta: float) -> void:
	var index: Dictionary = tables[MT_NetIndex][id]
	var fields: Array = tables[MT_NetFields][id]
	var wire: Array = tables[MT_NetWire][id]
	var clock: Array = tables[MT_NetClock][id]
	if links.size() != fields.size():
		links = []
		columns = []
		for field in fields:
			links.append(field.get_base_script() == Link)
			columns.append(tables[field])
	resolve(index, fields)
	var born: Dictionary = {}
	for packet in wire[MT_NetWire.INBOX]:
		for message in packet:
			var net: int = message[1]
			match message[0]:
				MT_NetWire.APPEAR:
					if index.has(net) or born.has(net): continue
					var history: Dictionary = {}
					var components: Array = [MT_NetId.new(net), MT_NetHistory.new(history)]
					clock[0] = max(clock[0], message[3])
					for pair in message[2]:
						var field: GDScript = fields[pair[0]]
						if not links[pair[0]]:
							components.append(field.new(pair[1]))
							history[pair[0]] = [[message[3], pair[1]]]
						elif index.has(pair[1]): components.append(field.new(index[pair[1]]))
						else: pending.append([net, pair[0], pair[1]])
					born[net] = components
				MT_NetWire.VANISH:
					if born.has(net): born.erase(net)
					elif index.has(net): requests.dying.append(index[net])
				MT_NetWire.TICK: clock[0] = max(clock[0], net)
				MT_NetWire.STATE:
					if not index.has(net): continue
					clock[0] = max(clock[0], message[3])
					state(index[net], message[2], message[3], index, fields)
	wire[MT_NetWire.INBOX].clear()
	for net in born: requests.spawning.append(born[net])

func resolve(index: Dictionary, fields: Array) -> void:
	for link in pending:
		if not index.has(link[0]) or not index.has(link[2]): continue
		var replica: int = index[link[0]]
		var field: GDScript = fields[link[1]]
		if tables[field][replica] == null: requests.appearing.append([replica, field.new(index[link[2]])])
		else: tables[field][replica] = index[link[2]]
	pending.clear()

func state(replica: int, pairs: Array, tick: int, index: Dictionary, fields: Array) -> void:
	var history: Dictionary = tables[MT_NetHistory][replica]
	for pair in pairs:
		var slot: int = pair[0]
		var value = pair[1]
		if links[slot]:
			if not index.has(value):
				pending.append([tables[MT_NetId][replica], slot, value])
				continue
			value = index[value]
		var kind: int = typeof(value)
		var smooth: bool = kind == TYPE_VECTOR3 or kind == TYPE_TRANSFORM or kind == TYPE_REAL
		var entries = history.get(slot)
		if entries == null: history[slot] = [[tick, value]]
		elif not smooth: keep(entries[0], tick, value)
		else: record(entries, tick, value)
		var column: Array = columns[slot]
		if column[replica] == null: requests.appearing.append([replica, fields[slot].new(value)])
		elif not smooth: column[replica] = value

func keep(entry: Array, tick: int, value) -> void:
	if tick < entry[0]: return
	entry[0] = tick
	entry[1] = value

func record(entries: Array, tick: int, value) -> void:
	if tick > entries[-1][0]: entries.append([tick, value])
	else:
		var at: int = entries.size()
		while at > 0 and entries[at - 1][0] > tick: at-= 1
		entries.insert(at, [tick, value])
	if entries.size() > MT_NetTuning.read(tables[MT_NetTuning][id], "keep", KEEP): entries.pop_front()
