# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Sculpture
extends Functor


func needs() -> Array: return [MT_Pressed, MT_Released, Proxy, MT_Focus]

func owns() -> Array: return [MT_Intents, MT_Step, MT_Symmetry, MT_Tool]

func uses() -> Array: return [MT_Cells, MT_Pins]
