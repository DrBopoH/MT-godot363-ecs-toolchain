# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const PILOT = preload("res://addons/MT-godot363-ecs-toolchain/content/blueprints/pilot.blueprint")
const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const Controls = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd")
const PORT: int = 19777

var scheduler: Scheduler = Scheduler.new(self)
var wire: Array = [[], []]
var link: NetLink
var inputs: IntentInputs



class Dress:
	extends Functor
	const CRATE = preload("res://addons/MT-godot363-ecs-toolchain/examples/dispenser/crate.tscn")
	func needs() -> Array: return [NetId]
	func enter(entity: int) -> void: requests.appearing.append([entity, Scene.new(CRATE)])



func _ready() -> void:
	scheduler.include(Controls)
	var fields: NetFields = NetFields.new([Position])
	var peer: NetworkedMultiplayerENet = NetworkedMultiplayerENet.new()
	if "--server" in OS.get_cmdline_args():
		peer.create_server(PORT, 8)
		set_process_unhandled_input(false)
		var seats: Seats = Seats.new({})
		scheduler.open(NetTransientEvents, [NetWire.new(wire)])
		scheduler.open(TemplateSeat, [Template.new(PILOT.carriers + [NetId.new(0), Position.new(Vector3(0, 0, -5))])])
		scheduler.open(ControlledSeats, [seats])
		scheduler.open(NetUnseat, [seats])
		scheduler.open(Latch, [])
		scheduler.open(DirectionFromIntents, [Directions.new(scheduler.intent(["right", "left", "up", "down", "forward", "back"]))])
		scheduler.open(DirectThrust, [])
		scheduler.open(LinearMovement, [])
		scheduler.open(NetSnapshotSend, [NetWire.new(wire), NetIssued.new(1), fields])
		var host: NetHost = NetHost.new(scheduler, wire, NetTicket.new())
		link = NetLink.new(peer, host)
	else:
		peer.create_client("127.0.0.1", PORT)
		var guest: NetGuest = NetGuest.new(wire, "player")
		var clock: NetClock = NetClock.new([0, 0.0])
		scheduler.open(NetSnapshotReceive, [NetWire.new(wire), NetIndex.new({}), fields, clock])
		scheduler.open(Dress, [])
		scheduler.open(NetInterpolate, [clock, NetDelay.new(2), fields])
		scheduler.open(Instancer, [])
		scheduler.open(DirectTranslator, [])
		inputs = IntentInputs.new(guest, scheduler.intents, BINDINGS, "user://settings/bindings.blueprint")
		link = NetLink.new(peer, guest)

func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _physics_process(delta: float) -> void:
	link.pump()
	scheduler.update(delta)
