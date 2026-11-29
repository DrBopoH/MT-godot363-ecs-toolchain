# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetGuest
extends Reference

signal refused(peer)
signal departed(peer, reason)

var wire: Array
var token: String
var batch: Array = []
var heard: int = OS.get_ticks_msec()
var ping: int = 1000
var pinged: int = OS.get_ticks_msec() - 1000
var rtts: Array = []
var seq: int = 0
var limit: int = 3000
var contact: bool = false
var gone: bool = false


func _init(_wire: Array, _token: String) -> void:
	wire = MT_NetWire.fill(_wire)
	token = _token


func joined(peer: int) -> void:
	if peer == MT_NetWire.HOST: wire[MT_NetWire.OUTBOX].append([MT_NetWire.HOST, true, [[MT_NetWire.TICKET, token]]])

func left(peer: int) -> void:
	if peer == MT_NetWire.HOST: depart("")


func received(_peer: int, messages: Array) -> void:
	heard = OS.get_ticks_msec()
	contact = true
	var rest: Array = []
	for message in messages:
		match message[0]:
			MT_NetWire.PONG: rtts.append(OS.get_ticks_usec() - message[1])
			MT_NetWire.MESSAGE: wire[MT_NetWire.EVENTS].append([MT_NetWire.MESSAGE, MT_NetWire.HOST, message[1]])
			MT_NetWire.CLOSE: depart(message[1])
			_: rest.append(message)
	if not rest.empty(): wire[MT_NetWire.INBOX].append(rest)

func silence() -> int: return OS.get_ticks_msec() - heard

func depart(reason: String) -> void:
	if gone: return
	gone = true
	wire[MT_NetWire.EVENTS].append([MT_NetWire.LEAVE, MT_NetWire.HOST, reason])
	emit_signal("departed", MT_NetWire.HOST, reason)

func send(payload) -> void: batch.append([MT_NetWire.MESSAGE, payload])

func input(_channel: int, intent: int, value) -> void: batch.append([MT_NetWire.INPUT, intent, value])

func commit() -> void:
	if contact and silence() > limit: depart("silent")
	if OS.get_ticks_msec() - pinged >= ping:
		pinged = OS.get_ticks_msec()
		wire[MT_NetWire.OUTBOX].append([MT_NetWire.HOST, false, [[MT_NetWire.PING, OS.get_ticks_usec()]]])
	seq+= 1
	wire[MT_NetWire.CLOCK] = seq
	wire[MT_NetWire.OUTBOX].append([MT_NetWire.HOST, true, [[MT_NetWire.SEQ, seq]] + batch])
	batch = []

func targets(target: int) -> Array: return [target]
