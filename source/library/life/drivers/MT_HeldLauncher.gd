# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_HeldLauncher
extends MT_Launch


func update(delta: float) -> void:
	var bit: int = 1 << tables[MT_Trigger][id]
	for subscriber in subscribers:
		tables[MT_Reload][subscriber]-= delta
		if not tables[MT_Held][subscriber] & bit or tables[MT_Reload][subscriber] > 0.0: continue
		tables[MT_Reload][subscriber] = tables[MT_Interval][id]
		var orientation: Vector3 = tables[MT_Orientation][subscriber]
		var forward: Vector3 = -Basis(orientation).z
		var shot: Array = MT_Template.instance(tables[MT_Template][id])
		shot+= [MT_Position.new(tables[MT_Position][subscriber]), MT_Orientation.new(orientation), MT_Velocity.new(forward*tables[MT_Speed][id]), Origin.new(subscriber)]
		requests.spawning.append(shot)
