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
var duration: float = -1.0
var running: float = -1.0
var quitting: float = -1.0
var reader: Thread = Thread.new()
var mutex: Mutex = Mutex.new()
var commands: Array = []


func _ready() -> void:
	var rate: int = 60
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--rate="): rate = int(argument.split("=")[1])
		if argument.begins_with("--autostart="): autostart = float(argument.split("=")[1])
		if argument.begins_with("--duration="): duration = float(argument.split("=")[1])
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
	note(Note.INFO, "host on port %d at %d Hz, waiting for start (type help)" % [PORT, rate])
	reader.start(self, "read")


func read(_unused) -> void:
	while true:
		var line: String = OS.read_string_from_stdin()
		if line.empty(): return
		mutex.lock()
		commands.append(line.strip_edges())
		mutex.unlock()
		if line.begins_with("shutdown"): return

func command(line: String) -> void:
	var words: PoolStringArray = line.split(" ", false)
	if words.empty(): return
	match words[0]:
		"start": start()
		"status": note(Note.INFO, "%d Hz, phase %s, %s, guests %s" % [Engine.iterations_per_second, Polygon.PHASES[clamp(phase, 0, Polygon.PHASES.size() - 1)].name, "running" if polygon.phases.running else "waiting", pilots.keys()])
		"rate":
			if words.size() < 2 or polygon.phases.running:
				note(Note.WARN, "rate <hz>, only before start")
				return
			Engine.iterations_per_second = int(words[1])
			for peer in pilots: host.send(peer, {"rate": int(words[1])})
			note(Note.INFO, "tick rate %d Hz" % int(words[1]))
		"kick":
			if words.size() < 2 or not pilots.has(int(words[1])):
				note(Note.WARN, "kick <peer>, guests %s" % [pilots.keys()])
				return
			(link.peer as NetworkedMultiplayerENet).disconnect_peer(int(words[1]))
		"shutdown": shutdown(line.substr(8).strip_edges() if words.size() > 1 else "shutdown")
		"help": note(Note.INFO, "start | status | rate <hz> | kick <peer> | shutdown [reason]")
		_: note(Note.WARN, "unknown command %s, type help" % words[0])


func note(level: int, text: String) -> void: scheduler.composer.spawn([Note.new([level, text]), Transient.new(true)])

func admitted(peer: int, player: String) -> void:
	pilots[peer] = scheduler.composer.spawn(polygon.pilot(peer, false) + [Polygon.Nick.new(player)])
	note(Note.INFO, "joined %d as %s" % [peer, player])

func departed(peer: int) -> void:
	scheduler.composer.kill(pilots[peer])
	pilots.erase(peer)
	announced.erase(peer)
	note(Note.WARN, "left %d" % peer)

func message(peer: int, payload) -> void:
	if typeof(payload) == TYPE_DICTIONARY:
		if payload.has("color") and pilots.has(peer): scheduler.composer.add(pilots[peer], Polygon.Tint.new(Color(payload.color)))
		return
	var file: File = File.new()
	var path: String = session + "-reports.txt"
	file.open(path, File.READ_WRITE if file.file_exists(path) else File.WRITE)
	file.seek_end()
	file.store_line("== peer %d\n%s" % [peer, payload])
	file.close()
	note(Note.INFO, "report from %d saved" % peer)


func start() -> void:
	if polygon.phases.running: return
	polygon.phases.running = true
	running = 0.0
	note(Note.INFO, "run started with %d guests" % pilots.size())

func shutdown(reason: String) -> void:
	host.close(reason)
	link.pump()
	print("shutdown: %s" % reason)
	quitting = 0.5


func _process(_delta: float) -> void: meter.frame()

func _physics_process(delta: float) -> void:
	if quitting > 0.0:
		link.pump()
		quitting-= delta
		if quitting <= 0.0:
			if not reader.is_alive(): reader.wait_to_finish()
			get_tree().quit()
		return
	mutex.lock()
	var lines: Array = commands
	commands = []
	mutex.unlock()
	for line in lines: command(line)
	if running >= 0.0:
		running+= delta
		if duration > 0.0 and running >= duration: shutdown("duration %d s" % duration)
	link.pump()
	host.step()
	for peer in pilots: scheduler.composer.components.tables[Acked][pilots[peer]] = host.acks[peer]
	scheduler.update(delta)
	for peer in pilots:
		if announced.has(peer): continue
		announced[peer] = true
		host.send(peer, {"pilot": scheduler.composer.components.tables[NetId][pilots[peer]], "phase": phase, "rate": Engine.iterations_per_second})
	if autostart > 0.0 and not pilots.empty():
		autostart-= delta
		if autostart <= 0.0: start()
	if polygon.phases.index != phase:
		phase = polygon.phases.index
		for peer in pilots: host.send(peer, {"phase": phase, "rate": Engine.iterations_per_second})
	var traffic: Dictionary = link.sample() if meter.window + delta >= Meter.WINDOW else {}
	var line: String = meter.tick(delta, Polygon.PHASES[clamp(phase, 0, Polygon.PHASES.size() - 1)].name, traffic)
	if not line.empty(): note(Note.INFO, line)
	for entry in journal: print("%d %s" % [entry[0], entry[2]])
	journal.clear()
