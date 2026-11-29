# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const CRATE = preload("res://addons/MT-godot363-ecs-toolchain/content/blueprints/crate.blueprint")

var deck: Scheduler


class Dispenser:
	extends Cassette

	func drivers(deck: Scheduler) -> void:
		deck.open(Periodic, [Interval.new(1.0), Countdown.new(0.0), Template.new(CRATE)])
		deck.open(Expiry, [])

	func actuators(deck: Scheduler) -> void:
		deck.open(Instancer, [])
		deck.open(DirectTranslator, [])




func _ready() -> void:
	deck = Scheduler.new(self)
	deck.include(Dispenser)

func _physics_process(delta: float) -> void: deck.update(delta)
