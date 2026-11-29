# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name Reconciliation
extends Functor


func needs() -> Array: return [Predicted, NetHistory, NetTrail, Position]

func owns() -> Array: return [NetWire, NetFields, Corrections]

func uses() -> Array: return [Acked, Orientation]
