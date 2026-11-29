# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Spatial

const PILOT = preload("res://addons/MT-godot363-ecs-toolchain/content/blueprints/pilot.blueprint")
const BINDINGS = preload("res://addons/MT-godot363-ecs-toolchain/content/settings/bindings.blueprint")
const Controls = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd")
const Walk = preload("res://addons/MT-godot363-ecs-toolchain/examples/common/Walk.gd")
const PORT: int = 19777

var scheduler: Scheduler = Scheduler.new(self)
var wire: Array = [[], []]
var link: MT_NetLink
var inputs: MT_IntentInputs



class Dress:
	extends Functor
	const CRATE = preload("res://addons/MT-godot363-ecs-toolchain/examples/dispenser/crate.tscn")
	func needs() -> Array: return [MT_NetId]
	func enter(entity: int) -> void: requests.appearing.append([entity, MT_Scene.new(CRATE)])



func _ready() -> void:
	scheduler.include(Controls)
	var fields: MT_NetFields = MT_NetFields.new([MT_Position])
	var peer: NetworkedMultiplayerENet = NetworkedMultiplayerENet.new()
	if "--server" in OS.get_cmdline_args():
		peer.create_server(PORT, 8)
		set_process_unhandled_input(false)
		var seats: MT_Seats = MT_Seats.new({})
		scheduler.open(MT_NetTransientEvents, [MT_NetWire.new(wire)])
		scheduler.open(MT_TemplateSeat, [MT_Template.new(PILOT.carriers + [MT_NetId.new(0), MT_Position.new(Vector3(0, 0, -5))])])
		scheduler.open(MT_ControlledTally, [seats])
		scheduler.open(MT_NetDisembark, [seats])
		scheduler.open(MT_Latch, [])
		scheduler.include(Walk)
		scheduler.open(MT_NetSnapshotSend, [MT_NetWire.new(wire), MT_NetIssued.new(1), fields])
		var host: MT_NetHost = MT_NetHost.new(scheduler, wire, MT_NetTicket.new())
		link = MT_NetLink.new(peer, host)
	else:
		peer.create_client("127.0.0.1", PORT)
		var guest: MT_NetGuest = MT_NetGuest.new(wire, "player")
		var clock: MT_NetClock = MT_NetClock.new([0, 0.0])
		scheduler.open(MT_NetSnapshotReceive, [MT_NetWire.new(wire), MT_NetIndex.new({}), fields, clock])
		scheduler.open(Dress, [])
		scheduler.open(MT_NetInterpolate, [clock, MT_NetDelay.new(2), fields])
		scheduler.open(MT_Instancer, [])
		scheduler.open(MT_DirectTranslator, [])
		inputs = MT_IntentInputs.new(guest, scheduler.intents, BINDINGS, "user://settings/bindings.blueprint")
		link = MT_NetLink.new(peer, guest)

func _unhandled_input(event: InputEvent) -> void: inputs.capture(event)

func _physics_process(delta: float) -> void:
	link.pump()
	scheduler.update(delta)
