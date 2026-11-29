# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Tessellation
extends Functor


func needs() -> Array: return [MT_Cells, MT_Step, Proxy]

func owns() -> Array: return [MT_Distance]

func uses() -> Array: return [MT_Pins]
