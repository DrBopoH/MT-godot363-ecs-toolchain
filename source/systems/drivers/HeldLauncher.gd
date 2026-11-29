# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name HeldLauncher
extends Launching


func update(delta: float) -> void:
	var bit: int = 1 << tables[Trigger][id]
	for subscriber in subscribers:
		tables[Reload][subscriber]-= delta
		if not tables[Held][subscriber] & bit or tables[Reload][subscriber] > 0.0: continue
		tables[Reload][subscriber] = tables[Interval][id]
		var orientation: Vector3 = tables[Orientation][subscriber]
		var forward: Vector3 = -Basis(orientation).z
		var shot: Array = []
		for component in tables[Template][id]: shot.append(component)
		shot+= [Position.new(tables[Position][subscriber]), Orientation.new(orientation), Velocity.new(forward*tables[Speed][id])]
		requests.spawning.append(shot)
