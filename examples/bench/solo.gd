# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const Polygon = preload("Polygon.gd")
const Meter = preload("Meter.gd")

var polygon = Polygon.new()
var scheduler: MeteredScheduler = MeteredScheduler.new()
var meter = Meter.new(scheduler, "solo")
var inputs: IntentInputs
var journal: Array = []


func _ready() -> void:
	var rate: int = 60
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--rate="): rate = int(argument.split("=")[1])
	Engine.iterations_per_second = rate
	OS.vsync_enabled = false
	Engine.target_fps = 144
	polygon.arena(self)
	polygon.build(scheduler, self, Polygon.SOLO, [], 42, journal, "user://bench/%d-solo-%d.log" % [OS.get_unix_time(), rate])
	scheduler.composer.spawn(polygon.pilot(0, true))
	inputs = IntentInputs.new(scheduler, Polygon.INTENTS, Polygon.BINDINGS, "user://settings/bindings.blueprint")


func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _process(_delta: float) -> void: meter.frame()

func _physics_process(delta: float) -> void:
	scheduler.update(delta)
	var line: String = meter.tick(delta, Polygon.PHASES[min(polygon.phases.index, Polygon.PHASES.size() - 1)].name, {})
	if not line.empty(): scheduler.composer.spawn([Note.new([Note.INFO, line]), Transient.new(true)])
	for entry in journal: print("%d %s" % [entry[0], entry[2]])
	journal.clear()
	if polygon.phases.done: finish()

func finish() -> void:
	print(meter.report())
	set_physics_process(false)
