# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name Interpolation
extends Functor


func needs() -> Array: return [NetHistory]

func owns() -> Array: return [NetClock, NetDelay, NetFields]

func uses() -> Array: return tables[NetFields][id] + [Predicted]
