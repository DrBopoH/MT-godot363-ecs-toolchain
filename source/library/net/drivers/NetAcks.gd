# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetAcks
extends Acknowledgement


func update(_delta: float) -> void:
	var acks: Dictionary = tables[NetWire][id][NetWire.ACKS]
	for subscriber in subscribers:
		var peer: int = tables[Controlled][subscriber]
		if acks.has(peer): tables[Acked][subscriber] = acks[peer]
