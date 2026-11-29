# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const Polygon = preload("Polygon.gd")
const Meter = preload("Meter.gd")
const PORT: int = 19777

var polygon = Polygon.new()
var scheduler: MeteredScheduler = MeteredScheduler.new()
var meter = Meter.new(scheduler, "guest")
var wire: Array = [[], []]
var guest: NetGuest
var link: NetLink
var inputs: IntentInputs
var journal: Array = []
var pilot: int = -1
var own: int = -1
var phase: int = -1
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
	polygon.arena(self)
	polygon.build(scheduler, self, Polygon.GUEST, wire, 42, journal, "user://bench/%d-guest-%d.log" % [OS.get_unix_time(), rate])
	camera = Camera.new()
	camera.translation = Vector3(0, 25, 30)
	camera.rotation_degrees = Vector3(-40, 0, 0)
	camera.far = 200.0
	add_child(camera)
	var peer: NetworkedMultiplayerENet = NetworkedMultiplayerENet.new()
	peer.create_client(address, PORT)
	if nick.empty(): nick = OS.get_model_name()
	meter.name = nick
	guest = NetGuest.new(wire, nick)
	guest.send({"color": color.to_html(false)})
	guest.connect("message", self, "message")
	guest.connect("departed", self, "departed")
	link = NetLink.new(peer, guest)
	tee = Tee.new([guest, scheduler])
	inputs = IntentInputs.new(tee, Polygon.INTENTS, Polygon.BINDINGS, "user://settings/bindings.blueprint")
	inputs.screen = get_viewport().get_visible_rect().size
	note(Note.INFO, "connecting to %s:%d" % [address, PORT])


func note(level: int, text: String) -> void: scheduler.composer.spawn([Note.new([level, text]), Transient.new(true)])

func message(payload) -> void:
	if payload.has("pilot"): pilot = payload.pilot
	if payload.has("rate") and payload.rate != Engine.iterations_per_second:
		Engine.iterations_per_second = payload.rate
		note(Note.WARN, "tick rate %d Hz" % payload.rate)
	if payload.has("phase") and payload.phase != phase:
		phase = payload.phase
		if phase == Polygon.PHASES.size(): finish()

func departed(_peer: int, reason: String) -> void:
	end("Server closed: %s" % reason if not reason.empty() else "Connection to the server lost")

func finish() -> void:
	report = meter.report()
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
		report = meter.report()
		save()
	if not problem.empty():
		print(problem)
		emit_signal("noted", [OS.get_ticks_msec(), Note.ERROR, problem])
	(link.peer as NetworkedMultiplayerENet).close_connection()
	set_physics_process(false)
	emit_signal("ended", report, problem)


func adopt() -> void:
	own = scheduler.composer.components.tables[NetIndex][scheduler.pipeline.systems[scheduler.pipeline.positions[NetReceive]].id].get(pilot, -1)
	if own == -1: return
	var proxy: Spatial = scheduler.composer.components.tables[Proxy][own]
	if proxy == null:
		own = -1
		return
	for component in [Controlled.new(0), Held.new(0), Pressed.new(0), Released.new(0), Axes.new({}), Durations.new({}), Clicked.new(0), Holding.new(0), Direction.new(Vector3.ZERO), Speed.new(6.0), Velocity.new(Vector3.ZERO), Predicted.new(true), NetTrail.new({})]:
		scheduler.composer.add(own, component)
	camera.get_parent().remove_child(camera)
	proxy.add_child(camera)
	camera.transform = Transform(Basis(Vector3(-0.35, 0, 0)), Vector3(0, 2.5, 5))
	note(Note.INFO, "own pilot %d predicted locally" % pilot)


func watch() -> void:
	var tables: Dictionary = scheduler.composer.components.tables
	var now: Dictionary = {}
	for entity in scheduler.composer.components.count:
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

func _process(_delta: float) -> void: meter.frame()

func _physics_process(delta: float) -> void:
	if drive >= 0 and own != -1: steer()
	if closing > 0.0:
		closing-= delta
		if closing <= 0.0:
			end("")
			return
	link.pump()
	if own != -1 and guest.silence() > SILENCE:
		end("Server not responding")
		return
	scheduler.update(delta)
	watch()
	var step: int = polygon.clock[0] - seen
	seen = polygon.clock[0]
	arrivals[step] = arrivals.get(step, 0) + 1
	if own == -1 and pilot != -1: adopt()
	var traffic: Dictionary = {}
	if meter.window + delta >= Meter.WINDOW:
		traffic = link.sample()
		var total: int = 0
		for rtt in guest.rtts: total+= rtt
		traffic["rtt"] = total/max(guest.rtts.size(), 1)
		guest.rtts.clear()
		var fix: float = 0.0
		for shift in polygon.reconcile.corrections: fix = max(fix, shift)
		polygon.reconcile.corrections.clear()
		traffic["fix"] = fix
		traffic["arrivals"] = arrivals
		traffic["stalls"] = 100.0*stalls/max(moving, 1)
		stalls = 0
		moving = 0
		arrivals = {}
	var line: String = meter.tick(delta, Polygon.PHASES[clamp(phase, 0, Polygon.PHASES.size() - 1)].name, traffic)
	if not line.empty(): note(Note.INFO, line)
	for entry in journal:
		print("%d %s" % [entry[0], entry[2]])
		emit_signal("noted", entry)
	journal.clear()
