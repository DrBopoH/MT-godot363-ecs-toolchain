# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Autopilot
extends Functor


func needs() -> Array: return [MT_Controlled, MT_Held, MT_Countdown]

func owns() -> Array: return [MT_Moves, MT_Interval, MT_Rng]
