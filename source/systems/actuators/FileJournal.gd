# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name FileJournal
extends Journaling

const LEVELS: Array = ["INFO", "WARN", "ERROR"]


func enter(entity: int) -> void:
	var note: Array = tables[Note][entity]
	var line: Array = [OS.get_ticks_msec(), note[0], note[1]]
	tables[Journal][id].append(line)
	var path: String = tables[JournalFile][id]
	Directory.new().make_dir_recursive(path.get_base_dir())
	var file: File = File.new()
	file.open(path, File.READ_WRITE if file.file_exists(path) else File.WRITE)
	file.seek_end()
	file.store_line("%d %s %s" % [line[0], LEVELS[line[1]], line[2]])
	file.close()
