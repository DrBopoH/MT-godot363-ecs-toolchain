# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetHost
extends Reference

signal refused(peer)

var sink: Object
var backlog: int = 3
var wire: Array
var ticket: MT_NetTicket
var players: Dictionary = {}
var held: Dictionary = {}
var queues: Dictionary = {}
var acks: Dictionary


func _init(_sink: Object, _wire: Array, _ticket: MT_NetTicket) -> void:
	sink = _sink
	wire = MT_NetWire.fill(_wire)
	acks = wire[MT_NetWire.ACKS]
	ticket = _ticket


func joined(_peer: int) -> void: return

func left(peer: int) -> void:
	if not players.has(peer): return
	for intent in held[peer]: sink.input(peer, intent, false)
	held.erase(peer)
	players.erase(peer)
	queues.erase(peer)
	acks.erase(peer)
	wire[MT_NetWire.EVENTS].append([MT_NetWire.LEAVE, peer, ""])


func received(peer: int, messages: Array) -> void:
	if not players.has(peer):
		admit(peer, messages)
		return
	var rest: Array = []
	var queue: Array = queues[peer]
	for message in messages:
		match message[0]:
			MT_NetWire.PING: wire[MT_NetWire.OUTBOX].append([peer, false, [[MT_NetWire.PONG, message[1]]]])
			MT_NetWire.MESSAGE: wire[MT_NetWire.EVENTS].append([MT_NetWire.MESSAGE, peer, message[1]])
			MT_NetWire.SEQ: queue.append([message[1], []])
			MT_NetWire.INPUT: queue[-1][1].append(message)
			_: rest.append(message)
	if not rest.empty(): wire[MT_NetWire.INBOX].append(rest)

func step() -> void:
	for peer in queues:
		var queue: Array = queues[peer]
		var take: int = 1 if queue.size() <= backlog else queue.size() - backlog + 1
		for i in min(take, queue.size()):
			var group: Array = queue.pop_front()
			for message in group[1]: apply(peer, message)
			acks[peer] = group[0]

func apply(peer: int, message: Array) -> void:
	if typeof(message[2]) == TYPE_BOOL:
		if message[2]: held[peer][message[1]] = true
		else: held[peer].erase(message[1])
	sink.input(peer, message[1], message[2])


func admit(peer: int, messages: Array) -> void:
	if messages[0][0] != MT_NetWire.TICKET: return
	var player: String = ticket.verify(messages[0][1])
	if player.empty():
		emit_signal("refused", peer)
		return
	players[peer] = player
	held[peer] = {}
	queues[peer] = []
	acks[peer] = 0
	wire[MT_NetWire.INBOX].append([[MT_NetWire.JOIN, peer]])
	wire[MT_NetWire.EVENTS].append([MT_NetWire.JOIN, peer, player])


func send(peer: int, payload) -> void: MT_NetWire.message(wire, peer, payload)

func close(reason: String) -> void: MT_NetWire.close(wire, MT_NetWire.EVERYONE, reason)


func commit() -> void: return

func targets(target: int) -> Array: return players.keys() if target == MT_NetWire.EVERYONE else [target]
