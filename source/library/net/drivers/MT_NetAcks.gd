# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetAcks
extends MT_Acknowledgement


func update(_delta: float) -> void:
	var acks: Dictionary = tables[MT_NetWire][id][MT_NetWire.ACKS]
	for subscriber in subscribers:
		var peer: int = tables[MT_Controlled][subscriber]
		if acks.has(peer): tables[MT_Acked][subscriber] = acks[peer]
