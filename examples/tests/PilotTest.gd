# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

const FORWARD: int = 0
const LEFT: int = 2
const RIGHT: int = 3
const FIRE: int = 4

class Test_Shell:
	extends Reference
	var value: bool
	func _init(_value: bool) -> void: value = _value


func shooter(scheduler: Scheduler, held: int) -> int:
	return scheduler.composer.spawn([MT_Held.new(held), MT_Position.new(Vector3(1, 0, 0)), MT_Orientation.new(Vector3(0, PI/2, 0)), MT_Reload.new(0.0)])

func launcher() -> Scheduler:
	var scheduler: Scheduler = Scheduler.new()
	scheduler.open(MT_HeldLauncher, [MT_Trigger.new(FIRE), MT_Interval.new(0.25), MT_Template.new([Test_Shell.new(true)]), MT_Speed.new(10.0)])
	return scheduler

func shells(scheduler: Scheduler) -> Array:
	var found: Array = []
	var table: Array = scheduler.composer.components.declare(Test_Shell)
	for id in scheduler.composer.components.count:
		if table[id] != null: found.append(id)
	return found


func test_held_trigger_launches_along_orientation() -> bool:
	var scheduler: Scheduler = launcher()
	shooter(scheduler, 1 << FIRE)
	scheduler.update(0.1)
	var found: Array = shells(scheduler)
	var tables: Dictionary = scheduler.composer.components.tables
	var velocity: Vector3 = tables[MT_Velocity][found[0]]
	return found.size() == 1 and tables[MT_Position][found[0]] == Vector3(1, 0, 0) and velocity.is_equal_approx(Vector3(-10, 0, 0))

func test_reload_limits_rate_and_release_stops() -> bool:
	var scheduler: Scheduler = launcher()
	var gun: int = shooter(scheduler, 1 << FIRE)
	for i in 10: scheduler.update(0.1)
	var burst: int = shells(scheduler).size()
	scheduler.composer.components.tables[MT_Held][gun] = 0
	for i in 10: scheduler.update(0.1)
	return burst == 4 and shells(scheduler).size() == 4

func test_idle_shooter_does_not_fire() -> bool:
	var scheduler: Scheduler = launcher()
	shooter(scheduler, 1 << FORWARD)
	for i in 5: scheduler.update(0.1)
	return shells(scheduler).empty()


func wander(seed_value: int) -> Array:
	var scheduler: Scheduler = Scheduler.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	scheduler.open(MT_Latch, [])
	scheduler.open(MT_WanderPilot, [MT_Moves.new([FORWARD, LEFT, RIGHT, FIRE]), MT_Interval.new(0.3), MT_Rng.new(rng)])
	var bots: Array = []
	for channel in [10, 11, 12]: bots.append(scheduler.composer.spawn([MT_Controlled.new(channel), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({}), MT_Countdown.new(0.0)]))
	var trace: Array = []
	for i in 30:
		scheduler.update(0.1)
		var row: Array = []
		for bot in bots: row.append(scheduler.composer.components.tables[MT_Held][bot])
		trace.append(row)
	return trace

func test_bots_press_like_players_and_repeat_by_seed() -> bool:
	var first: Array = wander(7)
	var again: Array = wander(7)
	var other: Array = wander(8)
	var pressed: bool = false
	for row in first:
		for held in row: pressed = pressed or held != 0
	return pressed and first == again and first != other
