# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name Cassette
extends Reference


func pipeline(deck: Scheduler) -> void:
	providers(deck)
	drivers(deck)
	actuators(deck)


func providers(_deck: Scheduler) -> void: pass

func drivers(_deck: Scheduler) -> void: pass

func actuators(_deck: Scheduler) -> void: pass
