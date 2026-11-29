# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

enum {PILOT, BOT, BODY, SHELL, CRATE, PROP}

const Controls = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd")
const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const ARENA_SCENE = preload("content/arena.tscn")
const SCENES: Dictionary = {
	PILOT: preload("content/eye.tscn"),
	-PILOT: preload("content/overview.tscn"),
	BOT: preload("content/bot.tscn"),
	BODY: preload("content/body.tscn"),
	PROP: preload("content/prop.tscn"),
	SHELL: preload("content/shell.tscn"),
	CRATE: preload("content/crate.tscn")
}
const ARENA: float = 30.0
const PHASES: Array = [
	{"name": "warmup", "time": 5.0, "bots": 0, "bodies": 10, "rate": 0.0},
	{"name": "light", "time": 20.0, "bots": 4, "bodies": 30, "rate": 2.0},
	{"name": "medium", "time": 20.0, "bots": 16, "bodies": 80, "rate": 8.0},
	{"name": "heavy", "time": 20.0, "bots": 48, "bodies": 200, "rate": 20.0},
	{"name": "cooldown", "time": 10.0, "bots": 0, "bodies": 10, "rate": 0.0}
]




class Kind:
	extends Reference
	var value: int
	func _init(_value: int) -> void: value = _value


class Tint:
	extends Reference
	var value: Color
	func _init(_value: Color) -> void: value = _value


class Run:
	extends Reference
	var value: Dictionary
	func _init(_value: Dictionary) -> void: value = _value


class Emitter:
	extends Reference
	var value: int
	func _init(_value: int) -> void: value = _value


class ReportFile:
	extends Reference
	var value: String
	func _init(_value: String) -> void: value = _value





class Probe:
	extends Reference
	var value: Dictionary
	func _init(_value: Dictionary) -> void: value = _value




class Paint:
	extends Functor
	func needs() -> Array: return [Tint, Proxy]
	func enter(entity: int) -> void:
		var node: Node = tables[Proxy][entity]
		if not node is MeshInstance: return
		var material: SpatialMaterial = SpatialMaterial.new()
		material.albedo_color = tables[Tint][entity]
		node.material_override = material


class Tag:
	extends Functor
	func needs() -> Array: return [MT_Player, Proxy]
	func enter(entity: int) -> void:
		var label: Label3D = Label3D.new()
		label.text = tables[MT_Player][entity]
		label.billboard = SpatialMaterial.BILLBOARD_ENABLED
		label.pixel_size = 0.01
		label.translation = Vector3(0, 0.8, 0)
		tables[Proxy][entity].add_child(label)


class Dress:
	extends Functor
	func needs() -> Array: return [Kind]
	func enter(entity: int) -> void:
		var kind: int = tables[Kind][entity]
		var look: int = BOT if kind == PILOT else PROP if kind == BODY else kind
		requests.appearing.append([entity, MT_Scene.new(SCENES[look])])


class Phases:
	extends Functor
	var elapsed: float = 0.0
	var bots: Array = []
	var bodies: Array = []
	var channel: int = 1000
	func needs() -> Array: return [Kind]
	func owns() -> Array: return [MT_Rng, Run, Emitter]
	func uses() -> Array: return [MT_Interval, MT_Position]
	func enter(entity: int) -> void:
		match tables[Kind][entity]:
			BOT: bots.append(entity)
			BODY: bodies.append(entity)
	func exit(entity: int) -> void:
		bots.erase(entity)
		bodies.erase(entity)
	func update(delta: float) -> void:
		var run: Dictionary = tables[Run][id]
		if run.done or not run.running: return
		elapsed+= delta
		if run.index == -1 or elapsed >= PHASES[run.index].time: advance(run)
		for bot in bots:
			var at: Vector3 = tables[MT_Position][bot]
			if abs(at.x) > ARENA: at.x = -sign(at.x)*ARENA
			if abs(at.z) > ARENA: at.z = -sign(at.z)*ARENA
			tables[MT_Position][bot] = at
	func advance(run: Dictionary) -> void:
		run.index+= 1
		elapsed = 0.0
		if run.index == PHASES.size():
			run.done = true
			note(MT_Note.INFO, "run finished")
			return
		var phase: Dictionary = PHASES[run.index]
		for i in phase.bots - bots.size(): requests.spawning.append(bot())
		for i in bots.size() - phase.bots: requests.dying.append(bots[i])
		for i in phase.bodies - bodies.size(): requests.spawning.append(body())
		for i in bodies.size() - phase.bodies: requests.dying.append(bodies[i])
		tables[MT_Interval][tables[Emitter][id]] = 1.0/phase.rate if phase.rate > 0.0 else 3600.0
		note(MT_Note.INFO, "phase %s: %d bots, %d bodies, %.0f/s" % [phase.name, phase.bots, phase.bodies, phase.rate])
	func bot() -> Array:
		var rng: RandomNumberGenerator = tables[MT_Rng][id]
		channel+= 1
		return [Kind.new(BOT), MT_Scene.new(SCENES[BOT]), MT_Controlled.new(channel), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({}),
			MT_Durations.new({}), MT_Clicked.new(0), MT_Sustained.new(0), MT_Direction.new(Vector3.ZERO), MT_Speed.new(4.0), MT_Velocity.new(Vector3.ZERO),
			MT_Position.new(Vector3(rng.randf_range(-ARENA, ARENA), 0.5, rng.randf_range(-ARENA, ARENA))), MT_Orientation.new(Vector3(0, rng.randf_range(-PI, PI), 0)),
			MT_Reload.new(0.0), MT_Countdown.new(0.0), MT_NetId.new(0)]
	func body() -> Array:
		var rng: RandomNumberGenerator = tables[MT_Rng][id]
		var at: Vector3 = Vector3(rng.randf_range(-10, 10), rng.randf_range(4, 14), rng.randf_range(-10, 10))
		return [Kind.new(BODY), MT_Scene.new(SCENES[BODY]), MT_Pose.new(Transform(Basis(), at)), MT_NetId.new(0)]
	func note(level: int, text: String) -> void: requests.spawning.append(MT_Journal.entry(level, text))
	static func pilot() -> Array:
		return [Kind.new(PILOT), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({}),
			MT_Durations.new({}), MT_Clicked.new(0), MT_Sustained.new(0), MT_Direction.new(Vector3.ZERO), MT_Speed.new(6.0), MT_Velocity.new(Vector3.ZERO),
			MT_Position.new(Vector3(0, 1.6, 12)), MT_Orientation.new(Vector3.ZERO), MT_Reload.new(0.0), MT_NetId.new(0), MT_Acked.new(0)]
	static func replicated() -> MT_NetFields: return MT_NetFields.new([Kind, MT_Position, MT_Velocity, MT_Orientation, MT_Pose, Transient, MT_Acked, Tint, MT_Player, Origin])
	static func seeded(value: int) -> RandomNumberGenerator:
		var made: RandomNumberGenerator = RandomNumberGenerator.new()
		made.seed = value
		return made
	static func shell() -> Array: return [Kind.new(SHELL), MT_Scene.new(SCENES[SHELL]), MT_Lifetime.new(2.0), MT_NetId.new(0)]
	static func crate() -> Array: return [Kind.new(CRATE), MT_Scene.new(SCENES[CRATE]), MT_Position.new(Vector3(0, 0.15, -12)), MT_Lifetime.new(3.0), MT_NetId.new(0)]


class Paintjob:
	extends Functor
	func needs() -> Array: return [MT_NetMessage]
	func owns() -> Array: return [MT_Seats]
	func enter(event: int) -> void:
		var message: Array = tables[MT_NetMessage][event]
		var seats: Dictionary = tables[MT_Seats][id]
		if typeof(message[1]) == TYPE_DICTIONARY and message[1].has("color") and seats.has(message[0]):
			requests.appearing.append([seats[message[0]], Tint.new(Color(message[1].color))])


class Reports:
	extends Functor
	func needs() -> Array: return [MT_NetMessage]
	func owns() -> Array: return [ReportFile]
	func enter(event: int) -> void:
		var message: Array = tables[MT_NetMessage][event]
		if typeof(message[1]) != TYPE_STRING: return
		var file: File = File.new()
		var path: String = tables[ReportFile][id]
		file.open(path, File.READ_WRITE if file.file_exists(path) else File.WRITE)
		file.seek_end()
		file.store_line("== peer %d\n%s" % message)
		file.close()
		requests.spawning.append(MT_Journal.entry(MT_Note.INFO, "report from %d saved" % message[0]))


class Watch:
	extends Functor
	var last: Dictionary = {}
	var seen: int = 0
	func needs() -> Array: return [MT_NetHistory, MT_Position]
	func owns() -> Array: return [MT_NetClock, MT_Corrections, Probe]
	func uses() -> Array: return [MT_Predicted]
	func exit(entity: int) -> void: last.erase(entity)
	func update(_delta: float) -> void:
		var probe: Dictionary = tables[Probe][id]
		var clock: Array = tables[MT_NetClock][id]
		var step: int = clock[0] - seen
		seen = clock[0]
		probe.arrivals[step] = probe.arrivals.get(step, 0) + 1
		var corrections: Array = tables[MT_Corrections][id]
		for shift in corrections: probe.fix = max(probe.fix, shift)
		corrections.clear()
		for subscriber in subscribers:
			if tables[MT_Predicted][subscriber] != null: continue
			var at: Vector3 = tables[MT_Position][subscriber]
			var moved: bool = last.has(subscriber) and last[subscriber][0].distance_to(at) > 0.0001
			if last.has(subscriber) and last[subscriber][1]:
				probe.moving+= 1
				if not moved: probe.stalls+= 1
			last[subscriber] = [at, moved]


class Greet:
	extends Functor
	func needs() -> Array: return [MT_NetJoined]
	func enter(event: int) -> void: requests.spawning.append(MT_Journal.entry(MT_Note.INFO, "joined %d as %s" % tables[MT_NetJoined][event]))


class Farewell:
	extends Functor
	func needs() -> Array: return [MT_NetLeft]
	func enter(event: int) -> void: requests.spawning.append(MT_Journal.entry(MT_Note.WARN, "left %d %s" % tables[MT_NetLeft][event]))


class Announce:
	extends Functor
	var index: int = -1
	func needs() -> Array: return [MT_Controlled, MT_Player, MT_NetId]
	func owns() -> Array: return [MT_NetWire, Run]
	func enter(entity: int) -> void: send(tables[MT_Controlled][entity], {"pilot": tables[MT_NetId][entity], "phase": tables[Run][id].index, "rate": Engine.iterations_per_second})
	func update(_delta: float) -> void:
		var run: Dictionary = tables[Run][id]
		if run.index == index: return
		index = run.index
		send(MT_NetWire.EVERYONE, {"phase": index, "rate": Engine.iterations_per_second})
	func send(target: int, payload: Dictionary) -> void: MT_NetWire.message(tables[MT_NetWire][id], target, payload)


class BenchCommands:
	extends Functor
	const MANUAL: Array = [
		["start", "start", "begin the staged run"],
		["status", "status", "rate, phase and guests"],
		["rate", "rate <hz>", "tick rate for everyone, only before start"],
		["shutdown", "shutdown [reason]", "close every guest and quit"]
	]
	func needs() -> Array: return [MT_Command]
	func owns() -> Array: return [MT_ConsoleWire, MT_Usage, Run, MT_Seats, MT_NetWire]
	func enter(event: int) -> void:
		var command: Array = tables[MT_Command][event]
		if MT_ConsoleWire.handles(tables[MT_Usage][id], command[1]): call("run_" + command[1], command[0], command[2])
	func say(client: int, text: String) -> void:
		MT_ConsoleWire.reply(tables[MT_ConsoleWire][id], client, text)
		requests.spawning.append(MT_Journal.entry(MT_Note.INFO, text))
	func run_start(client: int, _words: Array) -> void:
		var run: Dictionary = tables[Run][id]
		if run.running: return
		run.running = true
		say(client, "run started with %d guests" % tables[MT_Seats][id].size())
	func run_status(client: int, _words: Array) -> void:
		var run: Dictionary = tables[Run][id]
		say(client, "%d Hz, phase %s, %s, guests %s" % [Engine.iterations_per_second, PHASES[clamp(run.index, 0, PHASES.size() - 1)].name, "running" if run.running else "waiting", tables[MT_Seats][id].keys()])
	func run_rate(client: int, words: Array) -> void:
		if words.empty() or tables[Run][id].running:
			say(client, "rate <hz>, only before start")
			return
		Engine.iterations_per_second = int(words[0])
		MT_NetWire.message(tables[MT_NetWire][id], MT_NetWire.EVERYONE, {"rate": int(words[0])})
		say(client, "tick rate %d Hz" % int(words[0]))
	func run_shutdown(client: int, words: Array) -> void:
		var reason: String = MT_ConsoleWire.text(words, 0) if not words.empty() else "shutdown"
		MT_NetWire.close(tables[MT_NetWire][id], MT_NetWire.EVERYONE, reason)
		tables[Run][id].quit = true
		say(client, "shutdown: %s" % reason)


class Hearing:
	extends Functor
	func needs() -> Array: return [MT_NetMessage]
	func owns() -> Array: return [Run]
	func enter(event: int) -> void:
		var payload = tables[MT_NetMessage][event][1]
		if typeof(payload) != TYPE_DICTIONARY: return
		var run: Dictionary = tables[Run][id]
		if payload.has("pilot"): run.pilot = payload.pilot
		if payload.has("say"): requests.spawning.append(MT_Journal.entry(MT_Note.WARN, "server: %s" % payload.say))
		if payload.has("rate") and payload.rate != Engine.iterations_per_second:
			Engine.iterations_per_second = payload.rate
			requests.spawning.append(MT_Journal.entry(MT_Note.WARN, "tick rate %d Hz" % payload.rate))
		if payload.has("phase"):
			run.index = payload.phase
			run.done = run.index == PHASES.size()


class Adopt:
	extends Functor
	func owns() -> Array: return [Run, MT_NetIndex]
	func update(_delta: float) -> void:
		var run: Dictionary = tables[Run][id]
		if run.own != -1 or run.pilot == -1: return
		var own: int = tables[MT_NetIndex][id].get(run.pilot, -1)
		if own == -1 or tables[Proxy][own] == null: return
		run.own = own
		for component in [MT_Controlled.new(0), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({}), MT_Durations.new({}), MT_Clicked.new(0), MT_Sustained.new(0), MT_Direction.new(Vector3.ZERO), MT_Speed.new(6.0), MT_Velocity.new(Vector3.ZERO), MT_Predicted.new(true), MT_NetTrail.new({}), MT_Reload.new(0.0)]:
			requests.appearing.append([own, component])
		var eye: Camera = SCENES[PILOT].instance()
		eye.transform = Transform(Basis(Vector3(-0.35, 0, 0)), Vector3(0, 2.5, 5))
		tables[Proxy][own].add_child(eye)
		requests.spawning.append(MT_Journal.entry(MT_Note.INFO, "own pilot %d predicted locally" % run.pilot))
	func uses() -> Array: return [Proxy]




class Motion:
	extends Cassette

	func pipeline(deck: Scheduler) -> void:
		deck.open(MT_Resolver, [MT_Mask.new(deck.mask(["fire"])), MT_Threshold.new(0.3)])
		deck.open(MT_DirectionFromIntents, [MT_Directions.new(deck.intent(["right", "left", "up", "down", "forward", "back"]))])
		deck.open(MT_RelativeEuler, [MT_Trigger.new(deck.intent("look")), MT_Sensitivity.new(0.005), MT_PitchLimits.new(Vector2(-80, 80))])
		deck.open(MT_LocalThrust, [])
		deck.open(MT_LinearMovement, [])


class Simulation:
	extends Cassette

	var rng: MT_Rng = MT_Rng.new(Phases.seeded(42))
	var run: Run = Run.new({"running": true, "done": false, "index": -1, "quit": false})

	func pipeline(deck: Scheduler) -> void:
		deck.open(MT_WanderPilot, [MT_Moves.new(deck.intent(["forward", "left", "right", "fire"])), MT_Interval.new(0.8), rng])
		deck.include(Motion)
		deck.open(MT_HeldLauncher, [MT_Trigger.new(deck.intent("fire")), MT_Interval.new(0.25), MT_Template.new(Phases.shell()), MT_Speed.new(25.0)])
		var periodic: Functor = deck.open(MT_Periodic, [MT_Interval.new(3600.0), MT_Countdown.new(0.0), MT_Template.new(Phases.crate())])
		deck.open(MT_Expiry, [])
		deck.open(Phases, [rng, run, Emitter.new(periodic.id)])


class Render:
	extends Cassette

	func pipeline(deck: Scheduler) -> void:
		deck.open(MT_Instancer, [])
		deck.open(MT_DirectTranslator, [])
		deck.open(MT_DirectRotator, [])


class Tail:
	extends Cassette

	var journal: MT_Journal = MT_Journal.new([])

	func pipeline(deck: Scheduler) -> void:
		deck.open(MT_FileJournal, [journal, MT_JournalFile.new("user://bench/%d.log" % OS.get_unix_time())])
		deck.open(MT_PrintNotes, [])
		deck.open(OneTick, [])




class Solo:
	extends Cassette

	func pipeline(deck: Scheduler) -> void:
		.pipeline(deck)
		deck.composer.spawn(Phases.pilot() + [MT_Controlled.new(0), MT_Scene.new(SCENES[PILOT]), MT_Eye.new(true)])

	func providers(deck: Scheduler) -> void:
		deck.include(Controls)
		deck.open(MT_Latch, [])
		deck.open(MT_PoseReader, [])
		deck.open(MT_RaycastPicker, [MT_Trigger.new(deck.intent("fire"))])

	func drivers(deck: Scheduler) -> void:
		deck.open(MT_CursorAnchor, [])
		deck.include(Simulation)

	func actuators(deck: Scheduler) -> void:
		deck.open(MT_SpringFollow, [MT_Strength.new(25.0)])
		deck.include(Render)
		deck.open(Paint, [])
		deck.include(Tail)


class Host:
	extends Cassette

	var wire: MT_NetWire = MT_NetWire.new([[], []])
	var seats: MT_Seats = MT_Seats.new({})

	func providers(deck: Scheduler) -> void:
		deck.include(Controls)
		deck.open(MT_NetTransientEvents, [wire])
		deck.open(MT_Latch, [])
		deck.open(MT_PoseReader, [])

	func drivers(deck: Scheduler) -> void:
		deck.open(MT_TemplateSeat, [MT_Template.new(Phases.pilot())])
		deck.open(MT_ControlledTally, [seats])
		deck.open(MT_NetDisembark, [seats])
		deck.open(Greet, [])
		deck.open(Farewell, [])
		deck.open(Paintjob, [seats])
		deck.open(Reports, [ReportFile.new("user://bench/%d-reports.txt" % OS.get_unix_time())])
		deck.open(MT_NetAcks, [wire])
		deck.include(Simulation)

	func actuators(deck: Scheduler) -> void:
		deck.include(Render)
		deck.open(MT_NetSnapshotSend, [wire, MT_NetIssued.new(1), Phases.replicated()])
		deck.open(Announce, [wire, Run.new(deck.find(Run))])
		deck.include(MT_NetConsole)
		deck.open(BenchCommands, [MT_ConsoleWire.new(deck.find(MT_ConsoleWire)), MT_Usage.new(BenchCommands.MANUAL), Run.new(deck.find(Run)), seats, wire])
		deck.include(Tail)


class Guest:
	extends Cassette

	var wire: MT_NetWire = MT_NetWire.new([[], []])
	var fields: MT_NetFields = Phases.replicated()
	var clock: MT_NetClock = MT_NetClock.new([0, 0.0])
	var index: MT_NetIndex = MT_NetIndex.new({})
	var run: Run = Run.new({"running": true, "done": false, "index": -1, "pilot": -1, "own": -1})

	func pipeline(deck: Scheduler) -> void:
		.pipeline(deck)
		deck.composer.spawn([MT_Scene.new(SCENES[-PILOT])])

	func providers(deck: Scheduler) -> void:
		deck.include(Controls)
		deck.open(MT_NetTransientEvents, [wire])
		deck.open(MT_Latch, [])
		deck.open(MT_NetSnapshotReceive, [wire, index, fields, clock])

	func drivers(deck: Scheduler) -> void:
		deck.open(Hearing, [run])
		deck.open(Dress, [])
		deck.open(Adopt, [run, index])
		deck.include(Motion)
		deck.open(MT_NetInterpolate, [clock, MT_NetDelay.new(2), fields])
		deck.open(MT_NetReconcile, [wire, fields, MT_Corrections.new([])])
		deck.open(MT_HeldLauncher, [MT_Trigger.new(deck.intent("fire")), MT_Interval.new(0.25), MT_Template.new([MT_Scene.new(SCENES[SHELL]), MT_Lifetime.new(2.0)]), MT_Speed.new(25.0)])
		deck.open(MT_OwnExclusion, [])
		deck.open(MT_Expiry, [])

	func actuators(deck: Scheduler) -> void:
		deck.include(Render)
		deck.open(Paint, [])
		deck.open(Tag, [])
		deck.open(MT_PoseWriter, [])
		deck.include(Tail)


class Probes:
	extends Cassette

	var probe: Probe = Probe.new({"moving": 0, "stalls": 0, "arrivals": {}, "fix": 0.0})

	func pipeline(deck: Scheduler) -> void: deck.open(Watch, [MT_NetClock.new(deck.find(MT_NetClock)), MT_Corrections.new(deck.find(MT_Corrections)), probe])


class Backdrop:
	extends Cassette

	func pipeline(deck: Scheduler) -> void:
		.pipeline(deck)
		deck.composer.spawn([MT_Scene.new(SCENES[PILOT]), MT_Orbit.new(Vector3.ZERO), MT_Speed.new(15.0), MT_Position.new(Vector3(0, 14, 30)), MT_Orientation.new(Vector3.ZERO)])

	func drivers(deck: Scheduler) -> void: deck.open(MT_CircleOrbit, [])

	func actuators(deck: Scheduler) -> void: deck.include(Render)
