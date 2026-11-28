# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const Polygon = preload("Polygon.gd")
const Meter = preload("Meter.gd")
const PORT: int = 19777

var polygon = Polygon.new()
var scheduler: MeteredScheduler = MeteredScheduler.new()
var meter = Meter.new(scheduler, "host")
var wire: Array = [[], []]
var host: NetHost
var link: NetLink
var journal: Array = []
var pilots: Dictionary = {}
var announced: Dictionary = {}
var session: String
var phase: int = -1
var autostart: float = -1.0


func _ready() -> void:
	var rate: int = 60
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--rate="): rate = int(argument.split("=")[1])
		if argument.begins_with("--autostart="): autostart = float(argument.split("=")[1])
	Engine.iterations_per_second = rate
	session = "user://bench/%d-host-%d" % [OS.get_unix_time(), rate]
	polygon.arena(self)
	polygon.build(scheduler, self, Polygon.HOST, wire, 42, journal, session + ".log")
	polygon.phases.running = false
	var peer: NetworkedMultiplayerENet = NetworkedMultiplayerENet.new()
	peer.server_relay = false
	peer.create_server(PORT, 8)
	host = NetHost.new(scheduler, wire, NetTicket.new())
	host.connect("admitted", self, "admitted")
	host.connect("departed", self, "departed")
	host.connect("message", self, "message")
	link = NetLink.new(peer, host)
	note(Note.INFO, "host on port %d at %d Hz, waiting for start" % [PORT, rate])


func note(level: int, text: String) -> void: scheduler.composer.spawn([Note.new([level, text]), Transient.new(true)])

func admitted(peer: int, player: String) -> void:
	pilots[peer] = scheduler.composer.spawn(polygon.pilot(peer, false))
	note(Note.INFO, "joined %d as %s" % [peer, player])

func departed(peer: int) -> void:
	scheduler.composer.kill(pilots[peer])
	pilots.erase(peer)
	announced.erase(peer)
	note(Note.WARN, "left %d" % peer)

func message(peer: int, payload) -> void:
	var file: File = File.new()
	var path: String = session + "-reports.txt"
	file.open(path, File.READ_WRITE if file.file_exists(path) else File.WRITE)
	file.seek_end()
	file.store_line("== peer %d\n%s" % [peer, payload])
	file.close()
	note(Note.INFO, "report from %d saved" % peer)


func start() -> void:
	polygon.phases.running = true
	note(Note.INFO, "run started with %d guests" % pilots.size())

func shutdown(reason: String) -> void:
	host.close(reason)
	link.pump()
	note(Note.WARN, "shutdown: %s" % reason)


func _process(_delta: float) -> void: meter.frame()

func _physics_process(delta: float) -> void:
	link.pump()
	host.step()
	for peer in pilots: scheduler.composer.components.tables[Acked][pilots[peer]] = host.acks[peer]
	scheduler.update(delta)
	for peer in pilots:
		if announced.has(peer): continue
		announced[peer] = true
		host.send(peer, {"pilot": scheduler.composer.components.tables[NetId][pilots[peer]]})
	if autostart > 0.0 and not pilots.empty():
		autostart-= delta
		if autostart <= 0.0: start()
	if polygon.phases.index != phase:
		phase = polygon.phases.index
		for peer in pilots: host.send(peer, {"phase": phase})
	var traffic: Dictionary = link.sample() if meter.window + delta >= Meter.WINDOW else {}
	var line: String = meter.tick(delta, Polygon.PHASES[clamp(phase, 0, Polygon.PHASES.size() - 1)].name, traffic)
	if not line.empty(): note(Note.INFO, line)
	for entry in journal: print("%d %s" % [entry[0], entry[2]])
	journal.clear()
