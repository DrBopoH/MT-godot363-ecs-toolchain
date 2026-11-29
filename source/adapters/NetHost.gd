# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetHost
extends Reference

signal refused(peer)

var sink: Object
var wire: Array
var ticket: NetTicket
var players: Dictionary = {}
var held: Dictionary = {}
var queues: Dictionary = {}
var acks: Dictionary


func _init(_sink: Object, _wire: Array, _ticket: NetTicket) -> void:
	sink = _sink
	wire = NetWire.fill(_wire)
	acks = wire[NetWire.ACKS]
	ticket = _ticket


func joined(_peer: int) -> void: return

func left(peer: int) -> void:
	if not players.has(peer): return
	for intent in held[peer]: sink.input(peer, intent, false)
	held.erase(peer)
	players.erase(peer)
	queues.erase(peer)
	acks.erase(peer)
	wire[NetWire.EVENTS].append([NetWire.LEAVE, peer, ""])


func received(peer: int, messages: Array) -> void:
	if not players.has(peer):
		admit(peer, messages)
		return
	var rest: Array = []
	var queue: Array = queues[peer]
	for message in messages:
		match message[0]:
			NetWire.PING: wire[NetWire.OUTBOX].append([peer, false, [[NetWire.PONG, message[1]]]])
			NetWire.MESSAGE: wire[NetWire.EVENTS].append([NetWire.MESSAGE, peer, message[1]])
			NetWire.SEQ: queue.append([message[1], []])
			NetWire.INPUT: queue[-1][1].append(message)
			_: rest.append(message)
	if not rest.empty(): wire[NetWire.INBOX].append(rest)

func step() -> void:
	for peer in queues:
		var queue: Array = queues[peer]
		var take: int = 1 if queue.size() <= 3 else queue.size() - 2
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
	if messages[0][0] != NetWire.TICKET: return
	var player: String = ticket.verify(messages[0][1])
	if player.empty():
		emit_signal("refused", peer)
		return
	players[peer] = player
	held[peer] = {}
	queues[peer] = []
	acks[peer] = 0
	wire[NetWire.INBOX].append([[NetWire.JOIN, peer]])
	wire[NetWire.EVENTS].append([NetWire.JOIN, peer, player])


func send(peer: int, payload) -> void: wire[NetWire.OUTBOX].append([peer, true, [[NetWire.MESSAGE, payload]]])

func close(reason: String) -> void: wire[NetWire.OUTBOX].append([NetWire.EVERYONE, true, [[NetWire.CLOSE, reason]]])


func commit() -> void: return

func targets(target: int) -> Array: return players.keys() if target == NetWire.EVERYONE else [target]
