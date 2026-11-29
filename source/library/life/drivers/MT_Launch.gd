# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Launch
extends Functor


func needs() -> Array: return [MT_Held, MT_Position, MT_Orientation, MT_Reload]

func owns() -> Array: return [MT_Trigger, MT_Interval, MT_Template, MT_Speed]
