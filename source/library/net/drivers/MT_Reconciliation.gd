# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Reconciliation
extends Functor


func needs() -> Array: return [MT_Predicted, MT_NetHistory, MT_NetTrail, MT_Position]

func owns() -> Array: return [MT_NetWire, MT_NetFields, MT_Corrections]

func uses() -> Array: return [MT_Acked, MT_Orientation]
