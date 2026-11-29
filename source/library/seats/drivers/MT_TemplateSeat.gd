# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_TemplateSeat
extends MT_Embarkation


func enter(event: int) -> void:
	var joined: Array = tables[MT_NetJoined][event]
	requests.spawning.append([MT_Controlled.new(joined[0]), MT_Player.new(joined[1])] + MT_Template.instance(tables[MT_Template][id]))
