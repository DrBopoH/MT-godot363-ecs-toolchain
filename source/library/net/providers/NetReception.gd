# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name NetReception
extends Functor


func needs() -> Array: return [NetId]

func owns() -> Array: return [NetWire, NetIndex, NetFields, NetClock]

func uses() -> Array: return tables[NetFields][id] + [NetHistory]
