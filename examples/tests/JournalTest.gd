# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference

const PATH: String = "user://tests/journal.log"


func test_notes_reach_buffer_and_file_then_die() -> bool:
	Directory.new().remove(PATH)
	var scheduler: Scheduler = Scheduler.new()
	var lines: Array = []
	scheduler.open(Journaling, FileJournal.new(), [Journal.new(lines), JournalFile.new(PATH)])
	scheduler.open(Transience, OneTick.new(), [])
	var first: int = scheduler.composer.spawn([Note.new([Note.INFO, "phase light"]), Transient.new(true)])
	scheduler.composer.spawn([Note.new([Note.ERROR, "peer refused"]), Transient.new(true)])
	scheduler.update(0.1)
	scheduler.update(0.1)
	var file: File = File.new()
	file.open(PATH, File.READ)
	var text: String = file.get_as_text()
	file.close()
	var levels: Array = [lines[0][1], lines[1][1]]
	return levels == [Note.INFO, Note.ERROR] and lines[1][2] == "peer refused" and text.find("INFO phase light") != -1 and text.find("ERROR peer refused") != -1 and scheduler.composer.components.free.has(first)
