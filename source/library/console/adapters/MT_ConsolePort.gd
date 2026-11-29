# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_ConsolePort
extends Reference

var server: TCP_Server = TCP_Server.new()
var wire: Array
var clients: Dictionary = {}
var buffers: Dictionary = {}
var issued: int = 0


func _init(_wire: Array, port: int, address: String = "127.0.0.1") -> void:
	wire = MT_ConsoleWire.fill(_wire)
	server.listen(port, address)


func pump() -> void:
	while server.is_connection_available():
		issued+= 1
		clients[issued] = server.take_connection()
		buffers[issued] = ""
		wire[MT_ConsoleWire.CLIENTS][issued] = true
		MT_ConsoleWire.reply(wire, issued, "connected as %d, type help" % issued)
	for client in clients.keys(): read(client)
	var others: Array = []
	for message in wire[MT_ConsoleWire.OUTBOX]:
		if not clients.has(message[0]): others.append(message)
		elif message[1] == null: drop(message[0])
		else: clients[message[0]].put_data((message[1] + "\n").to_utf8())
	wire[MT_ConsoleWire.OUTBOX] = others

func read(client: int) -> void:
	var peer: StreamPeerTCP = clients[client]
	if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		drop(client)
		return
	var count: int = peer.get_available_bytes()
	if count == 0: return
	var lines: PoolStringArray = (buffers[client] + peer.get_utf8_string(count)).split("\n")
	buffers[client] = lines[lines.size() - 1]
	for i in lines.size() - 1:
		var line: String = lines[i].strip_edges()
		if not line.empty(): wire[MT_ConsoleWire.INBOX].append([client, line])

func drop(client: int) -> void:
	clients[client].disconnect_from_host()
	clients.erase(client)
	buffers.erase(client)
	wire[MT_ConsoleWire.CLIENTS].erase(client)
	wire[MT_ConsoleWire.LOGS].erase(client)

func close() -> void:
	for client in clients.keys(): drop(client)
	server.stop()
