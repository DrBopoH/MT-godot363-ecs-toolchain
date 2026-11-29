# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const Polygon = preload("Polygon.gd")
const Perf = preload("Perf.gd")
const PORT: int = 19777

var deck: PerfScheduler
var perf
var wire: Array
var run: Dictionary
var seats: Dictionary
var host: MT_NetHost
var link: MT_NetLink
var phase: int = -1
var autostart: float = -1.0
var duration: float = -1.0
var running: float = 0.0
var quitting: float = -1.0
var port: MT_ConsolePort
var console: Array


func _ready() -> void:
	var rate: int = 60
	var listen: int = 19778
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--rate="): rate = int(argument.split("=")[1])
		if argument.begins_with("--autostart="): autostart = float(argument.split("=")[1])
		if argument.begins_with("--duration="): duration = float(argument.split("=")[1])
		if argument.begins_with("--console="): listen = int(argument.split("=")[1])
	Engine.iterations_per_second = rate
	add_child(Polygon.ARENA_SCENE.instance())
	deck = PerfScheduler.new(self)
	deck.include(Polygon.Host)
	if "--debug-console" in OS.get_cmdline_args(): deck.include(MT_Debug)
	console = deck.find(MT_ConsoleWire)
	port = MT_ConsolePort.new(console, listen)
	wire = deck.find(MT_NetWire)
	run = deck.find(Polygon.Run)
	seats = deck.find(MT_Seats)
	run.running = false
	perf = Perf.new(deck, "host")
	var peer: NetworkedMultiplayerENet = NetworkedMultiplayerENet.new()
	peer.server_relay = false
	peer.create_server(PORT, 8)
	host = MT_NetHost.new(deck, wire, MT_NetTicket.new())
	link = MT_NetLink.new(peer, host)
	note(MT_Note.INFO, "host on port %d at %d Hz, waiting for start; console: nc 127.0.0.1 %d" % [PORT, rate, listen])


func note(level: int, text: String) -> void: deck.composer.spawn(MT_Journal.entry(level, text))


func order(line: String) -> void: console[MT_ConsoleWire.INBOX].append([MT_ConsoleWire.EVERYONE, line])


func _process(_delta: float) -> void: perf.frame()

func _physics_process(delta: float) -> void:
	if quitting > 0.0:
		link.pump()
		port.pump()
		quitting-= delta
		if quitting <= 0.0:
			port.close()
			get_tree().quit()
		return
	if run.running:
		running+= delta
		if duration > 0.0 and running >= duration and not run.quit: order("shutdown duration %d s" % duration)
	if autostart > 0.0 and not seats.empty():
		autostart-= delta
		if autostart <= 0.0: order("start")
	port.pump()
	link.pump()
	host.step()
	deck.update(delta)
	if run.quit: quitting = 0.5
	phase = run.index
	var traffic: Dictionary = link.sample() if perf.window + delta >= Perf.WINDOW else {}
	var line: String = perf.tick(delta, Polygon.PHASES[clamp(phase, 0, Polygon.PHASES.size() - 1)].name, traffic)
	if not line.empty(): note(MT_Note.INFO, line)

