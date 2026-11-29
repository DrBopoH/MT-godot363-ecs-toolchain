# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

class Test_Pos:
	extends Reference
	var value: float
	func _init(_value: float) -> void: value = _value

class Test_Grav:
	extends Reference
	var value: float
	func _init(_value: float) -> void: value = _value

class Test_Tag:
	extends Reference
	var value: bool
	func _init(_value: bool) -> void: value = _value

class Test_MT_Aim:
	extends Link
	var value: int
	func _init(_value: int) -> void: value = _value

class Test_Chase:
	extends Functor
	var released: Array = []
	func needs() -> Array: return [Test_Pos, Test_MT_Aim]
	func exit(id: int) -> void: released.append([id, tables[Test_Pos][tables[Test_MT_Aim][id]]])

class Test_Bang:
	extends Reference
	var value: float
	func _init(_value: float) -> void: value = _value

class Test_Hearer:
	extends Functor
	var heard: Array = []
	func needs() -> Array: return [Test_Bang]
	func update(_delta: float) -> void:
		for subscriber in subscribers: heard.append(tables[Test_Bang][subscriber])

class Test_Shooter:
	extends Functor
	func owns() -> Array: return [Test_Pos]
	func update(_delta: float) -> void:
		if tables[Test_Pos][id] == 0.0: requests.spawning.append([Test_Bang.new(7.0), Transient.new(true)])
		tables[Test_Pos][id]+= 1.0

class Test_Shift:
	extends Functor
	func needs() -> Array: return [Test_Pos]
	func owns() -> Array: return [Test_Grav]
	func update(_delta: float) -> void:
		var positions: Array = tables[Test_Pos]
		for subscriber in subscribers: positions[subscriber]+= tables[Test_Grav][id]

class Test_ReverseShift:
	extends Test_Shift
	func update(_delta: float) -> void:
		var positions: Array = tables[Test_Pos]
		for subscriber in subscribers: positions[subscriber]-= tables[Test_Grav][id]

class Test_Tagged:
	extends Functor
	func needs() -> Array: return [Test_Pos, Test_Tag]

class Test_Reaper:
	extends Functor
	func needs() -> Array: return [Test_Pos]
	func update(_delta: float) -> void:
		for subscriber in subscribers:
			if tables[Test_Pos][subscriber] >= 4.0: requests.dying.append(subscriber)

class Test_Undertaker:
	extends Functor
	var seen: Array = []
	func needs() -> Array: return [Test_Tag]
	func uses() -> Array: return [Test_Pos]
	func exit(id: int) -> void: seen.append([id, tables[Test_Pos][id]])

class Test_Emitter:
	extends Functor
	var exits: int = 0
	func exit(_id: int) -> void: exits+= 1
	func owns() -> Array: return [Test_Pos]
	func update(_delta: float) -> void: requests.spawning.append([Test_Pos.new(tables[Test_Pos][id]), Test_Tag.new(true)])

class Test_Tagger:
	extends Functor
	func needs() -> Array: return [Test_Pos]
	func update(_delta: float) -> void:
		for subscriber in subscribers:
			if tables[Test_Pos][subscriber] >= 2.0: requests.appearing.append([subscriber, Test_Tag.new(true)])

class Test_Witness:
	extends Functor
	var seen: Array = []
	func needs() -> Array: return [Test_Pos]
	func enter(id: int) -> void: seen.append(["enter", id, tables[Test_Pos][id]])
	func exit(id: int) -> void: seen.append(["exit", id, tables[Test_Pos][id]])




func test_spawn_subscribes_by_needs() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var shift: Test_Shift = scheduler.open(Test_Shift, [Test_Grav.new(2.0)])
	var moving: int = scheduler.composer.spawn([Test_Pos.new(0.0)])
	var still: int = scheduler.composer.spawn([Test_Tag.new(true)])
	scheduler.update(0.0)
	return shift.subscribers == [moving] and scheduler.composer.components.table(Test_Pos)[moving] == 2.0 and scheduler.composer.components.table(Test_Tag)[still] == true

func test_open_subscribes_existing() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var early: int = scheduler.composer.spawn([Test_Pos.new(0.0)])
	var shift: Test_Shift = scheduler.open(Test_Shift, [Test_Grav.new(2.0)])
	var late: int = scheduler.composer.spawn([Test_Pos.new(10.0)])
	return shift.subscribers == [early, late]

func test_add_and_remove_resubscribe() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var tagged: Test_Tagged = scheduler.open(Test_Tagged, [])
	var entity: int = scheduler.composer.spawn([Test_Pos.new(0.0)])
	var before: bool = tagged.subscribers.empty()
	scheduler.composer.add(entity, Test_Tag.new(true))
	var added: bool = tagged.subscribers == [entity]
	scheduler.composer.remove(entity, Test_Tag)
	return before and added and tagged.subscribers.empty() and scheduler.composer.components.table(Test_Tag)[entity] == null

func test_swap_keeps_id_params_and_subscribers() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var shift: Test_Shift = scheduler.open(Test_Shift, [Test_Grav.new(2.0)])
	var entity: int = scheduler.composer.spawn([Test_Pos.new(0.0)])
	scheduler.update(0.0)
	var reverse: Test_ReverseShift = scheduler.swap(Test_ReverseShift)
	scheduler.update(0.0)
	scheduler.update(0.0)
	return reverse.id == shift.id and reverse.subscribers == [entity] and scheduler.composer.components.table(Test_Pos)[entity] == -2.0

func test_dying_kills_after_tick() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var shift: Test_Shift = scheduler.open(Test_Shift, [Test_Grav.new(2.0)])
	scheduler.open(Test_Reaper, [])
	var doomed: int = scheduler.composer.spawn([Test_Pos.new(2.0), Test_Tag.new(true)])
	var safe: int = scheduler.composer.spawn([Test_Pos.new(-10.0)])
	scheduler.update(0.0)
	scheduler.update(0.0)
	return shift.subscribers == [safe] and scheduler.composer.components.table(Test_Pos)[doomed] == null and scheduler.composer.components.table(Test_Tag)[doomed] == null

func test_enter_and_exit_see_data() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var witness: Test_Witness = scheduler.open(Test_Witness, [])
	var entity: int = scheduler.composer.spawn([Test_Pos.new(3.0)])
	scheduler.composer.remove(entity, Test_Pos)
	return witness.seen == [["enter", entity, 3.0], ["exit", entity, 3.0]]

func test_appearing_adds_after_tick_before_dying() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	scheduler.open(Test_Shift, [Test_Grav.new(2.0)])
	scheduler.open(Test_Tagger, [])
	var tagged: Test_Tagged = scheduler.open(Test_Tagged, [])
	var entity: int = scheduler.composer.spawn([Test_Pos.new(0.0)])
	scheduler.update(0.0)
	return tagged.subscribers == [entity] and scheduler.composer.components.table(Test_Tag)[entity] == true

func test_kill_exits_with_whole_entity_and_uses_does_not_subscribe() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var shift: Test_Shift = scheduler.open(Test_Shift, [Test_Grav.new(0.0)])
	var undertaker: Test_Undertaker = scheduler.open(Test_Undertaker, [])
	var bare: int = scheduler.composer.spawn([Test_Pos.new(5.0)])
	var tagged: int = scheduler.composer.spawn([Test_Pos.new(7.0), Test_Tag.new(true)])
	var subscribed: bool = undertaker.subscribers == [tagged]
	scheduler.composer.kill(tagged)
	return subscribed and undertaker.seen == [[tagged, 7.0]] and shift.subscribers == [bare] and scheduler.composer.components.table(Test_Pos)[tagged] == null

func test_spawning_creates_entities_after_tick() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var tagged: Test_Tagged = scheduler.open(Test_Tagged, [])
	scheduler.open(Test_Emitter, [Test_Pos.new(9.0)])
	var before: int = scheduler.composer.components.count
	scheduler.update(0.0)
	var born: int = scheduler.composer.components.count - 1
	return scheduler.composer.components.count == before + 1 and tagged.subscribers == [born] and scheduler.composer.components.table(Test_Pos)[born] == 9.0

func test_killed_ids_are_reused_clean() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var tagged: Test_Tagged = scheduler.open(Test_Tagged, [])
	var first: int = scheduler.composer.spawn([Test_Pos.new(1.0), Test_Tag.new(true)])
	scheduler.composer.kill(first)
	var second: int = scheduler.composer.spawn([Test_Pos.new(2.0)])
	return second == first and tagged.subscribers.empty() and scheduler.composer.components.table(Test_Tag)[second] == null and scheduler.composer.components.table(Test_Pos)[second] == 2.0

func test_open_without_needs_subscribes_nobody() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	scheduler.composer.spawn([Test_Pos.new(1.0)])
	var emitter: Test_Emitter = scheduler.open(Test_Emitter, [Test_Pos.new(0.0)])
	var other: int = scheduler.composer.spawn([Test_Pos.new(2.0)])
	scheduler.composer.kill(other)
	return emitter.subscribers.empty() and emitter.exits == 0

func test_killing_a_target_cuts_links_to_it_first() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var chase: Test_Chase = scheduler.open(Test_Chase, [])
	var anchor: int = scheduler.composer.spawn([Test_Pos.new(4.0)])
	var body: int = scheduler.composer.spawn([Test_Pos.new(0.0), Test_MT_Aim.new(anchor)])
	var bystander: int = scheduler.composer.spawn([Test_Pos.new(1.0)])
	var linked: bool = chase.subscribers == [body]
	scheduler.composer.kill(anchor)
	var reborn: int = scheduler.composer.spawn([Test_Pos.new(9.0)])
	return linked and chase.released == [[body, 4.0]] and chase.subscribers.empty() and scheduler.composer.components.table(Test_MT_Aim)[body] == null and scheduler.composer.components.table(Test_Pos)[body] == 0.0 and reborn == anchor

func test_tables_double_when_ids_run_out() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	scheduler.composer.components.capacity = 2
	var shift: Test_Shift = scheduler.open(Test_Shift, [Test_Grav.new(1.0)])
	var first: int = scheduler.composer.spawn([Test_Pos.new(0.0)])
	var second: int = scheduler.composer.spawn([Test_Pos.new(10.0)])
	scheduler.update(0.0)
	return scheduler.composer.components.capacity == 4 and shift.subscribers == [first, second] and scheduler.composer.components.table(Test_Pos)[second] == 11.0 and shift.tables[Test_Pos].size() == 4

func test_events_live_exactly_one_tick() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	scheduler.open(Test_Shooter, [Test_Pos.new(0.0)])
	var hearer: Test_Hearer = scheduler.open(Test_Hearer, [])
	scheduler.open(OneTick, [])
	scheduler.update(0.0)
	var born: bool = hearer.subscribers.size() == 1 and hearer.heard.empty()
	scheduler.update(0.0)
	var heard_once: bool = hearer.heard == [7.0] and hearer.subscribers.empty()
	scheduler.update(0.0)
	return born and heard_once and hearer.heard == [7.0]

func test_double_death_frees_the_id_once() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var entity: int = scheduler.composer.spawn([Test_Pos.new(0.0)])
	scheduler.composer.requests.dying.append(entity)
	scheduler.composer.requests.dying.append(entity)
	scheduler.update(0.0)
	var first: int = scheduler.composer.spawn([Test_Pos.new(1.0)])
	var second: int = scheduler.composer.spawn([Test_Pos.new(2.0)])
	return first == entity and second != entity

func test_add_present_component_overwrites_without_resubscribe() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var shift: Test_Shift = scheduler.open(Test_Shift, [Test_Grav.new(2.0)])
	var body: int = scheduler.composer.spawn([Test_Pos.new(0.0), Test_Pos.new(5.0)])
	scheduler.update(0.1)
	return shift.subscribers == [body] and scheduler.composer.components.tables[Test_Pos][body] == 7.0

func test_metered_scheduler_keeps_behavior_and_counts() -> bool:
	var plain: Scheduler = Scheduler.new()
	var metered: PerfScheduler = PerfScheduler.new()
	for scheduler in [plain, metered]:
		scheduler.open(Test_Shift, [Test_Grav.new(2.0)])
		scheduler.composer.spawn([Test_Pos.new(0.0)])
		for i in 3: scheduler.update(0.1)
	var report: Dictionary = metered.sample()
	return plain.composer.components.tables[Test_Pos][1] == metered.composer.components.tables[Test_Pos][1] and report.ticks == 3 and report.systems.size() == 2 and metered.sample().ticks == 0

class Test_WholeWitness:
	extends Functor
	var seen: Array = []
	func needs() -> Array: return [Test_Pos]
	func uses() -> Array: return [Test_Grav]
	func enter(entity: int) -> void: seen.append(tables[Test_Grav][entity])

func test_enter_sees_the_whole_spawned_entity() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	var witness: Test_WholeWitness = scheduler.open(Test_WholeWitness, [])
	scheduler.composer.spawn([Test_Pos.new(0.0), Test_Grav.new(3.0)])
	scheduler.composer.requests.spawning.append([Test_Pos.new(1.0), Test_Grav.new(4.0)])
	scheduler.update(0.1)
	return witness.seen == [3.0, 4.0]


class Test_Inner:
	extends Cassette

	var grav: Test_Grav = Test_Grav.new(1.0)

	func pipeline(deck: Scheduler) -> void: deck.open(Test_Shift, [grav])


class Test_Outer:
	extends Cassette

	func drivers(deck: Scheduler) -> void:
		deck.include(Test_Inner)
		deck.open(Test_Tagged, [])


class Test_Twin:
	extends Cassette

	func pipeline(deck: Scheduler) -> void: deck.include(Test_Inner)


func test_include_mounts_once_and_exclude_unmounts() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	scheduler.include(Test_Outer)
	scheduler.include(Test_Twin)
	var once: bool = scheduler.pipeline.systems.size() == 2
	var entity: int = scheduler.composer.spawn([Test_Pos.new(0.0)])
	scheduler.update(0.0)
	var moved: bool = scheduler.composer.components.table(Test_Pos)[entity] == 1.0
	scheduler.exclude(Test_Outer)
	var kept: bool = scheduler.pipeline.systems.size() == 1 and scheduler.pipeline.positions.has(Test_Shift)
	scheduler.exclude(Test_Twin)
	return once and moved and kept and scheduler.pipeline.systems.empty() and scheduler.mounted.empty()

func test_find_and_family_and_ambient() -> bool:
	var root: Node = Node.new()
	var scheduler: Scheduler = Scheduler.new(root)
	scheduler.include(Test_Inner)
	var grav: float = scheduler.find(Test_Grav)
	scheduler.open(MT_Instancer, [])
	var placed: bool = scheduler.find(Root) == root and scheduler.pipeline.positions.has(MT_Embodiment)
	root.free()
	return grav == 1.0 and placed and scheduler.find(Test_MT_Aim) == null

func test_intents_numbered_by_declaration() -> bool:
	var host: Scheduler = Scheduler.new()
	var guest: Scheduler = Scheduler.new()
	host.declare(["forward", "fire"])
	host.declare(["fire", "look"])
	guest.declare(["forward", "fire", "look"])
	var same: bool = host.intents.hash() == guest.intents.hash() and host.intent("look") == 2
	return same and host.mask(["forward", "look"]) == 0b101

func test_template_instances_do_not_share_values() -> bool:
	var template: Array = [MT_Axes.new({}), MT_Speed.new(2.0)]
	var one: Array = MT_Template.instance(template)
	var two: Array = MT_Template.instance(template)
	one[0].value["x"] = 1
	return two[0].value.empty() and template[0].value.empty() and two[1].value == 2.0
