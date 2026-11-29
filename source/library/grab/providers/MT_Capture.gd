# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Capture
extends Functor


func needs() -> Array: return [MT_Pressed, MT_Released, Proxy, MT_Eye]

func owns() -> Array: return [MT_Trigger]

func uses() -> Array: return [MT_Grabber]
