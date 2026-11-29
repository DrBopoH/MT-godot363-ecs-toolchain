# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference


func deck() -> Scheduler: return Scheduler.new()

func test_steps_follow_their_curves() -> bool:
	var bounds: Vector2 = Vector2(2, 12)
	var linear: float = MT_LinearStep.new().advance(4.0, 1.0, bounds)
	var normal: float = MT_NormalStep.new().advance(4.0, 0.1, bounds)
	var exponential: float = MT_ExponentialStep.new().advance(4.0, log(2.0), bounds)
	var logarithmic: float = MT_LogarithmicStep.new().advance(4.0, log(2.0), bounds)
	return linear == 5.0 and normal == 5.0 and is_equal_approx(exponential, 8.0) and is_equal_approx(logarithmic, 8.0)

func test_scroll_steps_the_subject_within_bounds() -> bool:
	var scheduler: Scheduler = deck()
	scheduler.declare(["closer", "farther"])
	scheduler.open(MT_Latch, [])
	scheduler.open(MT_ScrollStep, [MT_Intents.new(scheduler.intent(["closer", "farther"]))])
	scheduler.open(MT_LinearStep, [MT_Step.new(1.0), MT_Subject.new(MT_Distance)])
	var camera: int = scheduler.composer.spawn([MT_Controlled.new(0), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({}), MT_Increments.new(0), MT_Range.new(Vector2(2, 4)), MT_Distance.new(3.0)])
	var distances: Array = scheduler.composer.components.table(MT_Distance)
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
	scheduler.open(MT_OrbitLever, [])
	var target: int = scheduler.composer.spawn([MT_Position.new(Vector3(1, 0, 0)), MT_Orientation.new(Vector3(0, PI/2, 0))])
	var camera: int = scheduler.composer.spawn([MT_Position.new(Vector3.ZERO), MT_Orientation.new(Vector3.ZERO), MT_Target.new(target), MT_Offset.new(Vector3(0, 0, 2)), MT_Distance.new(5.0)])
	scheduler.update(0.016)
	var position: Vector3 = scheduler.composer.components.table(MT_Position)[camera]
	var orientation: Vector3 = scheduler.composer.components.table(MT_Orientation)[camera]
	return position.is_equal_approx(Vector3(6, 0, 0)) and orientation.is_equal_approx(Vector3(0, PI/2, 0))
