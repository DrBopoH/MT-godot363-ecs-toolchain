# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_RelativeEuler
extends MT_Look


func update(_delta: float) -> void:
	var look: int = tables[MT_Trigger][id]
	var sensitivity: float = tables[MT_Sensitivity][id]
	var limits: Vector2 = tables[MT_PitchLimits][id]
	var grip = tables[MT_Mask][id]
	for subscriber in subscribers:
		if grip != null and grip != 0 and (tables[MT_Held][subscriber] == null or tables[MT_Held][subscriber] & grip != grip): continue
		var motion: Vector2 = tables[MT_Axes][subscriber].get(look, Vector2.ZERO)
		var orientation: Vector3 = tables[MT_Orientation][subscriber]
		orientation.y-= motion.x*sensitivity
		orientation.x = clamp(orientation.x - motion.y*sensitivity, deg2rad(limits.x), deg2rad(limits.y))
		tables[MT_Orientation][subscriber] = orientation
