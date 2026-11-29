# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetWire
extends Reference

enum {APPEAR, STATE, VANISH, JOIN, INPUT, TICKET, PING, PONG, CLOSE, MESSAGE, SEQ, TICK, LEAVE}
enum {INBOX, OUTBOX, CLOCK, EVENTS, ACKS}
enum {TARGET, RELIABLE, MESSAGES}

const HOST: int = 1
const EVERYONE: int = 0

var value: Array


func _init(_value: Array) -> void: value = fill(_value)


static func message(wire: Array, target: int, payload) -> void: wire[OUTBOX].append([target, true, [[MESSAGE, payload]]])

static func close(wire: Array, target: int, reason: String) -> void: wire[OUTBOX].append([target, true, [[CLOSE, reason]]])

static func fill(wire: Array) -> Array:
	var blank: Array = [[], [], 0, [], {}]
	for slot in range(wire.size(), blank.size()): wire.append(blank[slot])
	return wire
