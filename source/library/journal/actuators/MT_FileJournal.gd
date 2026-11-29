# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

class_name MT_FileJournal
extends MT_Transcription

const LEVELS: Array = ["INFO", "WARN", "ERROR"]
const KEEP: int = 256


func enter(entity: int) -> void:
	var note: Array = tables[MT_Note][entity]
	var line: Array = [OS.get_ticks_msec(), note[0], note[1]]
	var journal: Array = tables[MT_Journal][id]
	journal.append(line)
	if journal.size() > (tables[MT_Capacity][id] if tables[MT_Capacity][id] != null else KEEP): journal.pop_front()
	var path: String = tables[MT_JournalFile][id]
	Directory.new().make_dir_recursive(path.get_base_dir())
	var file: File = File.new()
	file.open(path, File.READ_WRITE if file.file_exists(path) else File.WRITE)
	file.seek_end()
	file.store_line("%d %s %s" % [line[0], LEVELS[line[1]], line[2]])
	file.close()
