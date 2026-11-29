# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const Polygon = preload("Polygon.gd")
const Meter = preload("Meter.gd")

var scheduler: MeteredScheduler
var meter
var run: Dictionary
var inputs: IntentInputs
var journal: Array = []
var rate: int = 0
var nick: String = ""

signal noted(entry)
signal ended(report, problem)


func _ready() -> void:
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--rate=") and rate == 0: rate = int(argument.split("=")[1])
	if rate == 0: rate = 60
	Engine.iterations_per_second = rate
	scheduler = MeteredScheduler.new(self)
	meter = Meter.new(scheduler, "solo")
	meter.name = nick if not nick.empty() else OS.get_model_name()
	Polygon.Make.arena(self)
	scheduler.include(Polygon.Solo)
	journal = scheduler.find(Journal)
	run = scheduler.find(Polygon.Run)
	scheduler.composer.spawn(Polygon.Make.pilot(0, scheduler.find(Polygon.Looks)))
	inputs = IntentInputs.new(scheduler, Polygon.INTENTS, Polygon.BINDINGS, "user://settings/bindings.blueprint")
	inputs.screen = get_viewport().get_visible_rect().size


func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _process(_delta: float) -> void: meter.frame()

func _physics_process(delta: float) -> void:
	scheduler.update(delta)
	var line: String = meter.tick(delta, Polygon.PHASES[clamp(run.index, 0, Polygon.PHASES.size() - 1)].name, {})
	if not line.empty(): scheduler.composer.spawn([Note.new([Note.INFO, line]), Transient.new(true)])
	for entry in journal:
		print("%d %s" % [entry[0], entry[2]])
		emit_signal("noted", entry)
	journal.clear()
	if run.done: finish()

func finish() -> void:
	set_physics_process(false)
	var report: String = meter.report()
	print(report)
	var file: File = File.new()
	file.open("user://bench/%d-solo-%d-report.txt" % [OS.get_unix_time(), rate], File.WRITE)
	file.store_string(report)
	file.close()
	emit_signal("ended", report, "")

func leave() -> void: emit_signal("ended", meter.report(), "")
