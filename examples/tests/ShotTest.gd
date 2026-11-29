# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference


func test_own_shots_from_the_server_are_dropped() -> bool:
	var deck: Scheduler = Scheduler.new()
	deck.open(MT_OwnExclusion, [])
	var own: int = deck.composer.spawn([MT_Position.new(Vector3.ZERO), MT_Predicted.new(true)])
	var other: int = deck.composer.spawn([MT_Position.new(Vector3.ZERO)])
	var mine: int = deck.composer.spawn([MT_NetId.new(5), Origin.new(own)])
	var theirs: int = deck.composer.spawn([MT_NetId.new(6), Origin.new(other)])
	var local: int = deck.composer.spawn([Origin.new(own), MT_Lifetime.new(1.0)])
	deck.update(0.016)
	var ids: Array = deck.composer.components.free
	return ids.has(mine) and not ids.has(theirs) and not ids.has(local)

func test_launcher_marks_the_shooter() -> bool:
	var deck: Scheduler = Scheduler.new()
	deck.declare(["fire"])
	deck.open(MT_HeldLauncher, [MT_Trigger.new(deck.intent("fire")), MT_Interval.new(0.25), MT_Template.new([MT_Lifetime.new(1.0)]), MT_Speed.new(10.0)])
	var gun: int = deck.composer.spawn([MT_Held.new(1), MT_Position.new(Vector3.ZERO), MT_Orientation.new(Vector3.ZERO), MT_Reload.new(0.0)])
	deck.update(0.016)
	var origins: Array = deck.composer.components.table(Origin)
	return origins.has(gun)
