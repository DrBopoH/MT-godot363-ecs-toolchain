# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name TemplateSeat
extends Embarkation


func enter(event: int) -> void:
	var joined: Array = tables[NetJoined][event]
	requests.spawning.append([Controlled.new(joined[0]), Player.new(joined[1])] + Template.instance(tables[Template][id]))
