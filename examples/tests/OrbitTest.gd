# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at https://mozilla.org/MPL/2.0/.

extends Reference


func test_circle_orbit_keeps_radius_and_faces_center() -> bool:
	var scheduler: Scheduler = Scheduler.new()
	scheduler.open(MT_CircleOrbit, [])
	var eye: int = scheduler.composer.spawn([MT_Orbit.new(Vector3(1, 0, 1)), MT_Speed.new(PI*8.0), MT_Position.new(Vector3(1, 3, 5)), MT_Orientation.new(Vector3.ZERO)])
	scheduler.update(0.25)
	var tables: Dictionary = scheduler.composer.components.tables
	var at: Vector3 = tables[MT_Position][eye]
	var look: Vector3 = Basis(tables[MT_Orientation][eye]).z*-1.0
	var toward: Vector3 = (Vector3(1, 0, 1) - at).normalized()
	return at.is_equal_approx(Vector3(5, 3, 1)) and look.is_equal_approx(toward)
