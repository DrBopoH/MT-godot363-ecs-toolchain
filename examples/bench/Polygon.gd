# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

enum {SOLO, HOST, GUEST}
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


class Dress:
	extends Functor
	var scenes: Dictionary
	func needs() -> Array: return [Kind]
	func enter(entity: int) -> void:
		var kind: int = tables[Kind][entity]
		var look: int = BOT if kind == PILOT else -BODY if kind == BODY else kind
		requests.appearing.append([entity, Scene.new(scenes[look])])


class Phases:
	extends Functor
	var scenes: Dictionary
	var rng: RandomNumberGenerator
	var periodic: int
	var index: int = -1
	var elapsed: float = 0.0
	var bots: Array = []
	var bodies: Array = []
	var channel: int = 1000
	var done: bool = false
	var running: bool = true
	func needs() -> Array: return [Kind]
	func uses() -> Array: return [Interval, Position]
	func enter(entity: int) -> void:
		match tables[Kind][entity]:
			BOT: bots.append(entity)
			BODY: bodies.append(entity)
	func exit(entity: int) -> void:
		bots.erase(entity)
		bodies.erase(entity)
	func update(delta: float) -> void:
		if done or not running: return
		elapsed+= delta
		if index == -1 or elapsed >= PHASES[index].time: advance()
		for bot in bots:
			var at: Vector3 = tables[Position][bot]
			if abs(at.x) > ARENA: at.x = -sign(at.x)*ARENA
			if abs(at.z) > ARENA: at.z = -sign(at.z)*ARENA
			tables[Position][bot] = at
	func advance() -> void:
		index+= 1
		elapsed = 0.0
		if index == PHASES.size():
			done = true
			note(Note.INFO, "run finished")
			return
		var phase: Dictionary = PHASES[index]
		for i in phase.bots - bots.size(): requests.spawning.append(bot())
		for i in bots.size() - phase.bots: requests.dying.append(bots[i])
		for i in phase.bodies - bodies.size(): requests.spawning.append(body())
		for i in bodies.size() - phase.bodies: requests.dying.append(bodies[i])
		tables[Interval][periodic] = 1.0/phase.rate if phase.rate > 0.0 else 3600.0
		note(Note.INFO, "phase %s: %d bots, %d bodies, %.0f/s" % [phase.name, phase.bots, phase.bodies, phase.rate])
	func bot() -> Array:
		channel+= 1
		return [Kind.new(BOT), Scene.new(scenes[BOT]), Controlled.new(channel), Held.new(0), Pressed.new(0), Released.new(0), Axes.new({}),
			Durations.new({}), Clicked.new(0), Holding.new(0), Direction.new(Vector3.ZERO), Speed.new(4.0), Velocity.new(Vector3.ZERO),
			Position.new(Vector3(rng.randf_range(-ARENA, ARENA), 0.5, rng.randf_range(-ARENA, ARENA))), Orientation.new(Vector3(0, rng.randf_range(-PI, PI), 0)),
			Reload.new(0.0), Countdown.new(0.0), NetId.new(0)]
	func body() -> Array:
		var at: Vector3 = Vector3(rng.randf_range(-10, 10), rng.randf_range(4, 14), rng.randf_range(-10, 10))
		return [Kind.new(BODY), Scene.new(scenes[BODY]), Pose.new(Transform(Basis(), at)), NetId.new(0)]
	func note(level: int, text: String) -> void: requests.spawning.append([Note.new([level, text]), Transient.new(true)])



var scenes: Dictionary = {}
var phases: Phases


func _init() -> void:
	scenes[PILOT] = pack(camera_rig())
	scenes[BOT] = pack(box(Vector3(0.6, 0.6, 0.6), Color(0.9, 0.5, 0.2)))
	scenes[BODY] = pack(crate_body())
	scenes[-BODY] = pack(box(Vector3(0.8, 0.8, 0.8), Color(0.7, 0.7, 0.75)))
	scenes[SHELL] = pack(box(Vector3(0.15, 0.15, 0.4), Color(1, 0.9, 0.2)))
	scenes[CRATE] = pack(box(Vector3(0.3, 0.3, 0.3), Color(0.4, 0.8, 0.4)))


func box(size: Vector3, color: Color) -> MeshInstance:
	var mesh: CubeMesh = CubeMesh.new()
	mesh.size = size
	var material: SpatialMaterial = SpatialMaterial.new()
	material.albedo_color = color
	mesh.material = material
	var node: MeshInstance = MeshInstance.new()
	node.mesh = mesh
	return node

func crate_body() -> RigidBody:
	var body: RigidBody = RigidBody.new()
	var shape: CollisionShape = CollisionShape.new()
	shape.shape = BoxShape.new()
	shape.shape.extents = Vector3(0.4, 0.4, 0.4)
	body.add_child(shape)
	body.add_child(box(Vector3(0.8, 0.8, 0.8), Color(0.7, 0.7, 0.75)))
	return body

func camera_rig() -> Camera:
	var camera: Camera = Camera.new()
	camera.current = true
	camera.far = 200.0
	return camera

func pack(root: Node) -> PackedScene:
	for child in root.get_children(): child.owner = root
	var scene: PackedScene = PackedScene.new()
	scene.pack(root)
	root.free()
	return scene


func arena(root: Spatial) -> void:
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


var reconcile: NetReconcile
var clock: Array = []


func build(scheduler: Scheduler, root: Spatial, role: int, wire: Array, seed_value: int, journal: Array, path: String) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var fields: NetFields = NetFields.new([Kind, Position, Velocity, Orientation, Pose, Transient, Acked, Tint, Nick])
	clock = [0, 0.0]
	var simulates: bool = role != GUEST
	scheduler.open(Intention, Latch.new(), [])
	if simulates: scheduler.open(Sensing, PoseReader.new(), [])
	if role == SOLO:
		scheduler.open(Picking, RaycastPicker.new(), [Trigger.new(FIRE)])
		scheduler.open(Pointing, CursorAnchor.new(), [])
	if role == GUEST:
		scheduler.open(NetReceive, NetSnapshotReceive.new(), [NetWire.new(wire), NetIndex.new({}), fields, NetClock.new(clock)])
		var dress: Dress = Dress.new()
		dress.scenes = scenes
		scheduler.open(Dress, dress, [])
	if simulates: scheduler.open(Piloting, WanderPilot.new(), [Moves.new([FORWARD, LEFT, RIGHT, FIRE]), Interval.new(0.8), Rng.new(rng)])
	scheduler.open(Resolution, Resolver.new(), [Mask.new(1 << FIRE), Threshold.new(0.3)])
	scheduler.open(Conversion, DirectionFromIntents.new(), [Directions.new([RIGHT, LEFT, UP, DOWN, FORWARD, BACK])])
	scheduler.open(Looking, RelativeEuler.new(), [Trigger.new(LOOK), Sensitivity.new(0.005), PitchLimits.new(Vector2(-80, 80))])
	scheduler.open(Thrust, LocalThrust.new(), [])
	scheduler.open(Movement, LinearMovement.new(), [])
	if role == GUEST:
		scheduler.open(Interpolation, NetInterpolate.new(), [NetClock.new(clock), NetDelay.new(2), fields])
		reconcile = NetReconcile.new()
		scheduler.open(Reconciliation, reconcile, [NetWire.new(wire), fields])
	if simulates:
		scheduler.open(Launching, HeldLauncher.new(), [Trigger.new(FIRE), Interval.new(0.25), Template.new([Kind.new(SHELL), Scene.new(scenes[SHELL]), Lifetime.new(2.0), NetId.new(0)]), Speed.new(25.0)])
		scheduler.open(Emission, Periodic.new(), [Interval.new(3600.0), Countdown.new(0.0), Template.new([Kind.new(CRATE), Scene.new(scenes[CRATE]), Position.new(Vector3(0, 0.15, -12)), Lifetime.new(3.0), NetId.new(0)])])
		scheduler.open(Aging, Expiry.new(), [])
		phases = Phases.new()
		phases.scenes = scenes
		phases.rng = rng
		phases.periodic = scheduler.pipeline.systems[scheduler.pipeline.positions[Emission]].id
		scheduler.open(Phases, phases, [])
	if role == SOLO: scheduler.open(Springing, SpringFollow.new(), [Strength.new(25.0)])
	scheduler.open(Embodiment, Instancer.new(), [Root.new(root)])
	if role != HOST:
		scheduler.open(Paint, Paint.new(), [])
		scheduler.open(Tag, Tag.new(), [])
	scheduler.open(Translator, DirectTranslator.new(), [])
	scheduler.open(Rotator, DirectRotator.new(), [])
	if role == GUEST: scheduler.open(Posing, PoseWriter.new(), [])
	if role == HOST: scheduler.open(NetSend, NetSnapshotSend.new(), [NetWire.new(wire), NetIssued.new(1), fields])
	scheduler.open(Journaling, FileJournal.new(), [Journal.new(journal), JournalFile.new(path)])
	scheduler.open(Transience, OneTick.new(), [])


func pilot(channel: int, eye: bool) -> Array:
	var components: Array = [Kind.new(PILOT), Controlled.new(channel), Held.new(0), Pressed.new(0), Released.new(0), Axes.new({}),
		Durations.new({}), Clicked.new(0), Holding.new(0), Direction.new(Vector3.ZERO), Speed.new(6.0), Velocity.new(Vector3.ZERO),
		Position.new(Vector3(0, 1.6, 12)), Orientation.new(Vector3.ZERO), Reload.new(0.0), NetId.new(0), Acked.new(0)]
	if eye: components+= [Scene.new(scenes[PILOT]), Eye.new(true)]
	return components
