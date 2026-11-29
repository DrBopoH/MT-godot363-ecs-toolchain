# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetTransientEvents
extends MT_NetDispatch

const KINDS: Dictionary = {MT_NetWire.JOIN: MT_NetJoined, MT_NetWire.LEAVE: MT_NetLeft, MT_NetWire.MESSAGE: MT_NetMessage}


func update(_delta: float) -> void:
	var events: Array = tables[MT_NetWire][id][MT_NetWire.EVENTS]
	for event in events: requests.spawning.append([KINDS[event[0]].new([event[1], event[2]]), Transient.new(true)])
	events.clear()
