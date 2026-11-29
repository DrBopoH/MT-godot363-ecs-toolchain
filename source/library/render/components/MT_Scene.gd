# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Scene
extends Reference

var value: PackedScene


func _init(_value: PackedScene) -> void: value = _value
