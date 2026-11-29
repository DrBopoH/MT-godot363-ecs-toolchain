# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetSnapshotSend
extends MT_NetTransmission

const CHUNK: int = 8
const REFRESH: int = 60
const EPSILON: float = 0.01

var events: Array = []
var tick: int = 0
var step: float = 0.0
var links: Array = []
var kinds: Array = []
var columns: Array = []
var sent: Array = []
var based: Array = []
var motion: Array = [-1, -1]
var chunk: int = CHUNK
var refresh: int = REFRESH
var epsilon: float = EPSILON


func enter(entity: int) -> void:
	learn()
	tables[MT_NetId][entity] = tables[MT_NetIssued][id]
	tables[MT_NetIssued][id]+= 1
	if based.size() <= entity:
		based.resize(columns[0].size())
		for record in sent: record.resize(columns[0].size())
	var pairs: Array = values(entity)
	events.append([MT_NetWire.APPEAR, tables[MT_NetId][entity], pairs, tick])
	for pair in pairs: sent[pair[0]][entity] = pair[1]
	based[entity] = tick

func exit(entity: int) -> void:
	events.append([MT_NetWire.VANISH, tables[MT_NetId][entity]])
	for record in sent: record[entity] = null


func learn() -> void:
	var fields: Array = tables[MT_NetFields][id]
	if columns.size() == fields.size(): return
	links = []
	kinds = []
	columns = []
	sent = []
	for field in fields:
		links.append(field.get_base_script() == Link)
		var kind: int = TYPE_NIL
		for property in field.get_script_property_list():
			if property.name == "value": kind = property.type
		kinds.append(kind)
		columns.append(tables[field])
		var record: Array = []
		record.resize(tables[field].size())
		sent.append(record)
	based.resize(columns[0].size() if not columns.empty() else 0)
	motion = [fields.find(MT_Position), fields.find(MT_Velocity)]
	if motion[0] == -1: motion[1] = -1

func values(entity: int) -> Array:
	var ids: Array = tables[MT_NetId]
	var result: Array = []
	for slot in columns.size():
		var value = columns[slot][entity]
		if value == null: continue
		if links[slot]: value = ids[value]
		result.append([slot, value])
	return result


func update(delta: float) -> void:
	step = delta
	var tuning = tables[MT_NetTuning][id]
	chunk = MT_NetTuning.read(tuning, "chunk", CHUNK)
	refresh = MT_NetTuning.read(tuning, "refresh", REFRESH)
	epsilon = MT_NetTuning.read(tuning, "epsilon", EPSILON)
	learn()
	var wire: Array = tables[MT_NetWire][id]
	var ids: Array = tables[MT_NetId]
	for packet in wire[MT_NetWire.INBOX]:
		for message in packet:
			if message[0] != MT_NetWire.JOIN: continue
			var burst: Array = []
			for subscriber in subscribers: burst.append([MT_NetWire.APPEAR, ids[subscriber], values(subscriber), tick])
			wire[MT_NetWire.OUTBOX].append([message[1], true, burst])
	wire[MT_NetWire.INBOX].clear()
	if not events.empty(): wire[MT_NetWire.OUTBOX].append([MT_NetWire.EVERYONE, true, events.duplicate()])
	events.clear()
	tick+= 1
	var changed: Dictionary = {}
	if motion[0] != -1: moves(changed)
	for slot in columns.size():
		if slot == motion[0] or slot == motion[1]: continue
		scan(slot, changed, ids)
	var state: Array = [[MT_NetWire.TICK, tick]]
	for subscriber in subscribers:
		if not changed.has(subscriber): continue
		state.append([MT_NetWire.STATE, ids[subscriber], changed[subscriber], tick])
		if state.size() == chunk:
			wire[MT_NetWire.OUTBOX].append([MT_NetWire.EVERYONE, false, state])
			state = []
	if not state.empty(): wire[MT_NetWire.OUTBOX].append([MT_NetWire.EVERYONE, false, state])

func moves(changed: Dictionary) -> void:
	var at: int = motion[0]
	var by: int = motion[1]
	var positions: Array = columns[at]
	var known: Array = sent[at]
	var velocities: Array = columns[by] if by != -1 else []
	var heard: Array = sent[by] if by != -1 else []
	for subscriber in subscribers:
		var position = positions[subscriber]
		if position == null: continue
		var velocity = velocities[subscriber] if by != -1 else null
		var guess = known[subscriber]
		var moved: bool = guess == null or (tick + subscriber)%refresh == 0
		if not moved:
			var last = heard[subscriber] if by != -1 else null
			if (velocity != null) != (last != null): moved = true
			else:
				if last != null: guess+= last*step*(tick - based[subscriber])
				moved = guess.distance_to(position) > epsilon
		if not moved: continue
		known[subscriber] = position
		based[subscriber] = tick
		var pairs: Array = [[at, position]]
		if velocity != null:
			heard[subscriber] = velocity
			pairs.append([by, velocity])
		changed[subscriber] = pairs

func scan(slot: int, changed: Dictionary, ids: Array) -> void:
	var column: Array = columns[slot]
	var record: Array = sent[slot]
	var link: bool = links[slot]
	var kind: int = kinds[slot]
	for subscriber in subscribers:
		var value = column[subscriber]
		if value == null: continue
		if link: value = ids[value]
		var last = record[subscriber]
		var send: bool = last == null or (tick + subscriber)%refresh == 0
		if not send:
			match kind:
				TYPE_VECTOR3: send = last.distance_to(value) > epsilon
				TYPE_TRANSFORM: send = last.origin.distance_to(value.origin) > epsilon or not last.basis.is_equal_approx(value.basis)
				TYPE_REAL: send = abs(last - value) > epsilon
				_: send = typeof(last) != typeof(value) or last != value
		if not send: continue
		record[subscriber] = value
		if changed.has(subscriber): changed[subscriber].append([slot, value])
		else: changed[subscriber] = [[slot, value]]
