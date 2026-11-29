# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Embodiment
extends Functor


func needs() -> Array: return [MT_Scene]

func owns() -> Array: return [Root]

func uses() -> Array: return [Proxy]

func exit(entity: int) -> void: tables[Proxy][entity].queue_free()
