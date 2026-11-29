# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const Polygon = preload("Polygon.gd")
const Perf = preload("Perf.gd")

var deck: PerfScheduler
var perf
var run: Dictionary
var inputs: MT_IntentInputs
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
	deck = PerfScheduler.new(self)
	perf = Perf.new(deck, "solo")
	perf.name = nick if not nick.empty() else OS.get_model_name()
	add_child(Polygon.ARENA_SCENE.instance())
	deck.include(Polygon.Solo)
	journal = deck.find(MT_Journal)
	run = deck.find(Polygon.Run)
	inputs = MT_IntentInputs.new(deck, deck.intents, Polygon.BINDINGS, "user://settings/bindings.blueprint")
	inputs.screen = get_viewport().get_visible_rect().size


func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _process(_delta: float) -> void: perf.frame()

func _physics_process(delta: float) -> void:
	deck.update(delta)
	var line: String = perf.tick(delta, Polygon.PHASES[clamp(run.index, 0, Polygon.PHASES.size() - 1)].name, {})
	if not line.empty(): deck.composer.spawn(MT_Journal.entry(MT_Note.INFO, line))
	for entry in journal: emit_signal("noted", entry)
	journal.clear()
	if run.done: finish()

func finish() -> void:
	set_physics_process(false)
	var report: String = perf.save("user://bench/%d-solo-%d-report.txt" % [OS.get_unix_time(), rate])
	print(report)
	emit_signal("ended", report, "")

func leave() -> void: emit_signal("ended", perf.report(), "")
