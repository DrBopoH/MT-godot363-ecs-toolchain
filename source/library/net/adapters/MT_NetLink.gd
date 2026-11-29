# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetLink
extends Reference

var peer: NetworkedMultiplayerPeer
var end: Reference
var bytes_in: int = 0
var bytes_out: int = 0
var packets_in: int = 0
var packets_out: int = 0


func _init(_peer: NetworkedMultiplayerPeer, _end: Reference) -> void:
	peer = _peer
	end = _end
	peer.connect("peer_connected", end, "joined")
	peer.connect("peer_disconnected", end, "left")
	peer.connect("server_disconnected", end, "left", [MT_NetWire.HOST])
	peer.connect("connection_failed", end, "left", [MT_NetWire.HOST])
	end.connect("refused", peer, "disconnect_peer")


func pump() -> void:
	if peer.get_connection_status() == NetworkedMultiplayerPeer.CONNECTION_DISCONNECTED: return
	peer.poll()
	while peer.get_available_packet_count() > 0:
		var sender: int = peer.get_packet_peer()
		var packet: PoolByteArray = peer.get_packet()
		bytes_in+= packet.size()
		packets_in+= 1
		end.received(sender, bytes2var(packet))
	if peer.get_connection_status() != NetworkedMultiplayerPeer.CONNECTION_CONNECTED: return
	end.commit()
	if peer.get_connection_status() != NetworkedMultiplayerPeer.CONNECTION_CONNECTED: return
	var outbox: Array = end.wire[MT_NetWire.OUTBOX]
	for packet in outbox:
		var bytes: PoolByteArray = var2bytes(packet[MT_NetWire.MESSAGES])
		peer.transfer_mode = NetworkedMultiplayerPeer.TRANSFER_MODE_RELIABLE if packet[MT_NetWire.RELIABLE] else NetworkedMultiplayerPeer.TRANSFER_MODE_UNRELIABLE
		for target in end.targets(packet[MT_NetWire.TARGET]):
			peer.set_target_peer(target)
			peer.put_packet(bytes)
			bytes_out+= bytes.size()
			packets_out+= 1
	outbox.clear()


func sample() -> Dictionary:
	var result: Dictionary = {"bytes_in": bytes_in, "bytes_out": bytes_out, "packets_in": packets_in, "packets_out": packets_out}
	bytes_in = 0
	bytes_out = 0
	packets_in = 0
	packets_out = 0
	return result
