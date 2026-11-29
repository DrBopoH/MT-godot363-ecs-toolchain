# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetReception
extends Functor


func needs() -> Array: return [MT_NetId]

func owns() -> Array: return [MT_NetWire, MT_NetIndex, MT_NetFields, MT_NetClock, MT_NetTuning]

func uses() -> Array: return tables[MT_NetFields][id] + [MT_NetHistory]
