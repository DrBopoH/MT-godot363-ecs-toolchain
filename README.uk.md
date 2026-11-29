# MT-godot363-ecs-toolchain

[English](README.md) · [Русский](README.ru.md) · [Українська](README.uk.md)

Фреймворк entity-component-system для Godot 3.6.3 від MorangTong creative studio.
Сутності — номери, дані компонентів лежать у простих масивах за цими номерами, а ноди — лише візуальний проксі.
Те саме ядро працює на сервері без нод і на клієнті, який їх малює.

Статус: альфа. Створений і використовується для вехікл-комбату Overlive.

## Встановлення

```
git submodule add https://github.com/DrBopoH/MT-godot363-ecs-toolchain addons/MT-godot363-ecs-toolchain
```

Класи реєструються через `class_name`; один раз відкрий проєкт у редакторі, щоб Godot їх підхопив.
Щоб файли `*.blueprint` потрапили в експорт, додай `*.blueprint` у фільтр non-resource files.
Налаштування проєкту, на які розраховує фреймворк: `physics/common/physics_interpolation` увімкнена (вузли рухаються лише на фізичному тіку); для тачу `input_devices/pointing/emulate_mouse_from_touch` увімкнена — `MT_IntentInputs` лишає емульовані кліки тільки в зонах `point`.

## Поняття

| Ім'я | Що це |
|---|---|
| сутність | номер |
| компонент | клас із типізованим `value`; клас — ключ, прості значення лежать у масивах за номером сутності |
| система | `Functor`; базовий клас сімейства оголошує `needs` (підписка), `owns` (параметри самої системи), `uses` (інші дані, яких вона торкається); реалізація пише лише поведінку |
| `Scheduler` | оркестрація: один пайплайн на фізичному тіку; `open` відкриває систему з її даними, `include`/`exclude` підключають і знімають касети, `find` дістає спільні дані, гаряча заміна `swap`; `Scheduler.new(root)` дає `MT_Instancer` кореневий вузол |
| `Cassette` | збережений шматок пайплайна: `pipeline(deck)` або блоки `providers`, `drivers`, `actuators`; поля касети — її локальні дані, свіжі при кожному підключенні |
| `Composer` | склад сутностей: `spawn`, `add`, `remove`, `kill`; підписує сутності на системи за їхніми компонентами |
| `Requests` | черги, через які системи просять змін (`spawning`, `appearing`, `dying`); виконуються після фізичного тіку |
| `Link` | база для компонентів-посилань на іншу сутність; посилання знімаються до смерті цілі |
| `Transient` | мітка сутності-події; `Transience`/`OneTick` прибирає її наприкінці тіку |
| `MT_Blueprint` | значення компонентів на диску (`*.blueprint`, усередині JSON), вантажаться через `preload` |

Ролі систем: providers приносять зовнішній світ у компоненти, drivers — чиста математика над компонентами, actuators переносять компоненти в ноди.

## Зерно і касета

Зерно — адаптер рушія: створює `Scheduler` зі своїм кореневим вузлом, підключає касету й пересилає фізичний тік. У зерні й у касеті пишуться ті самі рядки, тож зерно може відкривати системи й вручну.

- `deck.open(Система, [дані])` — сімейство системи (її місце в пайплайні) береться з батьківського класу; дані — екземпляри компонентів.
- `deck.include(Касета)` — системи касети стають у це місце, вглиб; одна касета монтується один раз, `exclude` знімає те, що вона відкрила.
- `deck.declare([імена])` нумерує наміри в порядку оголошення, `deck.intent(ім'я)` і `deck.mask(імена)` їх читають; бінди й дані систем пишуться іменами, а не номерами.
- `deck.find(Компонент)` — значення, яке тримає система, для адаптерів зерна (мережевий провід, буфер журналу).
- `pipeline` за замовчуванням викликає `providers`, `drivers`, `actuators` по черзі — за напрямком даних у тіку. Маленька касета перевизначає сам `pipeline`.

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

## Система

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

## Мережа

Сервер авторитетний; мережа стоїть за однією межею `MT_NetWire` (вхідні й вихідні), тому ті самі системи працюють на петлі в тестах і на ENet у грі.
`MT_NetId` позначає сутність для реплікації, `MT_NetFields` перелічує компоненти, що передаються. Поява і зникнення йдуть надійно; значення — лише коли клієнт не вгадає їх сам: `MT_Position` — коли вона відходить від `MT_Position + MT_Velocity·dt`, решта — при зміні, кожна сутність повністю раз на секунду.
Клієнт показує чужі сутності на кілька тіків позаду (`MT_NetInterpolate`) і передбачає свою, звіряючи її із сервером на підтвердженому вводі (`MT_NetReconcile`).
Адаптери: `MT_NetLink` опитує будь-який `NetworkedMultiplayerPeer`, `MT_NetHost` допускає пірів за квитком (`MT_NetTicket`, `MT_HMACTicket`), `MT_NetGuest` надсилає наміри й повідомляє інтерфейс про закритий або втрачений хост. Адаптери не викликають код гри: входи, виходи й повідомлення лягають у `MT_NetWire` і стають сутностями на один тік (`MT_NetJoined`, `MT_NetLeft`, `MT_NetMessage`), на які підписується будь-яка система; місця (`MT_TemplateSeat`, `MT_ControlledTally`, `MT_NetDisembark`) дають кожному піру аватар і забирають його.

## Консоль

Консоль живе окремо від логу запуску, як у screeps: гра пише журнал, команди йдуть із сусіднього термінала.

```
nc 127.0.0.1 19778
```

`MT_ConsolePort` — адаптер: зерно створює його з портом і прокачує щотіку; рядки стають одноразовими подіями `MT_Command`, відповідає будь-яка система з `needs [MT_Command]` і таблицею `MT_Usage` через `MT_ConsoleWire.reply`. `help` перелічує саме змонтоване, тож склад касет і є розмежуванням доступу:

| Касета | Команди |
|---|---|
| `MT_Console` | `help`, `who`, `quit`, `log on [рівень]`/`log off`, `tail [n]`, `systems`, `cassettes`, `count`, `query <Компонент…>`, `inspect <id>`, `find <Компонент>` |
| `MT_Debug` | `MT_Console` і `include`, `exclude`, `open`, `close`, `swap`, `param`, `pause`, `resume`, `step [n]`, `get`, `set`, `add`, `remove`, `spawn <шлях.blueprint>`, `kill` |
| `MT_NetConsole` | `MT_Console` і `peers`, `kick <пир> [причина]`, `say <текст>` |

Значення пишуться як у blueprints (JSON, інакше рядок). Зміни пайплайна чекають кінця тіку (`Scheduler.defer`); на паузі працюють лише системи з `always()` — консоль і `OneTick`.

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

## Редактор

`examples/editor/seed.tscn` — сцена-редактор деталей: у центрі одна деталь вкладки, камера навколо центру, праворуч інспектор сутності й дерево `res://`, консоль на Tab. Деталь — сирий меш (`.tres`) з матеріалами (`SpatialMaterial` або `ShaderMaterial` з готових файлів шейдерів), воксели її Area на сітці завширшки з пін і піни (клітинка + нормаль грані). Зберігає в `res://` blueprint деталі, колізію з вокселів (`.shape.tres`) і матеріали; піни, яких не можна торкнутися ззовні, під час збереження відкидаються. Запускати з проєкту на комп'ютері. Подробиці — [docs/REFERENCE.md](docs/REFERENCE.md#editor).

## Полігон

`examples/bench` поєднує всі системи під ступінчастим навантаженням (розминка, легка, середня, важка, спад) і звітує часом тіку за системами, кадрами, трафіком, пінгом і помилкою передбачення.
`bench.tscn` — меню для соло і входу на сервер; `host.tscn` — сервер, краще запускати серверною збіркою Godot 3.6.3 без вікна; його консоль (`--console=<порт>`, типово 19778) додає до `MT_NetConsole` команди `start`, `status`, `rate <гц>`, `shutdown [причина]`; `--debug-console` монтує `MT_Debug`.

## Документація

Устрій, граф модулів і повний довідник: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/PROJECT-GRAPH.md](docs/PROJECT-GRAPH.md), [docs/REFERENCE.md](docs/REFERENCE.md) (російською).

## Структура

```
source/        ядро (Scheduler, Functor, Cassette… і його components/, drivers/)
source/library/<модуль>/   базовий набір за модулями (time, measure, grid, editor, blueprint, journal, input, motion, life, pilot, render, grab, net, seats, console, netconsole), усередині: components/, adapters/, providers/, drivers/, actuators/
content/       дані й склади: blueprints/, settings/, cassettes/ (MT_Console, MT_Debug, MT_NetConsole, MT_ChaseCamera, MT_Editor), scenes/
examples/      стенди (stand_motion, dispenser, keyboard, look, grab, chase, editor, net, bench) і тести (examples/tests/seed.tscn)
```

## Плани

Полірування мережі (ціна надсилання, сплески на старті прогону, наздоганяння вводу) перед підключенням фреймворку в Overlive сабмодулем.

## Зміни

Див. [CHANGELOG.uk.md](CHANGELOG.uk.md).

## Ліцензія

[Mozilla Public License 2.0](LICENSE).
