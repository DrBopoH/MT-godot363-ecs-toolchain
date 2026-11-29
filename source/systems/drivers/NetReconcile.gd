# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetReconcile
extends Reconciliation

var corrections: Array = []


var step: float = 0.0


func update(delta: float) -> void:
	step = delta
	var seq: int = tables[NetWire][id][NetWire.CLOCK]
	var fields: Array = tables[NetFields][id]
	var slots: Array = [fields.find(Position), fields.find(Orientation), fields.find(Acked), fields.find(Velocity)]
	for subscriber in subscribers:
		var trail: Dictionary = tables[NetTrail][subscriber]
		var history: Dictionary = tables[NetHistory][subscriber]
		if history.has(slots[2]) and history.has(slots[0]): correct(subscriber, trail, history, slots)
		trail[seq] = [tables[Position][subscriber], tables[Orientation][subscriber]]

func correct(entity: int, trail: Dictionary, history: Dictionary, slots: Array) -> void:
	var latest: Array = history[slots[2]][-1]
	if latest[0] <= trail.get(-1, 0) or not trail.has(latest[1]): return
	var server: Array = [NetInterpolate.reckon(history[slots[0]], history.get(slots[3], []), latest[0], step), null]
	if slots[1] != -1 and history.has(slots[1]):
		var turn: int = NetInterpolate.at(history[slots[1]], latest[0])
		if turn != -1: server[1] = history[slots[1]][turn][1]
	var mine: Array = trail[latest[1]]
	var shift: Vector3 = server[0] - mine[0]
	var turn: Vector3 = server[1] - mine[1] if server[1] != null else Vector3.ZERO
	corrections.append(shift.length())
	tables[Position][entity]+= shift
	if tables[Orientation][entity] != null: tables[Orientation][entity]+= turn
	for key in trail.keys():
		if key < 0: continue
		if key <= latest[1]: trail.erase(key)
		else: trail[key] = [trail[key][0] + shift, trail[key][1] + turn if trail[key][1] != null else null]
	trail[-1] = latest[0]
