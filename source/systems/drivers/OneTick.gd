# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name OneTick
extends Transience


func always() -> bool: return true

func update(_delta: float) -> void:
	for subscriber in subscribers: requests.dying.append(subscriber)
