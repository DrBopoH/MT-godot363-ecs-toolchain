[English](CHANGELOG.md) · [Русский](CHANGELOG.ru.md) · [Українська](CHANGELOG.uk.md)

# Changelog

Versions follow the sky scheme `vR.sB.C`: `a` marks an alpha build, `B` is the build number, `C` the commit count.

## Build 7 alpha — Name freeze, editor and voxel grid (v1.a7.18)

Added
- Editor: module `grid` (`MT_Cells` with grid functions — outer faces, reachability from outside, ray through cells, mesh and `ConcavePolygonShape` from voxels; `MT_Pins`; `MT_Tessellation`/`MT_VoxelMesh`), module `editor` (`MT_Focus`, `MT_Sculpture`/`MT_VoxelBrush`, adapters `MT_Workbench`, `MT_Inspector`, `MT_ContentTree`), render `MT_Mesh`, `MT_Materials`, `MT_Skin`/`MT_MeshSkin`, console `MT_ConsoleView`; cassette `MT_Editor` and the scene `examples/editor/seed.tscn` (tabs, orbit camera, inspector, content tree, console on Tab; a cassette opens as a sandbox tab with its systems' data in the inspector; the mouse edits the cells or pins row selected in the inspector (LMB adds, RMB removes, a drag fills a box, mirror), the held wheel orbits, undo and redo, mesh fitting, texture previews, the grid step belongs to the grid, not to the part). Console replies to `EVERYONE` fan out to each connected console; `MT_ConsolePort` leaves other consoles' lines alone. `MT_BlueprintSaver.encode` is static.
- Predicted own shots: `MT_HeldLauncher` stamps `Origin` (a core link: who spawned it) on every shot; a guest opens the same launcher for its predicted pilot and sees its shot at once, at its cube, while `MT_Exclusion`/`MT_OwnExclusion` drops the server copy of its own shots before the first frame. Stand `bench`: `Origin` is replicated, `--drive` also fires.
- `docs/`: `ARCHITECTURE.md` (principles, tick, subsystems, invariants, recipes), `PROJECT-GRAPH.md` (module registry with dependencies, levels, seed and open questions for the name freeze), `REFERENCE.md` (every class, component, system, adapter, cassette, console command and network message), in Russian.
- Third-person camera from segments (prototype1's OrbitLever, RaycastClamp and RangeStep, decomposed): `MT_Increment`/`MT_ScrollStep` turns two intents into `MT_Increments`; module `measure` steps any scalar component named by `MT_Subject` within `MT_Range` along a curve (`MT_Gradation`/`MT_LinearStep`, `MT_NormalStep`, `MT_ExponentialStep`, `MT_LogarithmicStep`); `MT_Attachment`/`MT_OrbitLever` puts an entity on a lever in the target's axes with the length from `MT_Distance`; `MT_Occlusion`/`MT_RaycastClamp` keeps it out of walls with an `MT_Offset` along the ray. The cassette `MT_ChaseCamera` joins them, stand `examples/chase` shows it. `Controls` declares `closer` and `farther` (mouse wheel).

Changed
- Tunables are data, not constants: `MT_NetTuning` (send chunk/refresh/epsilon, receive keep, interpolation drift/limit/jump), `MT_Capacity` for `MT_FileJournal`, `MT_Palette` for `MT_VoxelMesh`, `MT_NetHost.backlog`, `MT_NetGuest.ping`, `MT_Inspector.spatial`, `MT_ContentTree.shown`; defaults unchanged. `MT_IntentInputs` binds chords (`"Control+Z"`, `MT_IntentInputs.chord`). Undo is the system `MT_History`/`MT_Snapshots` (`Requests.removing` added for it); editor hotkeys are intents, `MT_EditorView` is an input sink; `MT_Workbench` keeps no history and reads the grid step from the brush.
- Editor layout: `MT_Editor` spawns its camera and anchor itself and keeps its data in fields; the default interface is the adapter `MT_EditorView`; `examples/editor/seed.tscn` is a sample seed only (the scene moved out of `content/`, bindings to `content/settings/editor.blueprint`); the brush owns `MT_Focus`; `MT_Look` can require held intents (`MT_Mask`), the editor orbits on the held wheel through it.
- Prefixes: every library and cassette class is `MT_<Name>` in `MT_<Name>.gd` (the core — `Scheduler`, `Functor`, `Cassette` and the rest — stays unprefixed), inner classes of tests are `Test_<Name>`; console commands and blueprints use the full name (`MT_Position`). Breaking. The workaround names `Displacement` and `Bounds` are back to `MT_Translation` and `MT_Range`.
- Name freeze and layout by module, breaking: the core stays in `source/`, the base set moves to `source/library/<module>/<role>/` (time, blueprint, journal, input, motion, life, pilot, render, grab, net, seats, console, netconsole), the library cassettes `MT_Console`, `MT_Debug`, `MT_NetConsole` are compositions in `content/cassettes/`. `MT_Countdown` and `MT_Interval` form the `time` module, `Proxy` joins the core, `MT_Eye` joins grab, `MT_BlueprintLoader.decode` is static.
- Families are process nouns: `Journaling` → `MT_Transcription`, `Echoing` → `MT_Echo`, `Looking` → `MT_Look`, `Orbiting` → `MT_Revolution`, `Following` → `MT_Attachment`, `Aging` → `MT_Decay`, `Launching` → `MT_Launch`, `Piloting` → `MT_Autopilot`, `Sensing` → `MT_Perception`, `Posing` → `MT_Placement`, `Translator` → `MT_Translation`, `Rotator` → `MT_Rotation`, `Picking` → `MT_Capture`, `Pointing` → `MT_Aim`, `Springing` → `MT_Traction`, `NetReceive` → `MT_NetReception`, `NetSend` → `MT_NetTransmission`, `NetEvents` → `MT_NetDispatch`, `Acking` → `MT_Acknowledgement`, `Seating` → `MT_Embarkation`, `Unseating` → `MT_Disembarkation`, `Seatkeeping` → `MT_Tally`, `Commanding` → `MT_Interpretation`.
- Components and implementations: `Holding` → `MT_Sustained`, `Holder` → `MT_Grabber`, `Holds` → `MT_Grabbed`, `NetUnseat` → `MT_NetDisembark`, `ControlledSeats` → `MT_ControlledTally`.

Performance
- `MT_NetSnapshotSend` compares by column (tables fetched once per tick, no calls per value): host send in the heavy phase 3.2 → 1.1 ms, host tick 5.1 → 2.9 ms (headless, 2 guests, 250 replicated entities).
- `MT_NetInterpolate` samples inline with cached columns: 1.7 → 1.1 ms on a guest in the heavy phase; `MT_NetSnapshotReceive` caches its columns. `MT_NetInterpolate.blend` is gone.
- Deaths go in a batch (`Composer.bury`): links to all dying entities are cut in one pass. 400 deaths among 700 entities 48 → 4 ms; the host no longer stalls on phase changes, so guests stop getting multi-tick corrections from input catch-up (one run had 4.4 m).

## Build 6 alpha — Cassettes and runtime console (v1.a6.7)

Added
- Cassettes: `Cassette` is a saved piece of pipeline — `pipeline(deck)` or the blocks `providers`, `drivers`, `actuators` it calls in that order; its fields are local data, fresh on every include. `Scheduler.include` mounts a cassette once (depth first), `exclude` takes back what it opened and the cassettes it brought in, counting shared ones; `close(position)` removes one system and lets its subscribers go; `find(Component)` returns the value a system holds, for adapters in the seed.
- Intents by name: `Scheduler.declare(names)` numbers intents in declaration order (a host and a guest that declare the same list get the same numbers), `intent(name)` or `intent([names])` and `mask(names)` read them, `intents` goes to `IntentInputs`; an undeclared name is an error. Stands share the `examples/common/Controls.gd` cassette instead of their own tables.
- `Template.instance(components)` copies a template with fresh arrays and dictionaries; `Periodic`, `HeldLauncher` and `TemplateSeat` use it.
- `Journal.entry(level, text)` builds a note entity; `Echoing`/`PrintNotes` prints notes to the terminal.
- `NetWire.message(wire, target, payload)` builds a project message.
- `Corrections` collects the shifts of `NetReconcile`.
- Network events: adapters put joins, leaves and project messages into `NetWire` (`EVENTS` slot), `NetEvents`/`NetTransientEvents` turns them into one-tick entities `NetJoined`, `NetLeft`, `NetMessage`; input acknowledgements go to the `ACKS` slot and `Acking`/`NetAcks` writes them into `Acked` of the peer's entities.
- Runtime console: the `ConsolePort` adapter listens on a local TCP port (`nc 127.0.0.1 19778` from a second terminal) and talks to the core through `ConsoleWire`; `Commanding`/`ConsoleCommands` turns lines into one-tick `Command` events, any system with `needs [Command]` and a `Usage` table answers them, `help` lists what is mounted. Cassettes: `Console` (help, who, quit, log, tail, systems, cassettes, count, query, inspect, find — read only), `Debug` (adds include, exclude, open, close, swap, param, pause, resume, step, get, set, add, remove, spawn, kill), `NetConsole` (adds peers, kick, say).
- `Functor.always()` keeps a system running while the deck is paused; `Scheduler.paused`, `steps` and `defer(target, method, arguments)` (structure changes after the tick). `OneTick` always runs.
- `NetWire.close(wire, target, reason)`.
- Seats: `Seating`/`TemplateSeat` spawns an avatar from a `Template` with `Controlled` and `Player` when a peer joins, `Seatkeeping`/`ControlledSeats` keeps `Seats` (peer → avatar), `Unseating`/`NetUnseat` removes the avatar when the peer leaves.

Changed
- `Scheduler.open(System, [data])` creates the system itself and takes its family from the parent class; it returns the system. `swap(System)` likewise. Breaking: `open(Family, System.new(), [...])` is gone.
- `NetHost` no longer emits `admitted`, `departed` and `message`, `NetGuest` no longer emits `message`: the core reads them as events. `NetGuest.departed` stays for the interface. `NetWire.fill` completes a wire with all slots.
- `IntentInputs` takes one sink or a list of sinks and `push(intent, value)` sends to all of them.
- `NetGuest` departs by itself after `limit` ms of silence with the reason `silent` (once, also for a close or a loss); `NetLink` sends nothing after the link closed during a commit.
- `FileJournal` keeps the last 256 entries in `Journal`.
- `MeteredScheduler` is now `PerfScheduler`. Breaking.
- `Scheduler.new(root)` gives the root node to every system that owns `Root` and got none — `Instancer` no longer needs `Root` in its data.
- Stand `bench`: scenes are `.tscn` files in `content/`, seeds keep only adapters; joins, leaves, colors, reports, the own pilot and phases go through systems (`TemplateSeat`, `Paintjob`, `Reports`, `Announce`, `Hearing`, `Adopt`, `Greet`, `Farewell`); measuring probes are a separate cassette `Probes` (system `Watch`), so their cost now shows in the tick. Stand `net` seats players with the library seats.
- Stands `keyboard`, `grab`, `net` share the `examples/common/Walk.gd` cassette. Stand `bench`: the overview camera is a scene, `Perf` saves reports and gathers traffic, seeds keep no input tee and no silence timer.
- Stand `bench`: the host takes commands on the console port instead of stdin (`BenchCommands`: start, status, rate, shutdown; `--console=<port>`, `--debug-console` mounts `Debug`), `--autostart` and `--duration` issue the same commands; guests show `say`.
- Stands use the new form; `dispenser` is a seed with a cassette, `bench` is built from cassettes (`Motion`, `Simulation`, `Render`, `Tail`, roles `Solo`, `Host`, `Guest`, menu `Backdrop`).

Fixed
- Stand `net`: the guest opens `NetClock` and `NetInterpolate` the receiver needs since Build 5.

## Build 5 alpha — Proving ground and lean replication (v1.a5.18)

Added
- Stand `bench`: a proving ground that wires every system together under staged load (warmup, light, medium, heavy, cooldown) in solo, host and guest roles; a menu over the arena (`bench.tscn`: tick rate, nickname and cube color, solo, server address, join, report with copy, exit), a Minecraft-style journal `Overlay`, a server console (`start`, `status`, `rate`, `kick`, `shutdown`, `help`; `--autostart`, `--duration`), reports to a file and to the host, a modal on a closed, silent or lost host. Built for Android and Linux through the editor's export presets.
- `MeteredScheduler` times every system and the tick boundary; `sample()` returns average, p95 and max per window.
- Protocol: ping/pong round-trip time, `NetHost.close(reason)` drops every guest at once, `MESSAGE` carries project data both ways; `NetGuest.silence()`; `NetLink.sample()` traffic counters.
- Smooth replicas: `STATE` carries the host tick, a per-tick `TICK` keeps the client clock, `APPEAR` carries its tick; `NetHistory`, `NetClock`, `NetDelay` and `Interpolation`/`NetInterpolate` show others a couple of ticks behind, blending Vector3, Transform and float, and hand a replica to `Movement` once past the last snapshot.
- Own-entity prediction: inputs grouped by `SEQ`, `NetHost.step()` applies one group per host tick and records `acks`, replicated `Acked`; `Reconciliation`/`NetReconcile` keeps a `NetTrail` and shifts it by the host's error at the acknowledged input; `Predicted` marks the predicted entity.
- `Pose` with `PoseReader` (body → data) and `PoseWriter` (data → node) for physics bodies; `Eye` marks a picking camera.
- `Launching`/`HeldLauncher` fires a template along the shooter's view while an intent is held; `Piloting`/`WanderPilot` is a seeded bot that presses intents on its own channel like a player.
- Touch in `IntentInputs`: `Zones` in the bindings blueprint — stick, button, drag and point, one finger per zone; emulated mouse events count only inside `point` zones.
- Journal: a note is an entity with `Note` ([level, text]) and `Transient`; `Journaling`/`FileJournal` appends it to the `Journal` buffer and to a file.
- `Orbit` (center) with `Orbiting`/`CircleOrbit`: an entity circles the center at its `Speed` and faces it.

Changed
- Replication sends only what a client cannot predict: `Position` when it drifts from `Position + Velocity·dt` since the last send, other values when they change, every entity in full once per `REFRESH` ticks. Measured on phones: heavy-phase traffic from ~3 MB/s to 0.1–0.5 MB/s per guest, guest tick 2–3× lower.
- Snapshots go in packets of 8 entities to stay under the MTU, unordered and unreliable.
- `NetSnapshotReceive` caches which slots are links, keeps only the latest entry for values that are not interpolated, and resolves links to entities not yet known a tick later.
- `Picking` needs `Eye`.
- Touch relies on the engine's `emulate_mouse_from_touch` instead of re-injecting mouse events; set `IntentInputs.screen` to the visible viewport size when the project stretches.

Fixed
- A spawned entity is complete before any system subscribes: `enter` no longer sees half-built entities.
- `NetGuest.departed` fires only for the host, not for other guests.

## Build 4 alpha — Replication and networking (v1.a4.7)

Added
- Networking: `NetId` marks an entity for replication; `NetSend`/`NetSnapshotSend` and `NetReceive`/`NetSnapshotReceive` replicate the components listed in `NetFields` through the `NetWire` boundary (appearance and removal reliable, values unreliable, links translated, late joiners get everything).
- Network adapters: `NetLink` pumps a `NetworkedMultiplayerPeer` (ENet, WebSocket…), `NetHost` admits peers by ticket and turns their intents into `Scheduler.input`, releasing held keys on disconnect; `NetGuest` sends intents and the ticket. `NetTicket` contract and `HMACTicket` (HMAC-SHA256).
- `NetGuest.departed` reports a lost or unreachable host, so the project can react.
- Stand `net`: one server and several clients on one machine.

Changed
- `IntentInputs` writes into any sink with `input(channel, intent, value)` — `Scheduler` or `NetGuest`.
- `Scheduler.open` sets a system's parameters before binding, so its contract can depend on them.

Fixed
- Adding a component an entity already has no longer subscribes systems twice.
- Entities spawned from one blueprint no longer share mutable values.

## Build 3 alpha — Layered input and grabbing (v1.a3.18)

Added
- Layered input: `IntentInputs` adapter takes the whole Godot event stream and turns keys into intents by bindings; `Scheduler.input(channel, intent, value)` queues them; `Controlled` ties an entity to a control channel (player, network, AI alike).
- `Latch` provider: `Held`, `Pressed`, `Released` bit masks and summed `Axes` per tick; a release in the same tick as its press is deferred.
- `Resolver`: click or hold per intent mask (`Mask`, `Threshold`, `Durations`, `Clicked`, `Holding`).
- `DirectionFromIntents` converter, `Thrust`/`DirectThrust` with `Speed`.
- Bindings as layered blueprints: factory defaults in `res://`, player changes in `user://`; `BlueprintSaver` writes blueprints; `Trigger` and `Bindings` components.
- Stand `keyboard`: the cube driven through the whole input chain.
- Mouse look: `Orientation`, `Looking`/`RelativeEuler` with `Sensitivity` and `PitchLimits` (degrees), `Rotator`/`DirectRotator`; `LocalThrust` moves in the view axes without the vertical. Stand `look`.
- Events as ordinary entities: `Transient` component and `Transience`/`OneTick`, which kills its subscribers at the end of the tick; put it last in the pipeline.
- Grabbing by cursor: a grip is an entity with `Holder` and `Holds` links, `Grip`, `Reach` and `Position`. `Picking`/`RaycastPicker` casts a ray through the cursor, `Pointing`/`CursorAnchor` keeps the grip on the cursor ray, `Springing` pulls the body with a critically damped spring (`Strength`): `SpringFollow` by force, `ImpulseSpringFollow` by impulse. Stand `grab`.
- README in English, Russian and Ukrainian; this changelog.
- Mozilla Public License 2.0: `LICENSE` and a license header in every script.

Changed
- Actuators run on the physics tick, so nodes move only there; turn on `physics/common/physics_interpolation` in the project for smooth display. `DirectTranslator` places a new body and resets its interpolation on `enter`.
- `BlueprintLoader` and `BlueprintSaver` are `tool` scripts and work in the editor.
- `Scheduler.physic` is now `Scheduler.update`.

Removed
- The `RENDER` rate, `rate()` in the system contract and `Scheduler.render`: one pipeline on the physics tick; smooth display comes from physics interpolation (a look test showed 20 ticks with interpolation beat 60 without). Breaking: families drop `rate()`, seeds drop `_process`.
- `Event` base class: an event is an entity with `Transient`.

## Build 2 alpha — Entity lifecycle and blueprints (v1.a2.17)

Added
- `Requests`: systems ask for changes through queues `spawning`, `appearing`, `dying`; the composer applies them after the physics tick, in that order.
- `Composer`: entity composition moved out of `Scheduler` (`spawn`, `add`, `remove`, `kill`, subscription).
- `uses()` in the system contract: data a system touches without subscribing by it.
- `Link`: components referencing another entity; links are cut before the target dies.
- `Event`: one-tick event entities.
- Reuse of freed entity numbers; component tables double when numbers run out.
- `Blueprint` and `BlueprintLoader`: `*.blueprint` files (JSON) loaded with `preload` and passed straight to `spawn`, `open` or `Template`.
- Base set in `source/`: components `Position`, `Proxy`, `Scene`, `Root`, `Lifetime`, `Interval`, `Countdown`, `Template`, `Velocity`, `Offset`, `Target`; actuators `Translator`/`DirectTranslator`, `Embodiment`/`Instancer`; drivers `Aging`/`Expiry`, `Emission`/`Periodic`, `Movement`/`LinearMovement`, `Following`/`AnchorFollow`.
- Stands `dispenser` and `grab`.

Changed
- `kill` calls every `exit` while the entity is whole, then clears it; killing an already freed number does nothing.
- Systems without `needs` have no subscribers.
- File names in PascalCase after `class_name`; tests moved to `examples/tests/`.
- Breaking: `scheduler.spawn` and friends moved to `scheduler.composer`; systems write `requests.dying` instead of `dying`.

## Build 1 alpha — ECS core (v1.a1.13)

Added
- Core: `Scheduler`, `Components`, `Pipeline`, `Functor`.
- Entities as numbers, components as classes with a typed `value`, data in arrays by entity number.
- System families declare `needs`, `owns` and `rate`; systems are entities, their parameters are components at their own number.
- Automatic subscription by `needs` on `spawn`, `add` and `open`; `remove` with unsubscription; hot `swap` within a family.
- Death queue applied after the physics tick; `enter` and `exit` hooks.
- Stand `stand_motion` and the test seed.
