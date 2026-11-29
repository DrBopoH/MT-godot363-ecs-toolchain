# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

class Test_Pos:
	extends Reference
	var value: float
	func _init(_value: float) -> void: value = _value

class Test_Way:
	extends Reference
	var value: float
	func _init(_value: float) -> void: value = _value

class Test_Bang:
	extends Reference
	var value: float
	func _init(_value: float) -> void: value = _value

class Test_Shots:
	extends Reference
	var value: int
	func _init(_value: int) -> void: value = _value


class Test_Heard:
	extends Functor
	var heard: Array = []
	func needs() -> Array: return [Test_Bang]
	func update(_delta: float) -> void:
		for subscriber in subscribers: heard.append(tables[Test_Bang][subscriber])

class Test_Drift:
	extends Functor
	func needs() -> Array: return [Test_Pos]
	func update(_delta: float) -> void:
		for subscriber in subscribers: tables[Test_Pos][subscriber]+= 1.0

class Test_Mover:
	extends Functor
	func needs() -> Array: return [MT_Held, Test_Way]
	func update(_delta: float) -> void:
		for subscriber in subscribers:
			if tables[MT_Held][subscriber] & 1: tables[Test_Way][subscriber]+= 1.0

class Test_Fire:
	extends Functor
	func owns() -> Array: return [Test_Shots]
	func update(_delta: float) -> void:
		if tables[Test_Shots][id] == 2: requests.spawning.append([Test_Bang.new(7.0), Transient.new(true), MT_NetId.new(0)])
		tables[Test_Shots][id]+= 1


class Test_Loopback:
	extends Reference
	var host: MT_NetHost
	var guests: Dictionary = {}
	var late: Dictionary = {}
	var sent: int = 0
	var lossy: bool
	func _init(_host: MT_NetHost, _lossy: bool) -> void:
		host = _host
		lossy = _lossy
	func open(peer: int, guest: MT_NetGuest) -> void:
		guests[peer] = guest
		late[peer] = []
		host.joined(peer)
		guest.joined(MT_NetWire.HOST)
	func close(peer: int) -> void:
		guests.erase(peer)
		late.erase(peer)
		host.left(peer)
	func pump() -> void:
		for peer in guests:
			guests[peer].commit()
			for packet in guests[peer].wire[MT_NetWire.OUTBOX]: host.received(peer, packet[MT_NetWire.MESSAGES])
			guests[peer].wire[MT_NetWire.OUTBOX].clear()
			for messages in late[peer]: guests[peer].received(MT_NetWire.HOST, messages)
			late[peer] = []
		for packet in host.wire[MT_NetWire.OUTBOX]:
			for peer in host.targets(packet[MT_NetWire.TARGET]):
				if not guests.has(peer): continue
				sent+= 1
				if packet[MT_NetWire.RELIABLE] or not lossy: guests[peer].received(MT_NetWire.HOST, packet[MT_NetWire.MESSAGES])
				elif sent%3 == 0: continue
				elif sent%3 == 1: late[peer].append(packet[MT_NetWire.MESSAGES])
				else: guests[peer].received(MT_NetWire.HOST, packet[MT_NetWire.MESSAGES])
		host.wire[MT_NetWire.OUTBOX].clear()


const SECRET: String = "test-secret"
const MATCH: String = "m1"

var server: Scheduler
var host: MT_NetHost
var loop: Test_Loopback
var clients: Array = []
var refused: Array = []
var departures: Array = []
var messages: Array = []


func fields() -> MT_NetFields: return MT_NetFields.new([Test_Pos, Test_Bang, MT_Grabbed, Transient, Test_Way, MT_Position, MT_Acked, MT_Velocity])

func token(player: String, match_id: String, life: int) -> String:
	var payload: String = Marshalls.utf8_to_base64(to_json({"v": 1, "match": match_id, "player": player, "exp": OS.get_unix_time() + life}))
	return payload + "." + MT_HMACTicket.new(SECRET, MATCH).signature(payload)

func open_host(lossy: bool, ticket: MT_NetTicket = MT_NetTicket.new(), before: Array = []) -> void:
	server = Scheduler.new()
	clients = []
	acking = {}
	refused = []
	var wire: Array = [[], []]
	server.open(MT_Latch, [])
	server.open(Test_Fire, [Test_Shots.new(0)])
	server.open(Test_Drift, [])
	server.open(Test_Mover, [])
	for system in before: server.open(system, [])
	server.open(OneTick, [])
	server.open(MT_NetSnapshotSend, [MT_NetWire.new(wire), MT_NetIssued.new(1), fields()])
	host = MT_NetHost.new(server, wire, ticket)
	host.connect("refused", self, "on_refused")
	loop = Test_Loopback.new(host, lossy)

func on_refused(peer: int) -> void: refused.append(peer)

func on_departed(peer: int, reason: String) -> void: departures.append([peer, reason])

func on_message(a, b = null) -> void: messages.append([a, b])

func join(pass_token: String = "anyone") -> Dictionary:
	var client: Scheduler = Scheduler.new()
	var wire: Array = [[], []]
	var clock: Array = [0, 0.0]
	var receive: MT_NetSnapshotReceive = client.open(MT_NetSnapshotReceive, [MT_NetWire.new(wire), MT_NetIndex.new({}), fields(), MT_NetClock.new(clock)])
	client.open(MT_LinearMovement, [])
	client.open(MT_NetInterpolate, [MT_NetClock.new(clock), MT_NetDelay.new(2), fields()])
	var heard: Test_Heard = client.open(Test_Heard, [])
	var side: Dictionary = {"scheduler": client, "receive": receive, "heard": heard, "guest": MT_NetGuest.new(wire, pass_token), "peer": clients.size() + 2}
	clients.append(side)
	loop.open(side.peer, side.guest)
	return side

func tick(times: int) -> void:
	for i in times:
		host.step()
		for entity in acking: server.composer.components.tables[MT_Acked][entity] = host.acks.get(acking[entity], 0)
		server.update(0.1)
		loop.pump()
		for side in clients: side.scheduler.update(0.1)

var acking: Dictionary = {}

func net(entity: int) -> int:
	return server.composer.components.tables[MT_NetId][entity]

func replica(side: Dictionary, entity: int) -> int:
	return side.scheduler.composer.components.tables[MT_NetIndex][side.receive.id].get(net(entity), -1)

func value(side: Dictionary, field: GDScript, entity: int):
	return side.scheduler.composer.components.tables[field][replica(side, entity)]

func served(field: GDScript, entity: int):
	return server.composer.components.tables[field][entity]

func ghosts(side: Dictionary) -> int:
	var ids: Array = side.scheduler.composer.components.tables[MT_NetId]
	var alive: int = 0
	for id in side.scheduler.composer.components.count:
		if ids[id] != null: alive+= 1
	return alive - side.receive.subscribers.size()

func pilot(side: Dictionary) -> int:
	return server.composer.spawn([Test_Way.new(0.0), MT_NetId.new(0), MT_Controlled.new(side.peer), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({})])


func test_replica_appears_and_follows() -> bool:
	open_host(false)
	var side: Dictionary = join()
	var body: int = server.composer.spawn([Test_Pos.new(0.0), MT_NetId.new(0)])
	tick(4)
	var lag: float = served(Test_Pos, body) - value(side, Test_Pos, body)
	return net(body) == 1 and replica(side, body) != -1 and lag >= 0.0 and lag <= 5.0

func test_netid_never_reused() -> bool:
	open_host(false)
	join()
	var first: int = server.composer.spawn([Test_Pos.new(0.0), MT_NetId.new(0)])
	tick(2)
	var first_net: int = net(first)
	server.composer.kill(first)
	var second: int = server.composer.spawn([Test_Pos.new(0.0), MT_NetId.new(0)])
	tick(2)
	return second == first and net(second) != first_net

func test_kill_removes_replica() -> bool:
	open_host(false)
	var side: Dictionary = join()
	var body: int = server.composer.spawn([Test_Pos.new(0.0), MT_NetId.new(0)])
	tick(3)
	var copy: int = replica(side, body)
	var body_net: int = net(body)
	server.composer.kill(body)
	tick(2)
	return copy != -1 and not side.scheduler.composer.components.tables[MT_NetIndex][side.receive.id].has(body_net) and side.scheduler.composer.components.free.has(copy)

func test_transient_event_heard_once() -> bool:
	open_host(false)
	var side: Dictionary = join()
	tick(8)
	return side.heard.heard == [7.0]

func test_link_points_to_replica() -> bool:
	open_host(false)
	var side: Dictionary = join()
	var crate: int = server.composer.spawn([Test_Pos.new(0.0), MT_NetId.new(0)])
	tick(2)
	var grip: int = server.composer.spawn([MT_Grabbed.new(crate), MT_NetId.new(0)])
	tick(3)
	var holds: Array = side.scheduler.composer.components.tables[MT_Grabbed]
	var grip_copy: int = replica(side, grip)
	var points: bool = holds[grip_copy] == replica(side, crate)
	server.composer.kill(crate)
	tick(2)
	return points and holds[grip_copy] == null

func test_lossy_state_keeps_replicas_whole() -> bool:
	open_host(true)
	var side: Dictionary = join()
	var bodies: Array = []
	for i in 5: bodies.append(server.composer.spawn([Test_Pos.new(float(i)), MT_NetId.new(0)]))
	tick(10)
	var follows: bool = true
	for body in bodies:
		var lag: float = served(Test_Pos, body) - value(side, Test_Pos, body)
		follows = follows and lag >= 0.0 and lag <= 6.0
	server.composer.kill(bodies[1])
	server.composer.kill(bodies[3])
	tick(10)
	return follows and side.receive.subscribers.size() == 3 and ghosts(side) == 0 and side.heard.heard == [7.0]

func test_late_join_gets_everything() -> bool:
	open_host(true)
	var early: Dictionary = join()
	var crate: int = server.composer.spawn([Test_Pos.new(0.0), MT_NetId.new(0)])
	tick(2)
	var grip: int = server.composer.spawn([MT_Grabbed.new(crate), MT_NetId.new(0)])
	tick(6)
	var late: Dictionary = join()
	tick(6)
	var holds: Array = late.scheduler.composer.components.tables[MT_Grabbed]
	return late.receive.subscribers.size() == early.receive.subscribers.size() and holds[replica(late, grip)] == replica(late, crate) and late.heard.heard.empty()

func test_intents_drive_server_from_client() -> bool:
	open_host(true)
	var side: Dictionary = join()
	var other: Dictionary = join()
	var car: int = pilot(side)
	var stranger: int = pilot(other)
	tick(3)
	side.guest.input(0, 0, true)
	tick(5)
	var moving: float = value(side, Test_Way, car)
	side.guest.input(0, 0, false)
	tick(3)
	var stopped: float = served(Test_Way, car)
	tick(3)
	return moving > 0.0 and served(Test_Way, car) == stopped and served(Test_Way, stranger) == 0.0

func test_disconnect_releases_held_intents() -> bool:
	open_host(false)
	var side: Dictionary = join()
	var car: int = pilot(side)
	tick(2)
	side.guest.input(0, 0, true)
	tick(3)
	loop.close(side.peer)
	clients.erase(side)
	tick(2)
	var stopped: float = served(Test_Way, car)
	tick(3)
	return stopped > 0.0 and served(Test_Way, car) == stopped

func test_ticket_admits_valid_and_refuses_others() -> bool:
	open_host(false, MT_HMACTicket.new(SECRET, MATCH))
	var body: int = server.composer.spawn([Test_Pos.new(0.0), MT_NetId.new(0)])
	var good: Dictionary = join(token("p1", MATCH, 60))
	var forged: Dictionary = join(token("p2", MATCH, 60).replace(".", ".x"))
	var stale: Dictionary = join(token("p3", MATCH, -1))
	var foreign: Dictionary = join(token("p4", "m2", 60))
	tick(4)
	var seen: bool = replica(good, body) != -1
	var blind: bool = forged.receive.subscribers.empty() and stale.receive.subscribers.empty() and foreign.receive.subscribers.empty()
	return seen and blind and refused == [forged.peer, stale.peer, foreign.peer] and host.players.size() == 1 and host.players[good.peer] == "p1"

func test_unadmitted_intents_ignored() -> bool:
	open_host(false, MT_HMACTicket.new(SECRET, MATCH))
	var side: Dictionary = join("bad")
	var car: int = pilot(side)
	side.guest.input(0, 0, true)
	tick(4)
	return served(Test_Way, car) == 0.0

func test_guest_reports_host_departure() -> bool:
	var guest: MT_NetGuest = MT_NetGuest.new([[], []], "anyone")
	guest.connect("departed", self, "on_departed")
	departures = []
	guest.left(MT_NetWire.HOST)
	return departures == [[MT_NetWire.HOST, ""]]

func test_ping_measures_round_trip() -> bool:
	open_host(false)
	var side: Dictionary = join()
	tick(3)
	return side.guest.rtts.size() == 1 and side.guest.rtts[0] >= 0

func test_close_reaches_every_guest_with_reason() -> bool:
	open_host(false)
	var one: Dictionary = join()
	var two: Dictionary = join()
	one.guest.connect("departed", self, "on_departed")
	two.guest.connect("departed", self, "on_departed")
	departures = []
	tick(2)
	host.close("maintenance")
	tick(1)
	return departures == [[MT_NetWire.HOST, "maintenance"], [MT_NetWire.HOST, "maintenance"]]

func test_messages_travel_both_ways() -> bool:
	open_host(false)
	var side: Dictionary = join()
	tick(1)
	side.guest.send({"report": 1})
	host.send(side.peer, "welcome")
	tick(2)
	var up: Array = only(host.wire, MT_NetWire.MESSAGE)
	var down: Array = only(side.guest.wire, MT_NetWire.MESSAGE)
	return up.size() == 1 and up[0][1] == side.peer and up[0][2].report == 1 and down == [[MT_NetWire.MESSAGE, MT_NetWire.HOST, "welcome"]]

func only(wire: Array, kind: int) -> Array:
	var found: Array = []
	for event in wire[MT_NetWire.EVENTS]:
		if event[0] == kind: found.append(event)
	return found


class Test_Joins:
	extends Functor
	var seen: Array = []
	func needs() -> Array: return [MT_NetJoined]
	func enter(entity: int) -> void: seen.append(tables[MT_NetJoined][entity])

func test_wire_events_become_entities_and_acks_reach_pilots() -> bool:
	open_host(false)
	var joins: Test_Joins = server.open(Test_Joins, [])
	server.open(MT_NetTransientEvents, [MT_NetWire.new(host.wire)])
	server.open(MT_NetAcks, [MT_NetWire.new(host.wire)])
	var side: Dictionary = join()
	var car: int = server.composer.spawn([MT_Controlled.new(side.peer), MT_Acked.new(0)])
	side.guest.input(0, 0, true)
	tick(4)
	var acked: int = server.composer.components.tables[MT_Acked][car]
	return joins.seen == [[side.peer, "anyone"]] and acked > 0 and acked == host.acks[side.peer] and host.wire[MT_NetWire.EVENTS].empty()

func test_silence_resets_on_traffic() -> bool:
	open_host(false)
	var side: Dictionary = join()
	side.guest.heard = OS.get_ticks_msec() - 5000
	var silent: bool = side.guest.silence() >= 5000
	tick(2)
	return silent and side.guest.silence() < 1000

func test_state_splits_into_small_packets() -> bool:
	open_host(false)
	join()
	for i in 20: server.composer.spawn([Test_Pos.new(0.0), MT_NetId.new(0)])
	host.wire[MT_NetWire.OUTBOX].clear()
	server.update(0.1)
	var unreliable: int = 0
	for packet in host.wire[MT_NetWire.OUTBOX]:
		if not packet[MT_NetWire.RELIABLE]: unreliable+= 1
	return unreliable == 3

class Test_Jitter:
	extends Test_Loopback
	var held: Array = []
	func _init(_host: MT_NetHost).(_host, false) -> void: pass
	func pump() -> void:
		var outbox: Array = host.wire[MT_NetWire.OUTBOX]
		var fresh: Array = []
		for packet in outbox:
			if packet[MT_NetWire.RELIABLE]: fresh.append(packet)
			else: held.append(packet)
		sent+= 1
		if sent%2 == 0:
			fresh+= held
			held = []
		host.wire[MT_NetWire.OUTBOX] = fresh
		.pump()

func test_interpolation_hides_uneven_arrival() -> bool:
	open_host(false)
	loop = Test_Jitter.new(host)
	var side: Dictionary = join()
	var body: int = server.composer.spawn([Test_Pos.new(0.0), MT_NetId.new(0)])
	tick(10)
	var steps: Array = []
	var last: float = value(side, Test_Pos, body)
	for i in 10:
		tick(1)
		steps.append(value(side, Test_Pos, body) - last)
		last = value(side, Test_Pos, body)
	for step in steps:
		if abs(step - 1.0) > 0.3: return false
	return true


class Test_MT_Step:
	extends Functor
	func needs() -> Array: return [MT_Held, MT_Position]
	func update(_delta: float) -> void:
		for subscriber in subscribers:
			if tables[MT_Held][subscriber] & 1: tables[MT_Position][subscriber]+= Vector3(1, 0, 0)

class Test_Tee:
	extends Reference
	var sinks: Array
	func _init(_sinks: Array) -> void: sinks = _sinks
	func input(channel: int, intent: int, value) -> void:
		for sink in sinks: sink.input(channel, intent, value)

func test_reconcile_keeps_prediction_without_corrections() -> bool:
	open_host(false, MT_NetTicket.new(), [Test_MT_Step])
	loop = Test_Jitter.new(host)
	var side: Dictionary = join()
	var car: int = server.composer.spawn([MT_Position.new(Vector3.ZERO), MT_NetId.new(0), MT_Acked.new(0), MT_Controlled.new(side.peer), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({})])
	acking = {car: side.peer}
	var client: Scheduler = side.scheduler
	client.open(MT_Latch, [])
	client.open(Test_MT_Step, [])
	var reconcile: MT_NetReconcile = client.open(MT_NetReconcile, [MT_NetWire.new(side.guest.wire), fields(), MT_Corrections.new([])])
	tick(4)
	var own: int = replica(side, car)
	for component in [MT_Controlled.new(0), MT_Held.new(0), MT_Pressed.new(0), MT_Released.new(0), MT_Axes.new({}), MT_Predicted.new(true), MT_NetTrail.new({})]: client.composer.add(own, component)
	var tee: Test_Tee = Test_Tee.new([side.guest, client])
	tee.input(0, 0, true)
	tick(12)
	tee.input(0, 0, false)
	tick(8)
	var drift: float = 0.0
	for shift in client.composer.components.tables[MT_Corrections][reconcile.id]: drift = max(drift, shift)
	var mine: Vector3 = client.composer.components.tables[MT_Position][own]
	var theirs: Vector3 = served(MT_Position, car)
	return client.composer.components.tables[MT_Corrections][reconcile.id].size() > 5 and drift < 0.001 and mine == theirs and mine.x > 5


func test_reckoned_motion_and_rest_stay_silent() -> bool:
	open_host(false, MT_NetTicket.new(), [MT_LinearMovement])
	var side: Dictionary = join()
	var shell: int = server.composer.spawn([MT_Position.new(Vector3.ZERO), MT_Velocity.new(Vector3(6, 0, 0)), MT_NetId.new(0)])
	var crate: int = server.composer.spawn([MT_Position.new(Vector3(1, 0, 1)), MT_NetId.new(0)])
	tick(20)
	var slot: int = fields().value.find(MT_Position)
	var flying: Array = history(side, shell)[slot]
	var resting: Array = history(side, crate)[slot]
	var seen: Vector3 = value(side, MT_Position, shell)
	var quiet: bool = flying.size() == 1 and resting.size() == 1
	var close: bool = seen.x < served(MT_Position, shell).x and seen.x > served(MT_Position, shell).x - 2*0.6 - 0.05
	tick(MT_NetSnapshotSend.REFRESH)
	return quiet and close and history(side, crate)[slot][-1][0] > 0

func history(side: Dictionary, entity: int) -> Dictionary:
	return side.scheduler.composer.components.tables[MT_NetHistory][replica(side, entity)]

func test_silent_host_departs_once() -> bool:
	open_host(false)
	var side: Dictionary = join()
	tick(2)
	side.guest.heard-= 5000
	side.guest.commit()
	side.guest.commit()
	return only(side.guest.wire, MT_NetWire.LEAVE) == [[MT_NetWire.LEAVE, MT_NetWire.HOST, "silent"]]
