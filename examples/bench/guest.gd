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
var clock: Array
var corrections: Array
var guest: NetGuest
var link: NetLink
var inputs: IntentInputs
var journal: Array = []
var camera: Camera
var address: String = ""
var nick: String = ""
var color: Color = Color(0.9, 0.5, 0.2)
var rate: int = 0
var report: String = ""
var closing: float = -1.0
var over: bool = false

signal noted(entry)
signal ended(report, problem)

const SILENCE: int = 3000
var seen: int = 0
var drive: int = -1
var tee: Tee
var last: Dictionary = {}
var moving: int = 0
var stalls: int = 0
var arrivals: Dictionary = {}


class Tee:
	extends Reference
	var sinks: Array
	func _init(_sinks: Array) -> void: sinks = _sinks
	func input(channel: int, intent: int, value) -> void:
		for sink in sinks: sink.input(channel, intent, value)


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
	wire = deck.find(NetWire)
	journal = deck.find(Journal)
	clock = deck.find(NetClock)
	corrections = deck.find(Corrections)
	run = deck.find(Polygon.Run)
	camera = Camera.new()
	camera.translation = Vector3(0, 25, 30)
	camera.rotation_degrees = Vector3(-40, 0, 0)
	camera.far = 200.0
	add_child(camera)
	var peer: NetworkedMultiplayerENet = NetworkedMultiplayerENet.new()
	peer.create_client(address, PORT)
	if nick.empty(): nick = OS.get_model_name()
	perf.name = nick
	guest = NetGuest.new(wire, nick)
	guest.send({"color": color.to_html(false)})
	guest.connect("departed", self, "departed")
	link = NetLink.new(peer, guest)
	tee = Tee.new([guest, deck])
	inputs = IntentInputs.new(tee, Polygon.INTENTS, Polygon.BINDINGS, "user://settings/bindings.blueprint")
	inputs.screen = get_viewport().get_visible_rect().size
	note(Note.INFO, "connecting to %s:%d" % [address, PORT])


func note(level: int, text: String) -> void: deck.composer.spawn([Note.new([level, text]), Transient.new(true)])

func departed(_peer: int, reason: String) -> void:
	end("Server closed: %s" % reason if not reason.empty() else "Connection to the server lost")

func finish() -> void:
	report = perf.report()
	guest.send(report)
	save()
	note(Note.INFO, "run finished, report sent")
	closing = 1.0

func save() -> void:
	var file: File = File.new()
	file.open("user://bench/%d-guest-%d-report.txt" % [OS.get_unix_time(), Engine.iterations_per_second], File.WRITE)
	file.store_string(report)
	file.close()

func leave() -> void: end("")

func end(problem: String) -> void:
	if over: return
	over = true
	if report.empty():
		report = perf.report()
		save()
	if not problem.empty():
		print(problem)
		emit_signal("noted", [OS.get_ticks_msec(), Note.ERROR, problem])
	(link.peer as NetworkedMultiplayerENet).close_connection()
	set_physics_process(false)
	emit_signal("ended", report, problem)


func watch() -> void:
	var tables: Dictionary = deck.composer.components.tables
	var now: Dictionary = {}
	for entity in deck.composer.components.count:
		if tables[NetHistory][entity] == null or tables[Predicted][entity] != null or tables[Position][entity] == null: continue
		now[entity] = tables[Position][entity]
		if not last.has(entity): continue
		var was: Array = last[entity]
		var moved: bool = was[0].distance_to(now[entity]) > 0.0001
		if was[1]:
			moving+= 1
			if not moved: stalls+= 1
		now[entity] = [now[entity], moved]
	for entity in now:
		if typeof(now[entity]) != TYPE_ARRAY: now[entity] = [now[entity], false]
	last = now


func steer() -> void:
	drive+= 1
	if drive%90 == 1: tee.input(0, Polygon.FORWARD, true)
	if drive%90 == 46: tee.input(0, Polygon.FORWARD, false)
	if drive%150 == 1: tee.input(0, Polygon.LEFT, true)
	if drive%150 == 31: tee.input(0, Polygon.LEFT, false)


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
	if run.pilot != -1 and guest.silence() > SILENCE:
		end("Server not responding")
		return
	deck.update(delta)
	if run.done and closing < 0.0: finish()
	watch()
	var step: int = clock[0] - seen
	seen = clock[0]
	arrivals[step] = arrivals.get(step, 0) + 1
	var traffic: Dictionary = {}
	if perf.window + delta >= Perf.WINDOW:
		traffic = link.sample()
		var total: int = 0
		for rtt in guest.rtts: total+= rtt
		traffic["rtt"] = total/max(guest.rtts.size(), 1)
		guest.rtts.clear()
		var fix: float = 0.0
		for shift in corrections: fix = max(fix, shift)
		corrections.clear()
		traffic["fix"] = fix
		traffic["arrivals"] = arrivals
		traffic["stalls"] = 100.0*stalls/max(moving, 1)
		stalls = 0
		moving = 0
		arrivals = {}
	var line: String = perf.tick(delta, Polygon.PHASES[clamp(run.index, 0, Polygon.PHASES.size() - 1)].name, traffic)
	if not line.empty(): note(Note.INFO, line)
	for entry in journal:
		print("%d %s" % [entry[0], entry[2]])
		emit_signal("noted", entry)
	journal.clear()
