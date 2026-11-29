# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference


func deck() -> Scheduler: return Scheduler.new()

func test_steps_follow_their_curves() -> bool:
	var bounds: Vector2 = Vector2(2, 12)
	var linear: float = LinearStep.new().advance(4.0, 1.0, bounds)
	var normal: float = NormalStep.new().advance(4.0, 0.1, bounds)
	var exponential: float = ExponentialStep.new().advance(4.0, log(2.0), bounds)
	var logarithmic: float = LogarithmicStep.new().advance(4.0, log(2.0), bounds)
	return linear == 5.0 and normal == 5.0 and is_equal_approx(exponential, 8.0) and is_equal_approx(logarithmic, 8.0)

func test_scroll_steps_the_subject_within_bounds() -> bool:
	var scheduler: Scheduler = deck()
	scheduler.declare(["closer", "farther"])
	scheduler.open(Latch, [])
	scheduler.open(ScrollStep, [Intents.new(scheduler.intent(["closer", "farther"]))])
	scheduler.open(LinearStep, [Step.new(1.0), Subject.new(Distance)])
	var camera: int = scheduler.composer.spawn([Controlled.new(0), Held.new(0), Pressed.new(0), Released.new(0), Axes.new({}), Increments.new(0), Bounds.new(Vector2(2, 4)), Distance.new(3.0)])
	var distances: Array = scheduler.composer.components.table(Distance)
	scheduler.input(0, scheduler.intent("farther"), true)
	scheduler.update(0.016)
	var farther: float = distances[camera]
	scheduler.input(0, scheduler.intent("farther"), false)
	scheduler.update(0.016)
	scheduler.input(0, scheduler.intent("farther"), true)
	scheduler.update(0.016)
	var capped: float = distances[camera]
	scheduler.update(0.016)
	return farther == 4.0 and capped == 4.0 and distances[camera] == 4.0

func test_lever_turns_with_the_target_and_takes_the_distance() -> bool:
	var scheduler: Scheduler = deck()
	scheduler.open(OrbitLever, [])
	var target: int = scheduler.composer.spawn([Position.new(Vector3(1, 0, 0)), Orientation.new(Vector3(0, PI/2, 0))])
	var camera: int = scheduler.composer.spawn([Position.new(Vector3.ZERO), Orientation.new(Vector3.ZERO), Target.new(target), Offset.new(Vector3(0, 0, 2)), Distance.new(5.0)])
	scheduler.update(0.016)
	var position: Vector3 = scheduler.composer.components.table(Position)[camera]
	var orientation: Vector3 = scheduler.composer.components.table(Orientation)[camera]
	return position.is_equal_approx(Vector3(6, 0, 0)) and orientation.is_equal_approx(Vector3(0, PI/2, 0))
