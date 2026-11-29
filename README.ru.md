# MT-godot363-ecs-toolchain

[English](README.md) · [Русский](README.ru.md) · [Українська](README.uk.md)

Фреймворк entity-component-system для Godot 3.6.3 от MorangTong creative studio.
Сущности — номера, данные компонентов лежат в простых массивах по этим номерам, а ноды — только визуальный прокси.
Одно и то же ядро работает на сервере без нод и на клиенте, который их рисует.

Статус: альфа. Создан и используется для вехикл-комбата Overlive.

## Установка

```
git submodule add https://github.com/DrBopoH/MT-godot363-ecs-toolchain addons/MT-godot363-ecs-toolchain
```

Классы регистрируются через `class_name`; один раз открой проект в редакторе, чтобы Godot их подхватил.
Чтобы файлы `*.blueprint` попали в экспорт, добавь `*.blueprint` в фильтр non-resource files.
Настройки проекта, которых ждёт фреймворк: `physics/common/physics_interpolation` включена (узлы двигаются только на физическом тике); для тача `input_devices/pointing/emulate_mouse_from_touch` включена — `IntentInputs` оставляет эмулированные клики только в зонах `point`.

## Понятия

| Имя | Что это |
|---|---|
| сущность | номер |
| компонент | класс с типизированным `value`; класс — ключ, простые значения лежат в массивах по номеру сущности |
| система | `Functor`; базовый класс семейства объявляет `needs` (подписка), `owns` (параметры самой системы), `uses` (другие данные, которые она трогает); реализация пишет только поведение |
| `Scheduler` | оркестрация: один пайплайн на физическом тике; `open` открывает систему с её данными, `include`/`exclude` подключают и снимают кассеты, `find` достаёт общие данные, горячий `swap`; `Scheduler.new(root)` даёт `Instancer` корневой узел |
| `Cassette` | сохранённый кусок пайплайна: `pipeline(deck)` или блоки `providers`, `drivers`, `actuators`; поля кассеты — её локальные данные, свежие при каждом подключении |
| `Composer` | состав сущностей: `spawn`, `add`, `remove`, `kill`; подписывает сущности на системы по их компонентам |
| `Requests` | очереди, через которые системы просят изменений (`spawning`, `appearing`, `dying`); выполняются после физического тика |
| `Link` | база для компонентов-ссылок на другую сущность; ссылки снимаются до смерти цели |
| `Transient` | метка сущности-события; `Transience`/`OneTick` убирает её в конце тика |
| `Blueprint` | значения компонентов на диске (`*.blueprint`, внутри JSON), грузятся через `preload` |

Роли систем: providers приносят внешний мир в компоненты, drivers — чистая математика над компонентами, actuators переносят компоненты в ноды.

## Зерно и кассета

Зерно — адаптер движка: создаёт `Scheduler` со своим корневым узлом, подключает кассету и пересылает физический тик. В зерне и в кассете пишутся одни и те же строки, поэтому зерно может открывать системы и руками.

- `deck.open(Система, [данные])` — семейство системы (её место в пайплайне) берётся из родительского класса; данные — экземпляры компонентов.
- `deck.include(Кассета)` — системы кассеты встают в это место, в глубину; одна кассета монтируется один раз, `exclude` снимает то, что она открыла.
- `deck.declare([имена])` нумерует намерения в порядке объявления, `deck.intent(имя)` и `deck.mask(имена)` их читают; бинды и данные систем пишутся именами, а не номерами.
- `deck.find(Компонент)` — значение, которое держит система, для адаптеров зерна (сетевой провод, буфер журнала).
- `pipeline` по умолчанию зовёт `providers`, `drivers`, `actuators` по порядку — по направлению данных в тике. Маленькая кассета переопределяет сам `pipeline`.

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

## Система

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

## Сеть

Сервер авторитетен; сеть стоит за одной границей `NetWire` (входящие и исходящие), поэтому одни и те же системы работают на петле в тестах и на ENet в игре.
`NetId` помечает сущность для репликации, `NetFields` перечисляет компоненты, которые передаются. Появление и пропажа идут надёжно; значения — только когда клиент не угадает их сам: `Position` — когда она уходит от `Position + Velocity·dt`, остальное — при изменении, каждая сущность целиком раз в секунду.
Клиент показывает чужие сущности на пару тиков позади (`NetInterpolate`) и предсказывает свою, сверяя её с сервером на подтверждённом вводе (`NetReconcile`).
Адаптеры: `NetLink` опрашивает любой `NetworkedMultiplayerPeer`, `NetHost` допускает пиров по билету (`NetTicket`, `HMACTicket`), `NetGuest` шлёт намерения и сообщает интерфейсу о закрытом или потерянном хосте. Адаптеры не вызывают код игры: входы, выходы и сообщения ложатся в `NetWire` и становятся сущностями на один тик (`NetJoined`, `NetLeft`, `NetMessage`), на которые подписывается любая система; места (`TemplateSeat`, `ControlledTally`, `NetDisembark`) дают каждому пиру аватар и забирают его.

## Консоль

Консоль живёт отдельно от лога запуска, как в screeps: игра пишет журнал, команды идут из соседнего терминала.

```
nc 127.0.0.1 19778
```

`ConsolePort` — адаптер: зерно создаёт его с портом и прокачивает каждый тик; строки становятся одноразовыми событиями `Command`, отвечает любая система с `needs [Command]` и таблицей `Usage` через `ConsoleWire.reply`. `help` перечисляет ровно смонтированное, поэтому состав кассет и есть разграничение доступа:

| Кассета | Команды |
|---|---|
| `Console` | `help`, `who`, `quit`, `log on [уровень]`/`log off`, `tail [n]`, `systems`, `cassettes`, `count`, `query <Компонент…>`, `inspect <id>`, `find <Компонент>` |
| `Debug` | `Console` и `include`, `exclude`, `open`, `close`, `swap`, `param`, `pause`, `resume`, `step [n]`, `get`, `set`, `add`, `remove`, `spawn <путь.blueprint>`, `kill` |
| `NetConsole` | `Console` и `peers`, `kick <пир> [причина]`, `say <текст>` |

Значения пишутся как в blueprints (JSON, иначе строка). Изменения пайплайна ждут конца тика (`Scheduler.defer`); на паузе работают только системы с `always()` — консоль и `OneTick`.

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

## Полигон

`examples/bench` связывает все системы под ступенчатой нагрузкой (разминка, лёгкая, средняя, тяжёлая, спад) и отчитывается временем тика по системам, кадрами, трафиком, пингом и ошибкой предсказания.
`bench.tscn` — меню для соло и входа на сервер; `host.tscn` — сервер, лучше запускать серверной сборкой Godot 3.6.3 без окна; его консоль (`--console=<порт>`, по умолчанию 19778) добавляет к `NetConsole` команды `start`, `status`, `rate <гц>`, `shutdown [причина]`; `--debug-console` монтирует `Debug`.

## Документация

Устройство, граф модулей и полный справочник: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/PROJECT-GRAPH.md](docs/PROJECT-GRAPH.md), [docs/REFERENCE.md](docs/REFERENCE.md).

## Раскладка

```
source/        ядро (Scheduler, Functor, Cassette… и его components/, drivers/)
source/library/<модуль>/   базовый набор по модулям (time, blueprint, journal, input, motion, life, pilot, render, grab, net, seats, console, netconsole), внутри: components/, adapters/, providers/, drivers/, actuators/
content/       данные и составы: blueprints/, settings/, cassettes/ (Console, Debug, NetConsole)
examples/      стенды (stand_motion, dispenser, keyboard, look, grab, net, bench) и тесты (examples/tests/seed.tscn)
```

## Планы

Детали из prototype1 (OrbitLever, RaycastClamp, RangeStep) и полировка сети (цена отправки, всплески на старте прогона, догоняние ввода) перед подключением фреймворка в Overlive сабмодулем.

## Изменения

См. [CHANGELOG.ru.md](CHANGELOG.ru.md).

## Лицензия

[Mozilla Public License 2.0](LICENSE).
