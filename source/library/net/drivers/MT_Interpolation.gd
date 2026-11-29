# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Interpolation
extends Functor


func needs() -> Array: return [MT_NetHistory]

func owns() -> Array: return [MT_NetClock, MT_NetDelay, MT_NetFields, MT_NetTuning]

func uses() -> Array: return tables[MT_NetFields][id] + [MT_Predicted]
