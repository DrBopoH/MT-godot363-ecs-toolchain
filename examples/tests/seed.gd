# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Node

const suites: Array = [preload("SchedulerTest.gd"), preload("IntentInputsTest.gd"), preload("LatchTest.gd"), preload("ResolverTest.gd"), preload("DirectionTest.gd"), preload("ThrustTest.gd"), preload("LookTest.gd"), preload("ReplicationTest.gd"), preload("JournalTest.gd"), preload("PilotTest.gd"), preload("OrbitTest.gd"), preload("ConsoleTest.gd"), preload("ChaseTest.gd"), preload("ShotTest.gd"), preload("GridTest.gd")]

var next: int = 0
var passed: int = 0
var failed: int = 0


func _process(_delta: float) -> void:
	if next == suites.size():
		print("passed: %d  failed: %d" % [passed, failed])
		set_process(false)
		return
	var instance: Reference = suites[next].new()
	var total: int = 0
	var good: int = 0
	for method in instance.get_method_list():
		if not method.name.begins_with("test_"): continue
		total+= 1
		if instance.call(method.name): good+= 1
		else: print("FAIL %s.%s" % [suites[next].resource_path.get_file().get_basename(), method.name])
	print("%s %d/%d" % [suites[next].resource_path.get_file().get_basename(), good, total])
	passed+= good
	failed+= total - good
	next+= 1
