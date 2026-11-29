# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetSnapshotReceive
extends NetReception

const KEEP: int = 16

var links: Array = []
var pending: Array = []


func enter(entity: int) -> void: tables[NetIndex][id][tables[NetId][entity]] = entity

func exit(entity: int) -> void: tables[NetIndex][id].erase(tables[NetId][entity])


func update(_delta: float) -> void:
	var index: Dictionary = tables[NetIndex][id]
	var fields: Array = tables[NetFields][id]
	var wire: Array = tables[NetWire][id]
	var clock: Array = tables[NetClock][id]
	if links.size() != fields.size():
		links = []
		for field in fields: links.append(field.get_base_script() == Link)
	resolve(index, fields)
	var born: Dictionary = {}
	for packet in wire[NetWire.INBOX]:
		for message in packet:
			var net: int = message[1]
			match message[0]:
				NetWire.APPEAR:
					if index.has(net) or born.has(net): continue
					var history: Dictionary = {}
					var components: Array = [NetId.new(net), NetHistory.new(history)]
					clock[0] = max(clock[0], message[3])
					for pair in message[2]:
						var field: GDScript = fields[pair[0]]
						if not links[pair[0]]:
							components.append(field.new(pair[1]))
							history[pair[0]] = [[message[3], pair[1]]]
						elif index.has(pair[1]): components.append(field.new(index[pair[1]]))
						else: pending.append([net, pair[0], pair[1]])
					born[net] = components
				NetWire.VANISH:
					if born.has(net): born.erase(net)
					elif index.has(net): requests.dying.append(index[net])
				NetWire.TICK: clock[0] = max(clock[0], net)
				NetWire.STATE:
					if not index.has(net): continue
					clock[0] = max(clock[0], message[3])
					state(index[net], message[2], message[3], index, fields)
	wire[NetWire.INBOX].clear()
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
	var history: Dictionary = tables[NetHistory][replica]
	for pair in pairs:
		var slot: int = pair[0]
		var field: GDScript = fields[slot]
		var value = pair[1]
		if links[slot]:
			if not index.has(value):
				pending.append([tables[NetId][replica], slot, value])
				continue
			value = index[value]
		var smooth: bool = NetInterpolate.smooth(value)
		if not history.has(slot): history[slot] = [[tick, value]]
		elif not smooth: keep(history[slot][0], tick, value)
		else: record(history[slot], tick, value)
		if tables[field][replica] == null: requests.appearing.append([replica, field.new(value)])
		elif not smooth: tables[field][replica] = value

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
	if entries.size() > KEEP: entries.pop_front()
