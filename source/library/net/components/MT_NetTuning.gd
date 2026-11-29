# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_NetTuning
extends Reference

var value: Dictionary


func _init(_value: Dictionary) -> void: value = _value


static func read(tuning, name: String, fallback): return tuning.get(name, fallback) if tuning != null else fallback
