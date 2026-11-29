# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetSnapshotSend
extends NetTransmission

const CHUNK: int = 8
const REFRESH: int = 60
const EPSILON: float = 0.01

var events: Array = []
var tick: int = 0
var step: float = 0.0
var sent: Dictionary = {}
var based: Dictionary = {}
var links: Array = []
var motion: Array = [-1, -1]


func enter(entity: int) -> void:
	tables[NetId][entity] = tables[NetIssued][id]
	tables[NetIssued][id]+= 1
	events.append(appear(entity))
	remember(entity, values(entity))

func exit(entity: int) -> void:
	events.append([NetWire.VANISH, tables[NetId][entity]])
	sent.erase(entity)
	based.erase(entity)


func appear(entity: int) -> Array: return [NetWire.APPEAR, tables[NetId][entity], values(entity), tick]

func values(entity: int) -> Array:
	var fields: Array = tables[NetFields][id]
	if links.size() != fields.size(): learn(fields)
	var result: Array = []
	for slot in fields.size():
		var value = tables[fields[slot]][entity]
		if value == null: continue
		if links[slot]: value = tables[NetId][value]
		result.append([slot, value])
	return result

func learn(fields: Array) -> void:
	links = []
	for field in fields: links.append(field.get_base_script() == Link)
	motion = [fields.find(Position), fields.find(Velocity)]

func remember(entity: int, pairs: Array) -> void:
	var record: Dictionary = sent.get(entity, {})
	for pair in pairs:
		record[pair[0]] = pair[1]
		if pair[0] == motion[0]: based[entity] = tick
	sent[entity] = record


func changes(entity: int) -> Array:
	var fields: Array = tables[NetFields][id]
	var record: Dictionary = sent[entity]
	var refresh: bool = (tick + entity)%REFRESH == 0
	var moved: bool = refresh or drifted(entity, record)
	var result: Array = []
	for slot in fields.size():
		var value = tables[fields[slot]][entity]
		if value == null: continue
		if slot == motion[0] or slot == motion[1]:
			if moved: result.append([slot, value])
			continue
		if links[slot]: value = tables[NetId][value]
		if refresh or not record.has(slot) or differs(record[slot], value): result.append([slot, value])
	return result

func drifted(entity: int, record: Dictionary) -> bool:
	if motion[0] == -1: return false
	var position = tables[Position][entity]
	if position == null: return false
	if not record.has(motion[0]): return true
	var velocity = tables[Velocity][entity] if motion[1] != -1 else null
	if (velocity != null) != record.has(motion[1]): return true
	var guess: Vector3 = record[motion[0]]
	if velocity != null: guess+= record[motion[1]]*step*(tick - based[entity])
	return guess.distance_to(position) > EPSILON

func differs(a, b) -> bool:
	if typeof(a) != typeof(b): return true
	match typeof(a):
		TYPE_VECTOR3: return a.distance_to(b) > EPSILON
		TYPE_TRANSFORM: return a.origin.distance_to(b.origin) > EPSILON or not a.basis.is_equal_approx(b.basis)
		TYPE_REAL: return abs(a - b) > EPSILON
	return a != b


func update(delta: float) -> void:
	step = delta
	var wire: Array = tables[NetWire][id]
	for packet in wire[NetWire.INBOX]:
		for message in packet:
			if message[0] != NetWire.JOIN: continue
			var burst: Array = []
			for subscriber in subscribers: burst.append(appear(subscriber))
			wire[NetWire.OUTBOX].append([message[1], true, burst])
	wire[NetWire.INBOX].clear()
	if not events.empty(): wire[NetWire.OUTBOX].append([NetWire.EVERYONE, true, events.duplicate()])
	events.clear()
	tick+= 1
	var state: Array = [[NetWire.TICK, tick]]
	for subscriber in subscribers:
		var pairs: Array = changes(subscriber)
		if pairs.empty(): continue
		remember(subscriber, pairs)
		state.append([NetWire.STATE, tables[NetId][subscriber], pairs, tick])
		if state.size() == CHUNK:
			wire[NetWire.OUTBOX].append([NetWire.EVERYONE, false, state])
			state = []
	if not state.empty(): wire[NetWire.OUTBOX].append([NetWire.EVERYONE, false, state])
