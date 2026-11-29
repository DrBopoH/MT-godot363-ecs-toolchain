# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_History
extends Functor


func needs() -> Array: return [MT_Pressed]

func owns() -> Array: return [MT_Intents, MT_Focus, MT_Deck]
