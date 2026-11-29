# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const Polygon = preload("Polygon.gd")
const Perf = preload("Perf.gd")
const PORT: int = 19777

var deck: PerfScheduler
var perf
var run: Dictionary
var wire: Array
var probe: Dictionary
var guest: MT_NetGuest
var link: MT_NetLink
var inputs: MT_IntentInputs
var journal: Array = []
var address: String = ""
var nick: String = ""
var color: Color = Color(0.9, 0.5, 0.2)
var rate: int = 0
var report: String = ""
var closing: float = -1.0
var over: bool = false

signal noted(entry)
signal ended(report, problem)

var drive: int = -1


func _ready() -> void:
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--server=") and address.empty(): address = argument.split("=")[1]
		if argument.begins_with("--rate=") and rate == 0: rate = int(argument.split("=")[1])
		if argument == "--drive": drive = 0
	if address.empty(): address = "127.0.0.1"
	if rate == 0: rate = 60
	Engine.iterations_per_second = rate
	deck = PerfScheduler.new(self)
	perf = Perf.new(deck, "guest")
	add_child(Polygon.ARENA_SCENE.instance())
	deck.include(Polygon.Guest)
	wire = deck.find(MT_NetWire)
	journal = deck.find(MT_Journal)
	deck.include(Polygon.Probes)
	probe = deck.find(Polygon.Probe)
	run = deck.find(Polygon.Run)
	var peer: NetworkedMultiplayerENet = NetworkedMultiplayerENet.new()
	peer.create_client(address, PORT)
	if nick.empty(): nick = OS.get_model_name()
	perf.name = nick
	guest = MT_NetGuest.new(wire, nick)
	guest.send({"color": color.to_html(false)})
	guest.connect("departed", self, "departed")
	link = MT_NetLink.new(peer, guest)
	inputs = MT_IntentInputs.new([guest, deck], deck.intents, Polygon.BINDINGS, "user://settings/bindings.blueprint")
	inputs.screen = get_viewport().get_visible_rect().size
	note(MT_Note.INFO, "connecting to %s:%d" % [address, PORT])


func note(level: int, text: String) -> void: deck.composer.spawn(MT_Journal.entry(level, text))

func departed(_peer: int, reason: String) -> void:
	match reason:
		"": end("Connection to the server lost")
		"silent": end("Server not responding")
		_: end("Server closed: %s" % reason)

func finish() -> void:
	report = save()
	guest.send(report)
	note(MT_Note.INFO, "run finished, report sent")
	closing = 1.0

func save() -> String: return perf.save("user://bench/%d-guest-%d-report.txt" % [OS.get_unix_time(), Engine.iterations_per_second])

func leave() -> void: end("")

func end(problem: String) -> void:
	if over: return
	over = true
	if report.empty(): report = save()
	if not problem.empty():
		print(problem)
		emit_signal("noted", [OS.get_ticks_msec(), MT_Note.ERROR, problem])
	(link.peer as NetworkedMultiplayerENet).close_connection()
	set_physics_process(false)
	emit_signal("ended", report, problem)


func steer() -> void:
	drive+= 1
	if drive%90 == 1: inputs.push(deck.intent("forward"), true)
	if drive%90 == 46: inputs.push(deck.intent("forward"), false)
	if drive%150 == 1: inputs.push(deck.intent("left"), true)
	if drive%150 == 31: inputs.push(deck.intent("left"), false)
	if drive%120 == 60: inputs.push(deck.intent("fire"), true)
	if drive%120 == 90: inputs.push(deck.intent("fire"), false)


func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _process(_delta: float) -> void: perf.frame()

func _physics_process(delta: float) -> void:
	if drive >= 0 and run.own != -1: steer()
	if closing > 0.0:
		closing-= delta
		if closing <= 0.0:
			end("")
			return
	link.pump()
	deck.update(delta)
	if run.done and closing < 0.0: finish()
	var traffic: Dictionary = perf.network(link, guest, probe) if perf.window + delta >= Perf.WINDOW else {}
	var line: String = perf.tick(delta, Polygon.PHASES[clamp(run.index, 0, Polygon.PHASES.size() - 1)].name, traffic)
	if not line.empty(): note(MT_Note.INFO, line)
	for entry in journal: emit_signal("noted", entry)
	journal.clear()
