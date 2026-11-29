# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

enum {PILOT, BOT, BODY, SHELL, CRATE}
enum {FORWARD, BACK, LEFT, RIGHT, FIRE, AIM, LOOK, UP, DOWN}

const INTENTS: Dictionary = {"forward": FORWARD, "back": BACK, "left": LEFT, "right": RIGHT, "fire": FIRE, "aim": AIM, "look": LOOK, "up": UP, "down": DOWN}
const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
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


class Nick:
	extends Reference
	var value: String
	func _init(_value: String) -> void: value = _value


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
	func needs() -> Array: return [Nick, Proxy]
	func enter(entity: int) -> void:
		var label: Label3D = Label3D.new()
		label.text = tables[Nick][entity]
		label.billboard = SpatialMaterial.BILLBOARD_ENABLED
		label.pixel_size = 0.01
		label.translation = Vector3(0, 0.8, 0)
		tables[Proxy][entity].add_child(label)


class Looks:
	extends Reference
	var value: Dictionary
	func _init(_value: Dictionary) -> void: value = _value


class Run:
	extends Reference
	var value: Dictionary
	func _init(_value: Dictionary) -> void: value = _value


class Emitter:
	extends Reference
	var value: int
	func _init(_value: int) -> void: value = _value


class Dress:
	extends Functor
	func needs() -> Array: return [Kind]
	func owns() -> Array: return [Looks]
	func enter(entity: int) -> void:
		var kind: int = tables[Kind][entity]
		var look: int = BOT if kind == PILOT else -BODY if kind == BODY else kind
		requests.appearing.append([entity, Scene.new(tables[Looks][id][look])])


class Phases:
	extends Functor
	var elapsed: float = 0.0
	var bots: Array = []
	var bodies: Array = []
	var channel: int = 1000
	func needs() -> Array: return [Kind]
	func owns() -> Array: return [Looks, Rng, Run, Emitter]
	func uses() -> Array: return [Interval, Position]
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
			var at: Vector3 = tables[Position][bot]
			if abs(at.x) > ARENA: at.x = -sign(at.x)*ARENA
			if abs(at.z) > ARENA: at.z = -sign(at.z)*ARENA
			tables[Position][bot] = at
	func advance(run: Dictionary) -> void:
		run.index+= 1
		elapsed = 0.0
		if run.index == PHASES.size():
			run.done = true
			note(Note.INFO, "run finished")
			return
		var phase: Dictionary = PHASES[run.index]
		for i in phase.bots - bots.size(): requests.spawning.append(bot())
		for i in bots.size() - phase.bots: requests.dying.append(bots[i])
		for i in phase.bodies - bodies.size(): requests.spawning.append(body())
		for i in bodies.size() - phase.bodies: requests.dying.append(bodies[i])
		tables[Interval][tables[Emitter][id]] = 1.0/phase.rate if phase.rate > 0.0 else 3600.0
		note(Note.INFO, "phase %s: %d bots, %d bodies, %.0f/s" % [phase.name, phase.bots, phase.bodies, phase.rate])
	func bot() -> Array:
		var rng: RandomNumberGenerator = tables[Rng][id]
		var scenes: Dictionary = tables[Looks][id]
		channel+= 1
		return [Kind.new(BOT), Scene.new(scenes[BOT]), Controlled.new(channel), Held.new(0), Pressed.new(0), Released.new(0), Axes.new({}),
			Durations.new({}), Clicked.new(0), Holding.new(0), Direction.new(Vector3.ZERO), Speed.new(4.0), Velocity.new(Vector3.ZERO),
			Position.new(Vector3(rng.randf_range(-ARENA, ARENA), 0.5, rng.randf_range(-ARENA, ARENA))), Orientation.new(Vector3(0, rng.randf_range(-PI, PI), 0)),
			Reload.new(0.0), Countdown.new(0.0), NetId.new(0)]
	func body() -> Array:
		var rng: RandomNumberGenerator = tables[Rng][id]
		var scenes: Dictionary = tables[Looks][id]
		var at: Vector3 = Vector3(rng.randf_range(-10, 10), rng.randf_range(4, 14), rng.randf_range(-10, 10))
		return [Kind.new(BODY), Scene.new(scenes[BODY]), Pose.new(Transform(Basis(), at)), NetId.new(0)]
	func note(level: int, text: String) -> void: requests.spawning.append([Note.new([level, text]), Transient.new(true)])



class Make:
	extends Reference

	static func scenes() -> Dictionary:
		var made: Dictionary = {}
		made[PILOT] = pack(camera_rig())
		made[BOT] = pack(box(Vector3(0.6, 0.6, 0.6), Color(0.9, 0.5, 0.2)))
		made[BODY] = pack(crate_body())
		made[-BODY] = pack(box(Vector3(0.8, 0.8, 0.8), Color(0.7, 0.7, 0.75)))
		made[SHELL] = pack(box(Vector3(0.15, 0.15, 0.4), Color(1, 0.9, 0.2)))
		made[CRATE] = pack(box(Vector3(0.3, 0.3, 0.3), Color(0.4, 0.8, 0.4)))
		return made

	static func box(size: Vector3, color: Color) -> MeshInstance:
		var mesh: CubeMesh = CubeMesh.new()
		mesh.size = size
		var material: SpatialMaterial = SpatialMaterial.new()
		material.albedo_color = color
		mesh.material = material
		var node: MeshInstance = MeshInstance.new()
		node.mesh = mesh
		return node

	static func crate_body() -> RigidBody:
		var body: RigidBody = RigidBody.new()
		var shape: CollisionShape = CollisionShape.new()
		shape.shape = BoxShape.new()
		shape.shape.extents = Vector3(0.4, 0.4, 0.4)
		body.add_child(shape)
		body.add_child(box(Vector3(0.8, 0.8, 0.8), Color(0.7, 0.7, 0.75)))
		return body

	static func camera_rig() -> Camera:
		var camera: Camera = Camera.new()
		camera.current = true
		camera.far = 200.0
		return camera

	static func pack(root: Node) -> PackedScene:
		for child in root.get_children(): child.owner = root
		var scene: PackedScene = PackedScene.new()
		scene.pack(root)
		root.free()
		return scene


	static func arena(root: Spatial) -> void:
		var floor_body: StaticBody = StaticBody.new()
		var shape: CollisionShape = CollisionShape.new()
		shape.shape = BoxShape.new()
		shape.shape.extents = Vector3(ARENA, 0.1, ARENA)
		floor_body.add_child(shape)
		floor_body.add_child(box(Vector3(ARENA*2, 0.2, ARENA*2), Color(0.25, 0.27, 0.3)))
		floor_body.translation = Vector3(0, -0.1, 0)
		root.add_child(floor_body)
		var light: DirectionalLight = DirectionalLight.new()
		light.rotation_degrees = Vector3(-50, 30, 0)
		root.add_child(light)


	static func seeded(value: int) -> RandomNumberGenerator:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = value
		return rng

	static func fields() -> NetFields: return NetFields.new([Kind, Position, Velocity, Orientation, Pose, Transient, Acked, Tint, Nick])

	static func pilot(channel: int, scenes: Dictionary) -> Array:
		var components: Array = [Kind.new(PILOT), Controlled.new(channel), Held.new(0), Pressed.new(0), Released.new(0), Axes.new({}),
			Durations.new({}), Clicked.new(0), Holding.new(0), Direction.new(Vector3.ZERO), Speed.new(6.0), Velocity.new(Vector3.ZERO),
			Position.new(Vector3(0, 1.6, 12)), Orientation.new(Vector3.ZERO), Reload.new(0.0), NetId.new(0), Acked.new(0)]
		if not scenes.empty(): components+= [Scene.new(scenes[PILOT]), Eye.new(true)]
		return components

	static func shell(scenes: Dictionary) -> Array: return [Kind.new(SHELL), Scene.new(scenes[SHELL]), Lifetime.new(2.0), NetId.new(0)]

	static func crate(scenes: Dictionary) -> Array: return [Kind.new(CRATE), Scene.new(scenes[CRATE]), Position.new(Vector3(0, 0.15, -12)), Lifetime.new(3.0), NetId.new(0)]



class Motion:
	extends Cassette

	func pipeline(deck: Scheduler) -> void:
		deck.open(Resolver, [Mask.new(1 << FIRE), Threshold.new(0.3)])
		deck.open(DirectionFromIntents, [Directions.new([RIGHT, LEFT, UP, DOWN, FORWARD, BACK])])
		deck.open(RelativeEuler, [Trigger.new(LOOK), Sensitivity.new(0.005), PitchLimits.new(Vector2(-80, 80))])
		deck.open(LocalThrust, [])
		deck.open(LinearMovement, [])


class Simulation:
	extends Cassette

	var looks: Looks = Looks.new(Make.scenes())
	var rng: Rng = Rng.new(Make.seeded(42))
	var run: Run = Run.new({"running": true, "done": false, "index": -1})

	func pipeline(deck: Scheduler) -> void:
		deck.open(WanderPilot, [Moves.new([FORWARD, LEFT, RIGHT, FIRE]), Interval.new(0.8), rng])
		deck.include(Motion)
		deck.open(HeldLauncher, [Trigger.new(FIRE), Interval.new(0.25), Template.new(Make.shell(looks.value)), Speed.new(25.0)])
		var periodic: Functor = deck.open(Periodic, [Interval.new(3600.0), Countdown.new(0.0), Template.new(Make.crate(looks.value))])
		deck.open(Expiry, [])
		deck.open(Phases, [looks, rng, run, Emitter.new(periodic.id)])


class Render:
	extends Cassette

	func pipeline(deck: Scheduler) -> void:
		deck.open(Instancer, [])
		deck.open(DirectTranslator, [])
		deck.open(DirectRotator, [])


class Tail:
	extends Cassette

	var journal: Journal = Journal.new([])

	func pipeline(deck: Scheduler) -> void:
		deck.open(FileJournal, [journal, JournalFile.new("user://bench/%d.log" % OS.get_unix_time())])
		deck.open(OneTick, [])




class Solo:
	extends Cassette

	func providers(deck: Scheduler) -> void:
		deck.open(Latch, [])
		deck.open(PoseReader, [])
		deck.open(RaycastPicker, [Trigger.new(FIRE)])

	func drivers(deck: Scheduler) -> void:
		deck.open(CursorAnchor, [])
		deck.include(Simulation)

	func actuators(deck: Scheduler) -> void:
		deck.open(SpringFollow, [Strength.new(25.0)])
		deck.include(Render)
		deck.open(Paint, [])
		deck.open(Tag, [])
		deck.include(Tail)


class Host:
	extends Cassette

	var wire: NetWire = NetWire.new([[], []])

	func providers(deck: Scheduler) -> void:
		deck.open(Latch, [])
		deck.open(PoseReader, [])

	func drivers(deck: Scheduler) -> void:
		deck.include(Simulation)

	func actuators(deck: Scheduler) -> void:
		deck.include(Render)
		deck.open(NetSnapshotSend, [wire, NetIssued.new(1), Make.fields()])
		deck.include(Tail)


class Guest:
	extends Cassette

	var wire: NetWire = NetWire.new([[], []])
	var fields: NetFields = Make.fields()
	var clock: NetClock = NetClock.new([0, 0.0])

	func providers(deck: Scheduler) -> void:
		deck.open(Latch, [])
		deck.open(NetSnapshotReceive, [wire, NetIndex.new({}), fields, clock])

	func drivers(deck: Scheduler) -> void:
		deck.open(Dress, [Looks.new(Make.scenes())])
		deck.include(Motion)
		deck.open(NetInterpolate, [clock, NetDelay.new(2), fields])
		deck.open(NetReconcile, [wire, fields, Corrections.new([])])

	func actuators(deck: Scheduler) -> void:
		deck.include(Render)
		deck.open(Paint, [])
		deck.open(Tag, [])
		deck.open(PoseWriter, [])
		deck.include(Tail)


class Backdrop:
	extends Cassette

	func drivers(deck: Scheduler) -> void: deck.open(CircleOrbit, [])

	func actuators(deck: Scheduler) -> void: deck.include(Render)
