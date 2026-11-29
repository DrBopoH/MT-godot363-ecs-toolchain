# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Look
extends Functor


func needs() -> Array: return [MT_Axes, MT_Orientation]

func owns() -> Array: return [MT_Trigger, MT_Sensitivity, MT_PitchLimits, MT_Mask]

func uses() -> Array: return [MT_Held]
