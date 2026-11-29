# MT-godot363-ecs-toolchain

[English](README.md) · [Русский](README.ru.md) · [Українська](README.uk.md)

An entity-component-system framework for Godot 3.6.3 by MorangTong creative studio.
Entities are numbers, component data lives in plain arrays indexed by those numbers, and nodes are only visual proxies.
The same core runs on a server without nodes and on a client that draws them.

Status: alpha. Built and used for the vehicle-combat game Overlive.

## Install

```
git submodule add https://github.com/DrBopoH/MT-godot363-ecs-toolchain addons/MT-godot363-ecs-toolchain
```

Classes register through `class_name`; open the project once in the editor so Godot picks them up.
To export `*.blueprint` files, add `*.blueprint` to the export filter for non-resource files.
Project settings the framework expects: `physics/common/physics_interpolation` on (nodes move only on the physics tick); for touch, `input_devices/pointing/emulate_mouse_from_touch` on — `MT_IntentInputs` keeps emulated clicks only inside `point` zones.

## Concepts

| Name | What it is |
|---|---|
| entity | a number |
| component | a class with a typed `value`; the class is the key, plain values live in arrays by entity number |
| system | a `Functor`; a family base class declares `needs` (subscription), `owns` (the system's own parameters), `uses` (other data it touches); an implementation only writes behaviour |
| `Scheduler` | orchestration: one pipeline run on the physics tick; `open` a system with its data, `include`/`exclude` cassettes, `find` shared data, hot `swap`; `Scheduler.new(root)` gives `MT_Instancer` its root node |
| `Cassette` | a saved piece of pipeline: `pipeline(deck)` or the blocks `providers`, `drivers`, `actuators`; its fields are local data, fresh on every include |
| `Composer` | entity composition: `spawn`, `add`, `remove`, `kill`; subscribes entities to systems by their components |
| `Requests` | queues systems use to ask for changes (`spawning`, `appearing`, `dying`); applied after the physics tick |
| `Link` | base for components that reference another entity; links are cut before the target dies |
| `Transient` | marks an event entity; `Transience`/`OneTick` removes it at the end of the tick |
| `MT_Blueprint` | component values on disk (`*.blueprint`, JSON inside), loaded with `preload` |

Roles of systems: providers bring the outside world into components, drivers are pure math over components, actuators write components into nodes.

## A seed and a cassette

A seed is the engine adapter: it creates the `Scheduler` with its root node, includes a cassette and forwards the physics tick. The same lines go into a seed and into a cassette, so a seed can also open systems by hand.

- `deck.open(System, [data])` — the system's family (its place in the pipeline) comes from its parent class; data are component instances.
- `deck.include(Cassette)` — the cassette's systems go in at this point, depth first; one cassette is mounted once, `exclude` takes back what it opened.
- `deck.declare([names])` numbers intents in declaration order, `deck.intent(name)` and `deck.mask(names)` read them; bindings and system data use names, never numbers.
- `deck.find(Component)` — the value a system holds, for adapters in the seed (a network wire, a journal buffer).
- The default `pipeline` runs `providers`, `drivers`, `actuators` in that order — the direction of data in a tick. A small cassette overrides `pipeline` itself.

```gdscript
extends Spatial

const CRATE = preload("res://content/blueprints/crate.blueprint")

var deck: Scheduler


class Dispenser:
	extends Cassette

	func drivers(deck: Scheduler) -> void:
		deck.open(MT_Periodic, [MT_Interval.new(1.0), MT_Countdown.new(0.0), MT_Template.new(CRATE)])
		deck.open(MT_Expiry, [])

	func actuators(deck: Scheduler) -> void:
		deck.open(MT_Instancer, [])
		deck.open(MT_DirectTranslator, [])




func _ready() -> void:
	deck = Scheduler.new(self)
	deck.include(Dispenser)

func _physics_process(delta: float) -> void: deck.update(delta)
```

```json
{
	"MT_Scene": "res://crate.tscn",
	"MT_Position": [0, 0, -5],
	"MT_Lifetime": 0.8
}
```

## A system

```gdscript
class_name MT_Decay
extends Functor


func needs() -> Array: return [MT_Lifetime]
```

```gdscript
class_name MT_Expiry
extends MT_Decay


func update(delta: float) -> void:
	var lifetimes: Array = tables[MT_Lifetime]
	for subscriber in subscribers:
		lifetimes[subscriber]-= delta
		if lifetimes[subscriber] <= 0.0: requests.dying.append(subscriber)
```

## Networking

The server is authoritative; the network stays behind one boundary, `MT_NetWire` (inbox and outbox), so the same systems run on a loopback in tests and on ENet in a game.
`MT_NetId` marks an entity for replication, `MT_NetFields` lists the components that travel. Appearance and removal go reliably; values go only when a client cannot predict them — `MT_Position` when it drifts from `MT_Position + MT_Velocity·dt`, other values when they change, every entity in full once per second.
Clients show others a couple of ticks behind (`MT_NetInterpolate`) and predict their own entity, reconciling it with the server at the acknowledged input (`MT_NetReconcile`).
Adapters: `MT_NetLink` pumps any `NetworkedMultiplayerPeer`, `MT_NetHost` admits peers by ticket (`MT_NetTicket`, `MT_HMACTicket`), `MT_NetGuest` sends intents and tells the interface about a closed or lost host. Adapters never call game code: joins, leaves and messages land in `MT_NetWire` and become one-tick entities (`MT_NetJoined`, `MT_NetLeft`, `MT_NetMessage`) that any system can subscribe to; seats (`MT_TemplateSeat`, `MT_ControlledTally`, `MT_NetDisembark`) give each peer an avatar and take it away.

## Console

The console lives apart from the launch log, as in screeps: the game prints its journal, commands come from a second terminal.

```
nc 127.0.0.1 19778
```

`MT_ConsolePort` is the adapter: the seed creates it with a port and pumps it every tick; lines become one-tick `MT_Command` events, and any system with `needs [MT_Command]` and a `MT_Usage` table answers them with `MT_ConsoleWire.reply`. `help` lists exactly what is mounted, so the composition is the access control:

| Cassette | Commands |
|---|---|
| `MT_Console` | `help`, `who`, `quit`, `log on [level]`/`log off`, `tail [n]`, `systems`, `cassettes`, `count`, `query <Component…>`, `inspect <id>`, `find <Component>` |
| `MT_Debug` | `MT_Console` and `include`, `exclude`, `open`, `close`, `swap`, `param`, `pause`, `resume`, `step [n]`, `get`, `set`, `add`, `remove`, `spawn <path.blueprint>`, `kill` |
| `MT_NetConsole` | `MT_Console` and `peers`, `kick <peer> [reason]`, `say <text>` |

Values are written as in blueprints (JSON, otherwise a string). Changes to the pipeline wait for the end of the tick (`Scheduler.defer`); while paused only systems with `always()` run — the console and `OneTick`.

```gdscript
var deck: Scheduler = Scheduler.new(self)
var port: MT_ConsolePort

func _ready() -> void:
	deck.include(MT_Debug)
	port = MT_ConsolePort.new(deck.find(MT_ConsoleWire), 19778)

func _physics_process(delta: float) -> void:
	port.pump()
	deck.update(delta)
```

## Editor

`examples/editor/seed.tscn` is an editor scene for parts: one part per tab in the middle, an orbiting camera, the entity inspector and the `res://` content tree on the right, the console on Tab. A part is a raw mesh (`.tres`) with materials (`SpatialMaterial` or `ShaderMaterial` from prepared shader files), voxels of its building area on a grid as wide as a pin, and pins (cell + face normal). It saves the part blueprint, the voxel collision (`.shape.tres`) and materials into `res://`; pins that cannot be touched from outside are dropped on save. Run it from the project on a computer. Details are in [docs/REFERENCE.md](docs/REFERENCE.md#editor).

## Proving ground

`examples/bench` wires every system together under staged load (warmup, light, medium, heavy, cooldown) and reports tick time per system, frames, traffic, round trip and prediction error.
`bench.tscn` is a menu for solo runs and joining a server; `host.tscn` is the server, best run with the headless server build of Godot 3.6.3; its console (`--console=<port>`, 19778 by default) adds `start`, `status`, `rate <hz>`, `shutdown [reason]` to `MT_NetConsole`; `--debug-console` mounts `MT_Debug`.

## Docs

Architecture, module graph and full reference: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/PROJECT-GRAPH.md](docs/PROJECT-GRAPH.md), [docs/REFERENCE.md](docs/REFERENCE.md) (in Russian).

## Layout

```
source/        the core (Scheduler, Functor, Cassette… and its components/, drivers/)
source/library/<module>/   the base set by module (time, measure, grid, editor, blueprint, journal, input, motion, life, pilot, render, grab, net, seats, console, netconsole), inside: components/, adapters/, providers/, drivers/, actuators/
content/       data and compositions: blueprints/, settings/, cassettes/ (MT_Console, MT_Debug, MT_NetConsole, MT_ChaseCamera, MT_Editor), scenes/
examples/      stands (stand_motion, dispenser, keyboard, look, grab, chase, editor, net, bench) and tests (examples/tests/seed.tscn)
```

## Roadmap

The framework goes into Overlive as a submodule; next come the vehicle mechanics on raycast wheels and parts glued by pins.

## Changes

See [CHANGELOG.md](CHANGELOG.md).

## License

[Mozilla Public License 2.0](LICENSE).
