# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NormalStep
extends MT_Gradation


func advance(value: float, steps: float, bounds: Vector2) -> float: return value + steps*(bounds.y - bounds.x)
