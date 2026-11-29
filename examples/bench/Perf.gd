# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

const WINDOW: float = 5.0

var scheduler: PerfScheduler
var role: String
var window: float = 0.0
var frames: Array = []
var rows: Array = []
var name: String = ""


func _init(_scheduler: PerfScheduler, _role: String) -> void:
	scheduler = _scheduler
	role = _role


func frame() -> void: frames.append(Engine.get_frames_per_second())

func tick(delta: float, phase: String, net: Dictionary) -> String:
	window+= delta
	if window < WINDOW: return ""
	window = 0.0
	var sample: Dictionary = scheduler.sample()
	var total: int = 0
	var worst: Dictionary = {"name": "-", "avg": 0}
	for system in sample.systems:
		total+= system.avg
		if system.avg > worst.avg: worst = system
	var fps: float = 0.0
	for value in frames: fps+= value
	fps/= max(frames.size(), 1)
	frames.clear()
	var row: Dictionary = {"phase": phase, "fps": fps, "tick": total, "worst": worst.name, "worst_us": worst.avg, "born": sample.births, "died": sample.deaths}
	for key in net: row[key] = net[key]
	rows.append(row)
	var text: String = "%s fps %.0f tick %d us worst %s %d us born %d died %d" % [phase, fps, total, worst.name, worst.avg, sample.births, sample.deaths]
	if net.has("rtt"): text+= " rtt %d us in %d B/s out %d B/s" % [net.rtt, net.bytes_in/WINDOW, net.bytes_out/WINDOW]
	if net.has("fix"): text+= " fix max %.3f stalls %.1f%% arrivals %s" % [net.fix, net.stalls, net.arrivals]
	return text


func device() -> String:
	return "%s | %s | %s | %d cores | %s | %dx%d | %d Hz" % [role, name, OS.get_model_name(), OS.get_processor_count(), VisualServer.get_video_adapter_name(), OS.window_size.x, OS.window_size.y, Engine.iterations_per_second]

func report() -> String:
	var lines: Array = [device(), "phase     fps   tick us  worst            born  died  rtt us  in B/s  out B/s   fix  stall%"]
	for row in rows:
		lines.append("%-9s %5.0f %8d  %-14s %6d %5d %7d %7d %8d %5.2f %6.1f" % [row.phase, row.fps, row.tick, row.worst, row.born, row.died, row.get("rtt", 0), row.get("bytes_in", 0)/WINDOW, row.get("bytes_out", 0)/WINDOW, row.get("fix", 0.0), row.get("stalls", 0.0)])
	return PoolStringArray(lines).join("\n")

func save(path: String) -> String:
	var text: String = report()
	Directory.new().make_dir_recursive(path.get_base_dir())
	var file: File = File.new()
	file.open(path, File.WRITE)
	file.store_string(text)
	file.close()
	return text

func network(link: MT_NetLink, guest: MT_NetGuest, probe: Dictionary) -> Dictionary:
	var traffic: Dictionary = link.sample()
	var total: int = 0
	for rtt in guest.rtts: total+= rtt
	traffic["rtt"] = total/max(guest.rtts.size(), 1)
	guest.rtts.clear()
	traffic["fix"] = probe.fix
	traffic["arrivals"] = probe.arrivals
	traffic["stalls"] = 100.0*probe.stalls/max(probe.moving, 1)
	probe.fix = 0.0
	probe.arrivals = {}
	probe.stalls = 0
	probe.moving = 0
	return traffic
