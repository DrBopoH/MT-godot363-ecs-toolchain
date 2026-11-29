# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

class Test_Counter:
	extends Functor
	var ticks: int = 0
	func update(_delta: float) -> void: ticks+= 1


var deck: Scheduler
var wire: Array


func open(cassette: GDScript) -> void:
	deck = Scheduler.new()
	deck.include(cassette)
	deck.open(OneTick, [])
	wire = deck.find(MT_ConsoleWire)
	wire[MT_ConsoleWire.CLIENTS][1] = true

func ask(line: String) -> String:
	wire[MT_ConsoleWire.INBOX].append([1, line])
	deck.update(0.016)
	var lines: Array = []
	for message in wire[MT_ConsoleWire.OUTBOX]: lines.append(str(message[1]))
	wire[MT_ConsoleWire.OUTBOX].clear()
	return PoolStringArray(lines).join("\n")


func test_help_lists_only_mounted_commands() -> bool:
	open(MT_Console)
	var plain: String = ask("help")
	open(MT_Debug)
	var debug: String = ask("help")
	return "systems" in plain and not "spawn" in plain and "spawn" in debug and ask("help set").begins_with("set <id>")

func test_unknown_command_is_silent_without_handler() -> bool:
	open(MT_Console)
	return ask("kill 0") == ""

func test_pause_keeps_console_and_steps() -> bool:
	open(MT_Debug)
	var counter: Test_Counter = deck.open(Test_Counter, [])
	ask("pause")
	var paused: int = counter.ticks
	ask("count")
	var still: bool = counter.ticks == paused
	ask("step 2")
	deck.update(0.016)
	deck.update(0.016)
	var stepped: bool = counter.ticks == paused + 2
	ask("resume")
	deck.update(0.016)
	return still and stepped and counter.ticks == paused + 3

func test_spawn_set_get_kill() -> bool:
	open(MT_Debug)
	ask("count")
	var alive: String = ask("count")
	var id: int = deck.composer.spawn([MT_Speed.new(1.0)])
	var set: String = ask("set %d MT_Speed 4.5" % id)
	var got: String = ask("get %d MT_Speed" % id)
	var found: String = ask("query MT_Speed")
	ask("kill %d" % id)
	return set.ends_with("4.5") and got == "4.5" and found.begins_with("1:") and ask("count") == alive

func test_structure_changes_wait_for_the_tick() -> bool:
	open(MT_Debug)
	deck.include(load("res://addons/MT-godot363-ecs-toolchain/examples/common/Controls.gd"))
	var before: int = deck.pipeline.systems.size()
	ask("include res://addons/MT-godot363-ecs-toolchain/examples/common/Walk.gd")
	var after: int = deck.pipeline.systems.size()
	ask("exclude res://addons/MT-godot363-ecs-toolchain/examples/common/Walk.gd")
	return after > before and deck.pipeline.systems.size() == before

func test_log_streams_notes_from_level() -> bool:
	open(MT_Console)
	ask("log on 1")
	deck.composer.spawn(MT_Journal.entry(MT_Note.INFO, "quiet"))
	deck.composer.spawn(MT_Journal.entry(MT_Note.WARN, "loud"))
	var heard: String = ask("who")
	return "WARN loud" in heard and not "quiet" in heard

func test_port_carries_lines_both_ways() -> bool:
	open(MT_Console)
	var port: MT_ConsolePort = MT_ConsolePort.new(wire, 19790)
	var peer: StreamPeerTCP = StreamPeerTCP.new()
	peer.connect_to_host("127.0.0.1", 19790)
	var heard: String = ""
	for i in 200:
		if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED and i == 20: peer.put_data("wh".to_utf8())
		if i == 40: peer.put_data("o\n".to_utf8())
		port.pump()
		deck.update(0.016)
		port.pump()
		if peer.get_available_bytes() > 0: heard+= peer.get_utf8_string(peer.get_available_bytes())
		if "you are" in heard: break
		OS.delay_msec(5)
	port.close()
	return "connected as" in heard and "you are" in heard
