# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Traction
extends Functor


func needs() -> Array: return [MT_Grabbed, MT_Grip, MT_Position]

func owns() -> Array: return [MT_Strength]

func uses() -> Array: return [Proxy]
