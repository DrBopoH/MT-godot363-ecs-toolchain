# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_Journal
extends Reference

var value: Array


func _init(_value: Array) -> void: value = _value


static func entry(level: int, text: String) -> Array: return [MT_Note.new([level, text]), Transient.new(true)]
