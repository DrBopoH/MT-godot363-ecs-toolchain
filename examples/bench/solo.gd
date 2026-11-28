# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const Polygon = preload("Polygon.gd")
const WINDOW: float = 5.0

var polygon = Polygon.new()
var scheduler: MeteredScheduler = MeteredScheduler.new()
var inputs: IntentInputs
var journal: Array = []
var window: float = 0.0
var frames: Array = []
var rows: Array = []


func _ready() -> void:
	var rate: int = 60
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--rate="): rate = int(argument.split("=")[1])
	Engine.iterations_per_second = rate
	polygon.arena(self)
	polygon.build(scheduler, self, Polygon.SOLO, [], 42, journal, "user://bench/%d-solo-%d.log" % [OS.get_unix_time(), rate])
	scheduler.composer.spawn(polygon.pilot(0, true))
	inputs = IntentInputs.new(scheduler, Polygon.INTENTS, Polygon.BINDINGS, "user://settings/bindings.blueprint")


func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _process(_delta: float) -> void: frames.append(Engine.get_frames_per_second())

func _physics_process(delta: float) -> void:
	scheduler.update(delta)
	window+= delta
	if window >= WINDOW: measure()
	for line in journal: print("%d %s" % [line[0], line[2]])
	journal.clear()

func measure() -> void:
	window = 0.0
	var sample: Dictionary = scheduler.sample()
	var phase: String = Polygon.PHASES[min(polygon.phases.index, Polygon.PHASES.size() - 1)].name
	var tick: int = 0
	var worst: Dictionary = {}
	for row in sample.systems:
		tick+= row.avg
		if worst.empty() or row.avg > worst.avg: worst = row
	var fps: float = 0.0
	for value in frames: fps+= value
	fps/= max(frames.size(), 1)
	frames.clear()
	rows.append([phase, fps, tick, worst.name, worst.avg, sample.births, sample.deaths])
	scheduler.composer.spawn([Note.new([Note.INFO, "%s fps %.0f tick %d us worst %s %d us born %d died %d" % rows[-1]]), Transient.new(true)])
