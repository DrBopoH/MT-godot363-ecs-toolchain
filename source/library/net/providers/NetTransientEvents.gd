# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetTransientEvents
extends NetDispatch

const KINDS: Dictionary = {NetWire.JOIN: NetJoined, NetWire.LEAVE: NetLeft, NetWire.MESSAGE: NetMessage}


func update(_delta: float) -> void:
	var events: Array = tables[NetWire][id][NetWire.EVENTS]
	for event in events: requests.spawning.append([KINDS[event[0]].new([event[1], event[2]]), Transient.new(true)])
	events.clear()
