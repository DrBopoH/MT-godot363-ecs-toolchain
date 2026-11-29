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
Project settings the framework expects: `physics/common/physics_interpolation` on (nodes move only on the physics tick); for touch, `input_devices/pointing/emulate_mouse_from_touch` on — `IntentInputs` keeps emulated clicks only inside `point` zones.

## Concepts

| Name | What it is |
|---|---|
| entity | a number |
| component | a class with a typed `value`; the class is the key, plain values live in arrays by entity number |
| system | a `Functor`; a family base class declares `needs` (subscription), `owns` (the system's own parameters), `uses` (other data it touches); an implementation only writes behaviour |
| `Scheduler` | orchestration: one pipeline run on the physics tick; `open` a system with its data, `include`/`exclude` cassettes, `find` shared data, hot `swap`; `Scheduler.new(root)` gives `Instancer` its root node |
| `Cassette` | a saved piece of pipeline: `pipeline(deck)` or the blocks `providers`, `drivers`, `actuators`; its fields are local data, fresh on every include |
| `Composer` | entity composition: `spawn`, `add`, `remove`, `kill`; subscribes entities to systems by their components |
| `Requests` | queues systems use to ask for changes (`spawning`, `appearing`, `dying`); applied after the physics tick |
| `Link` | base for components that reference another entity; links are cut before the target dies |
| `Transient` | marks an event entity; `Transience`/`OneTick` removes it at the end of the tick |
| `Blueprint` | component values on disk (`*.blueprint`, JSON inside), loaded with `preload` |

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
		deck.open(Periodic, [Interval.new(1.0), Countdown.new(0.0), Template.new(CRATE)])
		deck.open(Expiry, [])

	func actuators(deck: Scheduler) -> void:
		deck.open(Instancer, [])
		deck.open(DirectTranslator, [])




func _ready() -> void:
	deck = Scheduler.new(self)
	deck.include(Dispenser)

func _physics_process(delta: float) -> void: deck.update(delta)
```

```json
{
	"Scene": "res://crate.tscn",
	"Position": [0, 0, -5],
	"Lifetime": 0.8
}
```

## A system

```gdscript
class_name Decay
extends Functor


func needs() -> Array: return [Lifetime]
```

```gdscript
class_name Expiry
extends Decay


func update(delta: float) -> void:
	var lifetimes: Array = tables[Lifetime]
	for subscriber in subscribers:
		lifetimes[subscriber]-= delta
		if lifetimes[subscriber] <= 0.0: requests.dying.append(subscriber)
```

## Networking

The server is authoritative; the network stays behind one boundary, `NetWire` (inbox and outbox), so the same systems run on a loopback in tests and on ENet in a game.
`NetId` marks an entity for replication, `NetFields` lists the components that travel. Appearance and removal go reliably; values go only when a client cannot predict them — `Position` when it drifts from `Position + Velocity·dt`, other values when they change, every entity in full once per second.
Clients show others a couple of ticks behind (`NetInterpolate`) and predict their own entity, reconciling it with the server at the acknowledged input (`NetReconcile`).
Adapters: `NetLink` pumps any `NetworkedMultiplayerPeer`, `NetHost` admits peers by ticket (`NetTicket`, `HMACTicket`), `NetGuest` sends intents and tells the interface about a closed or lost host. Adapters never call game code: joins, leaves and messages land in `NetWire` and become one-tick entities (`NetJoined`, `NetLeft`, `NetMessage`) that any system can subscribe to; seats (`TemplateSeat`, `ControlledTally`, `NetDisembark`) give each peer an avatar and take it away.

## Console

The console lives apart from the launch log, as in screeps: the game prints its journal, commands come from a second terminal.

```
nc 127.0.0.1 19778
```

`ConsolePort` is the adapter: the seed creates it with a port and pumps it every tick; lines become one-tick `Command` events, and any system with `needs [Command]` and a `Usage` table answers them with `ConsoleWire.reply`. `help` lists exactly what is mounted, so the composition is the access control:

| Cassette | Commands |
|---|---|
| `Console` | `help`, `who`, `quit`, `log on [level]`/`log off`, `tail [n]`, `systems`, `cassettes`, `count`, `query <Component…>`, `inspect <id>`, `find <Component>` |
| `Debug` | `Console` and `include`, `exclude`, `open`, `close`, `swap`, `param`, `pause`, `resume`, `step [n]`, `get`, `set`, `add`, `remove`, `spawn <path.blueprint>`, `kill` |
| `NetConsole` | `Console` and `peers`, `kick <peer> [reason]`, `say <text>` |

Values are written as in blueprints (JSON, otherwise a string). Changes to the pipeline wait for the end of the tick (`Scheduler.defer`); while paused only systems with `always()` run — the console and `OneTick`.

```gdscript
var deck: Scheduler = Scheduler.new(self)
var port: ConsolePort

func _ready() -> void:
	deck.include(Debug)
	port = ConsolePort.new(deck.find(ConsoleWire), 19778)

func _physics_process(delta: float) -> void:
	port.pump()
	deck.update(delta)
```

## Proving ground

`examples/bench` wires every system together under staged load (warmup, light, medium, heavy, cooldown) and reports tick time per system, frames, traffic, round trip and prediction error.
`bench.tscn` is a menu for solo runs and joining a server; `host.tscn` is the server, best run with the headless server build of Godot 3.6.3; its console (`--console=<port>`, 19778 by default) adds `start`, `status`, `rate <hz>`, `shutdown [reason]` to `NetConsole`; `--debug-console` mounts `Debug`.

## Docs

Architecture, module graph and full reference: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/PROJECT-GRAPH.md](docs/PROJECT-GRAPH.md), [docs/REFERENCE.md](docs/REFERENCE.md) (in Russian).

## Layout

```
source/        the core (Scheduler, Functor, Cassette… and its components/, drivers/)
source/library/<module>/   the base set by module (time, blueprint, journal, input, motion, life, pilot, render, grab, net, seats, console, netconsole), inside: components/, adapters/, providers/, drivers/, actuators/
content/       data and compositions: blueprints/, settings/, cassettes/ (Console, Debug, NetConsole)
examples/      stands (stand_motion, dispenser, keyboard, look, grab, net, bench) and tests (examples/tests/seed.tscn)
```

## Roadmap

Details from prototype1 (OrbitLever, RaycastClamp, RangeStep) and network polish (send cost, start-of-run bursts, input catch-up) before the framework goes into Overlive as a submodule.

## Changes

See [CHANGELOG.md](CHANGELOG.md).

## License

[Mozilla Public License 2.0](LICENSE).
