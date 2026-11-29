# REFERENCE — справочник MT-godot363-ecs-toolchain

Для того, кто пишет зерно, кассету или систему, и для заморозки имён на шаге 8. По состоянию на v1.7.3 (имена заморожены); путь класса — `source/library/<модуль>/<роль>/<Класс>.gd` (ядро — `source/`, кассеты — `content/cassettes/`).
Устройство и причины — [ARCHITECTURE.md](ARCHITECTURE.md); модули и зависимости — [PROJECT-GRAPH.md](PROJECT-GRAPH.md). Разделы идут по модулям реестра снизу вверх.

Обозначения в таблицах систем: **needs** — подписка, **owns** — данные системы, **uses** — прочие таблицы; роль: P — provider, D — driver, A — actuator; ⏸ — работает на паузе (`always()`).

Содержание: [core](#core) · [time](#time) · [blueprint](#blueprint) · [journal](#journal) · [input](#input) · [motion](#motion) · [measure](#measure) · [console](#консоль) · [life](#life) · [render](#render) · [net](#net) · [pilot](#pilot) · [grab](#grab) · [seats](#seats) · [netconsole](#netconsole) · [examples](#examples)

## core

### Scheduler

| Член | Что делает |
|---|---|
| `Scheduler.new(root: Node = null)` | новый оркестратор; `root` кладётся в окружение как `Root` |
| `update(delta)` | тик: системы (с учётом паузы), `composer.flush()`, отложенные вызовы |
| `open(System, [компоненты]) -> Functor` | создать систему, выдать ей номер, записать данные, заполнить пустые компоненты окружения, привязать таблицы, подписать подходящие сущности, поставить в конец пайплайна на позицию семейства |
| `swap(System) -> Functor` | заменить систему того же семейства на месте; номер и подписчики сохраняются |
| `close(Семейство)` | убрать систему: отписать всех (`exit`), обнулить её данные, освободить номер |
| `include(Кассета)` / `exclude(Кассета)` | смонтировать один раз (с подсчётом ссылок) / снять позиции и дочерние кассеты |
| `find(Компонент)` | первое непустое значение этого компонента у систем пайплайна |
| `declare([имена])`, `intent(имя \| [имена])`, `mask([имена])` | номера намерений в порядке объявления; битовая маска; необъявленное имя — `push_error`, номер `-1` |
| `input(канал, намерение, значение)` | приёмник ввода: тройка в `Requests.inputs` |
| `defer(цель, метод, [аргументы])` | вызов после конца тика (после `flush`) |
| `paused`, `steps` | пауза; число тиков, которые пройдут на паузе |
| `family(System)` | семейство: родитель класса, или сам класс, если родитель `Functor` |
| `pipeline`, `composer`, `ambient`, `mounted`, `intents` | внутренности: пайплайн, композитор, окружение, записи кассет `{positions, children, references}`, таблица намерений |

### PerfScheduler

Наследник `Scheduler` с замером: время каждой системы и `flush` в микросекундах. `sample()` → `{ticks, births, deaths, systems: [{name, avg, p95, max}]}` и сброс окна.

### Прочие классы ядра

| Класс | Члены |
|---|---|
| `Pipeline` | `positions` (семейство → индекс), `systems`; `open`, `close`, `swap`, `update(delta, paused)` |
| `Composer` | `components`, `requests`; `flush`, `spawn([компоненты]) -> id`, `add(id, компонент)`, `remove(id, Компонент)`, `kill(id)`, `adopt(система)`, `fits`, `subscribe`, `unsubscribe` |
| `Components` | `tables` (Компонент → массив), `count`, `free`, `capacity` (1024, удваивается), `links`; `declare(Компонент)`, `table(Компонент)`, `spawn`, `release` |
| `Functor` | `id`, `subscribers`, `tables`, `requests`; переопределяемые `needs`, `owns`, `uses`, `always`, `update(delta)`, `enter(id)`, `exit(id)` |
| `Requests` | `spawning` (`[[компоненты]]`), `appearing` (`[[id, компонент]]`), `dying` (`[id]`), `inputs` (`[[канал, намерение, значение]]`) |
| `Link` | база компонента-ссылки; `kill(цель)` снимает такие компоненты у всех, кто на неё ссылается |
| `Cassette` | `pipeline(deck)` (по умолчанию зовёт блоки по порядку), `providers(deck)`, `drivers(deck)`, `actuators(deck)` |

### Компоненты и системы

| Компонент | value | Смысл |
|---|---|---|
| `Root` | `Node` | узел, куда добавляются экземпляры сцен; заполняется из окружения |
| `Transient` | `bool` | одноразовая сущность (событие) |
| `Proxy` | `Spatial` | узел сущности |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Transience` / `OneTick` | D ⏸ | `Transient` | — | — | убивает подписчиков в следующем тике после рождения |

## time

| Компонент | value | Смысл |
|---|---|---|
| `Interval` | `float` | период, с |
| `Countdown` | `float` | до следующего срабатывания, с |

## blueprint

| Класс | Что делает |
|---|---|
| `Blueprint` | ресурс со списком носителей; при обходе (`for c in blueprint`) массивы и словари копируются |
| `BlueprintLoader` | загрузчик `*.blueprint` (JSON: имя класса → значение); статическая `decode(Компонент, raw)` по типу `value`: `Vector3` из `[x, y, z]`, `int`, `float`, `bool`, ресурс по пути, прочее как есть |
| `BlueprintSaver` | обратная запись; `Vector3` → массив, ресурс → путь |

| Компонент | value | Смысл |
|---|---|---|
| `Template` | `Array` компонентов | шаблон сущности; `Template.instance(компоненты)` даёт копию со свежими массивами и словарями |

## journal

| Компонент | value | Смысл |
|---|---|---|
| `Note` | `[уровень, текст]` | заметка; уровни `Note.INFO`, `WARN`, `ERROR`; `Journal.entry(уровень, текст)` даёт `[Note, Transient]` |
| `Journal` | `[[мс, уровень, текст]]` | последние 256 записей |
| `JournalFile` | `String` | путь файла журнала |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Transcription` / `FileJournal` | A | `Note` | `Journal`, `JournalFile` | — | запись в кольцо и строкой в файл (`мс УРОВЕНЬ текст`) |
| `Echo` / `PrintNotes` | A | `Note` | — | — | печать в терминал (`мс текст`) |

## input

### IntentInputs (адаптер)

`IntentInputs.new(приёмник | [приёмники], намерения: {имя: номер}, defaults: Blueprint, overrides: путь, channel = 0)`

| Член | Что делает |
|---|---|
| `capture(event)` | из `_input` зерна: клавиши и кнопки мыши → `true/false`, движение мыши → `Vector2`, касания по зонам |
| `push(intent, value)` | отправить всем приёмникам `input(channel, intent, value)` |
| `screen` | размер видимой области для зон (задаёт зерно) |
| `TOUCH_MOUSE` | `-1`: устройство эмулированной мыши; вне зоны `point` пропускается |

Привязки — `Bindings` из blueprint, пользовательский слой поверх по пути `overrides`. Клавиши — по `OS.find_scancode_from_string`, мышь — `Mouse_L`, `Mouse_R`, `Mouse_M`, `Wheel_Up`, `Wheel_Down`, `Motion`. Зоны (`Zones`): `{kind, rect: [x0, y0, x1, y1] в долях экрана, intents}`; виды — `button` (нажатие на время касания), `stick` (4 намерения по отклонению, мёртвая зона 0.3, радиус 0.1 короткой стороны), `drag` (смещение как ось), `point` (только пропуск эмулированной мыши).

### Компоненты

| Компонент | value | Смысл |
|---|---|---|
| `Controlled` | `int` | канал ввода сущности (на сервере — номер пира) |
| `Held`, `Pressed`, `Released` | `int` | биты намерений: удерживается / нажато в этом тике / отпущено в этом тике |
| `Axes` | `Dictionary` | намерение → значение оси за тик (сумма) |
| `Trigger` | `int` | номер намерения, которым пользуется система |
| `Bindings` | `Dictionary` | имя намерения → список клавиш |
| `Zones` | `Array` | зоны касания |
| `Durations` | `Dictionary` | намерение → секунд удержания |
| `Clicked`, `Sustained` | `int` | биты: короткий клик в этом тике / удержание дольше порога |
| `Mask` | `int` | биты намерений, которые различает `Resolver` |
| `Threshold` | `float` | порог удержания, с |
| `Direction` | `Vector3` | направление из намерений (−1…1 по осям) |
| `Directions` | `Array` | 6 номеров: right, left, up, down, forward, back |
| `Intents` | `Array` | номера намерений, которыми пользуется система (у `ScrollStep`: ближе, дальше) |
| `Increments` | `int` | шагов за тик: +1, −1 или 0 |

### Системы

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Intention` / `Latch` | P | `Controlled`, `Held`, `Pressed`, `Released`, `Axes` | — | — | раскладывает `Requests.inputs` по каналу; отпускание в тике нажатия переносит на следующий тик |
| `Resolution` / `Resolver` | D | `Held`, `Released`, `Durations`, `Clicked`, `Sustained` | `Mask`, `Threshold` | — | клик против удержания по порогу |
| `Conversion` / `DirectionFromIntents` | D | `Held`, `Direction` | `Directions` | — | биты → `Direction` |
| `Increment` / `ScrollStep` | D | `Pressed`, `Increments` | `Intents` | — | нажатие второго намерения → +1, первого → −1 (колесо мыши, кнопки зума) |

## motion

| Компонент | value | Смысл |
|---|---|---|
| `Position` | `Vector3` | положение |
| `Velocity` | `Vector3` | скорость, м/с |
| `Orientation` | `Vector3` | углы Эйлера, рад |
| `Speed` | `float` | модуль скорости, м/с |
| `Sensitivity` | `float` | рад на единицу оси |
| `PitchLimits` | `Vector2` | пределы наклона, градусы |
| `Orbit` | `Vector3` | центр орбиты |
| `Target` | `int` (ссылка) | сущность, за которой следовать |
| `Offset` | `Vector3` | смещение от цели; у `RaycastClamp` — отступ от препятствия в осях луча (x вправо, y вверх, z к цели) |
| `Distance` | `float` | длина рычага: `OrbitLever` берёт направление из `Offset`, длину — отсюда |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Thrust` / `DirectThrust` | D | `Direction`, `Speed`, `Velocity` | — | `Orientation` | скорость = направление·скорость в мировых осях |
| `Thrust` / `LocalThrust` | D | то же | — | `Orientation` | то же в осях сущности по горизонтали |
| `Movement` / `LinearMovement` | D | `Position`, `Velocity` | — | — | `Position += Velocity·dt` |
| `Look` / `RelativeEuler` | D | `Axes`, `Orientation` | `Trigger`, `Sensitivity`, `PitchLimits` | — | поворот по оси `Trigger`, наклон в пределах |
| `Revolution` / `CircleOrbit` | D | `Orbit`, `Speed`, `Position`, `Orientation` | — | — | движение по кругу вокруг центра лицом к нему |
| `Attachment` / `AnchorFollow` | D | `Position`, `Target`, `Offset` | — | `Orientation`, `Distance` | положение = цель + смещение |
| `Attachment` / `OrbitLever` | D | то же | — | `Orientation`, `Distance` | положение = цель + смещение в осях цели (длина — `Distance`, если есть), поворот = поворот цели |
| `Occlusion` / `RaycastClamp` | D | `Position`, `Target` | `Offset` | `Proxy` | луч от цели к себе в мире физики узла цели (тело цели исключено); при ударе — точка удара + отступ |

## measure

| Компонент | value | Смысл |
|---|---|---|
| `Bounds` | `Vector2` | пределы значения: мин, макс |
| `Step` | `float` | шаг кривой |
| `Subject` | `GDScript` | компонент-скаляр, который двигает система |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Gradation` / `LinearStep` | D | `Increments`, `Bounds`, компонент из `Subject` | `Step`, `Subject` | — | `v + n·step` |
| `Gradation` / `NormalStep` | D | то же | то же | — | `v + n·step·(макс − мин)`: шаг — доля диапазона |
| `Gradation` / `ExponentialStep` | D | то же | то же | — | `v·e^(n·step)`: равные отношения, мельче у минимума |
| `Gradation` / `LogarithmicStep` | D | то же | то же | — | `макс − (макс − v)·e^(−n·step)`: мельче у максимума |

Результат всегда в пределах `Bounds`; при `Increments` = 0 значение не трогается. `advance(v, шаги, пределы)` — кривая реализации, её можно звать и без пайплайна.

## Консоль

Модуль `console`.

### ConsolePort (адаптер)

`ConsolePort.new(wire: Array, port: int, address = "127.0.0.1")`; `pump()` каждый тик до `update`; `close()`. Клиенту при входе — `connected as N, type help`. Подключение: `nc 127.0.0.1 19778` (`rlwrap nc …` — история и стрелки).

### Компоненты

| Компонент | value | Смысл |
|---|---|---|
| `ConsoleWire` | `[INBOX, OUTBOX, CLIENTS, LOGS]` | провод: входящие `[клиент, строка]`, исходящие `[клиент \| EVERYONE, текст \| null]`, подключённые, клиенты журнала → уровень |
| `Command` | `[клиент, имя, [слова], строка]` | событие команды |
| `Usage` | `[[имя, синтаксис, описание]]` | команды обработчика |
| `Deck` | `WeakRef` на `Scheduler` | доступ обработчика к оркестратору |

Статические функции `ConsoleWire`: `fill`, `reply(wire, клиент, текст)`, `handles(usage, имя)`, `after(слова, с)`, `text(слова, с)`, `resolve(имя \| res://путь) -> GDScript`, `title(скрипт) -> имя`, `decode(Компонент, текст)` (JSON, иначе строка, затем `BlueprintLoader.decode`), `values(["Компонент=значение"])`.

### Системы

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Interpretation` / `ConsoleCommands` | P ⏸ | — | `ConsoleWire` | — | строки → `[Command, Transient]` |
| `ConsoleSession` | D | `Command` | `ConsoleWire`, `Usage` | `Journal` | `help`, `who`, `quit`, `log`, `tail` |
| `ConsolePipeline` | D | `Command` | `ConsoleWire`, `Usage`, `Deck` | — | `systems`, `cassettes`, `count`, `query`, `inspect`, `find` |
| `ConsoleDebug` | D | `Command` | `ConsoleWire`, `Usage`, `Deck` | — | команды отладки |
| `ConsoleLog` | A | `Note` | `ConsoleWire` | — | заметки клиентам из `LOGS` от их уровня |

Обработчики отвечают в `enter`, который зовёт `flush`; `flush` идёт и на паузе, а `ConsoleCommands` помечен ⏸ — поэтому консоль отвечает на паузе.

### Кассеты

Декларации лежат в `content/cassettes/` (модуль `cassettes`).

| Кассета | Открывает |
|---|---|
| `Console` | `ConsoleCommands`, `ConsoleSession`, `ConsolePipeline`, `ConsoleLog` и свой `ConsoleWire` |
| `Debug` | `Console` и `ConsoleDebug` |
| `NetConsole` | `Console` и `ConsoleNet` |
| `ChaseCamera` | `ScrollStep` (намерения `closer`, `farther`), `ExponentialStep` (шаг 0.15, `Subject` = `Distance`), `OrbitLever`, `RaycastClamp` (отступ `(0, 0.2, 0.3)`) — блок `drivers`; ставить после ввода и движения цели, до записи в узлы |

### Команды

| Команда | Кассета | Что делает |
|---|---|---|
| `help [команда]` | Console | список синтаксисов или описание одной |
| `who` | Console | подключённые клиенты и свой номер |
| `quit` | Console | закрыть эту консоль |
| `log on [0\|1\|2]`, `log off` | Console | поток журнала сюда от уровня |
| `tail [n]` | Console | последние n записей журнала (20) |
| `systems` | Console | пайплайн: позиция, семейство, система, кассета, подписчиков |
| `cassettes` | Console | смонтированные кассеты: ссылок, систем |
| `count` | Console | живых сущностей (системы тоже сущности) |
| `query <Компонент…>` | Console | сущности со всеми компонентами (до 50 номеров) |
| `inspect <id>` | Console | все компоненты сущности |
| `find <Компонент>` | Console | значение, которое держит система |
| `include <Кассета>`, `exclude <Кассета>` | Debug | смонтировать / снять после тика |
| `open <Система> [Компонент=значение…]` | Debug | открыть систему после тика |
| `close <Семейство>`, `swap <Система>` | Debug | убрать / заменить после тика |
| `param <Семейство> <Компонент> <значение>` | Debug | данные системы, с проверкой типа |
| `pause`, `resume`, `step [n]` | Debug | пауза, продолжить, n тиков на паузе |
| `get <id> <Компонент>` | Debug | значение компонента |
| `set <id> <Компонент> <значение>` | Debug | изменить существующий, с проверкой типа |
| `add <id> <Компонент> <значение>` | Debug | добавить компонент (подписка в этом тике) |
| `remove <id> <Компонент>` | Debug | убрать компонент после тика |
| `spawn <путь.blueprint> [Компонент=значение…]` | Debug | создать сущность |
| `kill <id>` | Debug | убить сущность |

Класс в командах — имя `class_name` или путь `res://…gd`; значение — JSON (`[1, 2, 3]`, `4.5`, `true`, `"текст"`) или голый текст.

## life

| Компонент | value | Смысл |
|---|---|---|
| `Lifetime` | `float` | сколько ещё жить, с |
| `Reload` | `float` | до готовности оружия, с |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Decay` / `Expiry` | D | `Lifetime` | — | — | убивает по истечении |
| `Emission` / `Periodic` | D | — | `Interval`, `Countdown`, `Template` | — | сущность из шаблона раз в период |
| `Launch` / `HeldLauncher` | D | `Held`, `Position`, `Orientation`, `Reload` | `Trigger`, `Interval`, `Template`, `Speed` | — | пока удержано `Trigger` и перезарядка прошла — снаряд из шаблона вперёд со скоростью |

## render

| Компонент | value | Смысл |
|---|---|---|
| `Scene` | `PackedScene` | из чего создать узел |
| `Pose` | `Transform` | поза (для тел физики) |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Perception` / `PoseReader` | P | `Proxy`, `Pose` | — | — | поза узла → `Pose`; на входе ставит узел в `Pose` |
| `Embodiment` / `Instancer` | A | `Scene` | `Root` | `Proxy` | экземпляр сцены под `Root` → `Proxy`; на выходе `queue_free` |
| `Placement` / `PoseWriter` | A | `Pose`, `Proxy` | — | — | `Pose` → узел |
| `Displacement` / `DirectTranslator` | A | `Position`, `Proxy` | — | — | `Position` → `translation` |
| `Rotation` / `DirectRotator` | A | `Orientation`, `Proxy` | — | — | `Orientation` → `rotation` |

## net

### Провод и протокол

`NetWire.value` = `[INBOX, OUTBOX, CLOCK, EVENTS, ACKS]`: входящие пачки сообщений, исходящие пакеты `[цель, надёжно, [сообщения]]`, номер `SEQ` гостя, события `[вид, пир, данные]`, подтверждения пир → `SEQ`. `HOST = 1`, `EVERYONE = 0`. Статические: `fill`, `message(wire, цель, данные)`, `close(wire, цель, причина)`.

| Сообщение | Поля | Кто шлёт |
|---|---|---|
| `TICKET` | `[TICKET, билет]` | гость, первым |
| `JOIN` | `[JOIN, пир]` во INBOX хоста | `NetHost` после билета (рассылка мира) |
| `APPEAR` | `[APPEAR, net, [[слот, значение]], тик]` | `NetSnapshotSend`, надёжно |
| `STATE` | `[STATE, net, [[слот, значение]], тик]` | `NetSnapshotSend`, ненадёжно, по 8 |
| `VANISH` | `[VANISH, net]` | `NetSnapshotSend`, надёжно |
| `TICK` | `[TICK, тик]` | `NetSnapshotSend`, каждый тик |
| `SEQ`, `INPUT` | `[SEQ, n]`, `[INPUT, намерение, значение]` | гость, пачкой за тик |
| `PING`, `PONG` | `[PING, мкс]` | гость раз в секунду, хост отвечает |
| `MESSAGE` | `[MESSAGE, данные]` | обе стороны: данные проекта |
| `CLOSE` | `[CLOSE, причина]` | хост: закрыть гостя |
| `LEAVE` | `[LEAVE, пир, причина]` в EVENTS | адаптеры: пир ушёл |

Слот — индекс компонента в `NetFields`; значение ссылки (`Link`) идёт как `net`-номер цели.

### Адаптеры

| Адаптер | Члены |
|---|---|
| `NetLink.new(peer, end)` | `pump()` — опрос пира, входящее в `end.received`, `end.commit()`, отправка OUTBOX; `sample()` — байты и пакеты за окно |
| `NetHost.new(приёмник, wire, ticket)` | `joined`, `left`, `received`, `step()` (одна группа ввода за тик на пира), `send(пир, данные)`, `close(причина)`, `targets`; сигнал `refused(peer)`; `players`, `acks` |
| `NetGuest.new(wire, билет)` | `input` (приёмник для `IntentInputs`), `send(данные)`, `commit()` (SEQ-пачка, пинг, проверка тишины), `silence()`, `limit` (3000 мс), `rtts`; сигналы `refused`, `departed(peer, reason)` — один раз, причины `""`, `silent`, текст `CLOSE` |
| `NetTicket` | `verify(билет) -> игрок`: пустой → `guest` |
| `HMACTicket.new(секрет, матч)` | `<base64 JSON>.<base64 HMAC-SHA256>`, JSON `{"v":1,"match","player","exp"}` |

### Компоненты

| Компонент | value | Смысл |
|---|---|---|
| `NetWire` | `Array` | провод |
| `NetId` | `int` | сетевой номер; метка «реплицировать» |
| `NetFields` | `Array` классов | что реплицируется и в каком слоте |
| `NetIssued` | `int` | следующий сетевой номер |
| `NetIndex` | `Dictionary` | net → сущность (клиент) |
| `NetClock` | `[тик хоста, тик показа]` | часы клиента |
| `NetDelay` | `int` | отставание показа, тиков (2) |
| `NetHistory` | `Dictionary` | слот → `[[тик, значение(, true)]]` до 16 |
| `NetTrail` | `Dictionary` | SEQ → `[положение, ориентация]`; `-1` → последний сверенный тик |
| `Acked` | `int` | последний применённый SEQ |
| `Predicted` | `bool` | своя предсказываемая сущность |
| `Corrections` | `Array` | длины сдвигов сверки (для замера) |
| `NetJoined` | `[пир, игрок]` | событие входа |
| `NetLeft` | `[пир, причина]` | событие выхода |
| `NetMessage` | `[пир, данные]` | событие сообщения |

### Системы

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `NetReception` / `NetSnapshotReceive` | P | `NetId` | `NetWire`, `NetIndex`, `NetFields`, `NetClock` | поля + `NetHistory` | снимки → копии и история; ссылки на ещё не пришедших — на следующий тик |
| `NetDispatch` / `NetTransientEvents` | P | — | `NetWire` | — | EVENTS → `NetJoined`/`NetLeft`/`NetMessage` + `Transient` |
| `Acknowledgement` / `NetAcks` | D | `Controlled`, `Acked` | `NetWire` | — | ACKS → `Acked` по каналу |
| `Interpolation` / `NetInterpolate` | D | `NetHistory` | `NetClock`, `NetDelay`, `NetFields` | поля + `Predicted` | показ на `NetDelay` позади; после последнего снимка — одно значение и передача движению |
| `Reconciliation` / `NetReconcile` | D | `Predicted`, `NetHistory`, `NetTrail`, `Position` | `NetWire`, `NetFields`, `Corrections` | `Acked`, `Orientation` | сверка своей сущности на подтверждённом SEQ |
| `NetTransmission` / `NetSnapshotSend` | A | `NetId` | `NetWire`, `NetIssued`, `NetFields` | поля | APPEAR/STATE/VANISH/TICK; новому пиру — весь мир |

Константы `NetSnapshotSend`: `CHUNK` 8, `REFRESH` 60, `EPSILON` 0.01. Статические `NetInterpolate`: `smooth(значение)`, `at(записи, момент)`, `reckon(положения, скорости, момент, шаг)`, `blend(a, b, вес)`.

## pilot

| Компонент | value | Смысл |
|---|---|---|
| `Moves` | `Array` | четыре номера намерений: основной ход, два поворота, дополнительное |
| `Rng` | `RandomNumberGenerator` | случайность пилота (семя задаёт кассета) |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Autopilot` / `WanderPilot` | D | `Controlled`, `Held`, `Countdown` | `Moves`, `Interval`, `Rng` | — | раз в 0.5–1.5 интервала отпускает удержанные ходы и жмёт случайный набор (ход 70 %, поворот 50 %, дополнительное 30 %) через `Requests.inputs` |

## grab

| Компонент | value | Смысл |
|---|---|---|
| `Eye` | `bool` | камера, из которой берут луч |
| `Grabber` | `int` (ссылка) | кто держит (камера) |
| `Grabbed` | `int` (ссылка) | что держит (тело) |
| `Grip` | `Vector3` | точка хвата в осях тела |
| `Reach` | `float` | дальность хвата |
| `Strength` | `float` | жёсткость пружины на единицу массы |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Capture` / `RaycastPicker` | P | `Pressed`, `Released`, `Proxy`, `Eye` | `Trigger` | `Grabber` | луч из камеры по `Trigger`: попадание в `RigidBody` → сущность хвата; отпускание — убить хват |
| `Aim` / `CursorAnchor` | P | `Grabber`, `Reach`, `Position` | — | `Proxy` | точка под курсором на дальности → `Position` хвата |
| `Traction` / `SpringFollow` | A | `Grabbed`, `Grip`, `Position` | `Strength` | `Proxy` | критически демпфированная пружина силой |
| `Traction` / `ImpulseSpringFollow` | A | то же | `Strength` | `Proxy` | то же импульсом |

## seats

| Компонент | value | Смысл |
|---|---|---|
| `Seats` | `Dictionary` | пир → аватар |
| `Player` | `String` | игрок по билету |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Embarkation` / `TemplateSeat` | D | `NetJoined` | `Template` | — | на входе — аватар из шаблона с `Controlled` и `Player` |
| `Tally` / `ControlledTally` | D | `Controlled`, `Player` | `Seats` | — | ведёт `Seats` (боты без `Player` не попадают) |
| `Disembarkation` / `NetDisembark` | D | `NetLeft` | `Seats` | — | на выходе убивает аватар |

## netconsole

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `ConsoleNet` | D | `Command` | `ConsoleWire`, `Usage`, `NetWire`, `Seats` | `Player` | `peers`, `kick <пир> [причина]` (CLOSE пиру), `say <текст>` (MESSAGE `{"say": текст}` всем) |

Кассета `NetConsole` (`content/cassettes/`) = `Console` + `ConsoleNet`; `NetWire` и `Seats` берёт из уже открытых систем (`deck.find`), поэтому включается после сети и мест.

## examples

| Путь | Что это |
|---|---|
| `examples/common/Controls.gd` | кассета: `declare` одиннадцати намерений (forward, back, left, right, fire, aim, look, up, down, closer, farther) |
| `examples/common/Walk.gd` | кассета: `DirectionFromIntents`, `DirectThrust`, `LinearMovement` |
| `examples/stand_motion` | движение без ввода |
| `examples/dispenser` | образец зерна с кассетой внутри: периодический выпуск, время жизни |
| `examples/keyboard`, `look`, `grab` | ввод с клавиатуры, обзор мышью, захват тел |
| `examples/chase` | камера от третьего лица: `ChaseCamera` над ходьбой, стены для упора луча, колесо меняет дистанцию |
| `examples/net` | сеть на двух окнах: места, предсказание, интерполяция |
| `examples/bench` | полигон: `bench.tscn` меню, `solo.tscn`, `host.tscn`, `guest.tscn`; кассеты и системы в `Polygon.gd`, замер в `Perf.gd`, журнал в `Overlay.gd` |
| `examples/tests` | `seed.tscn` запускает наборы: Scheduler, IntentInputs, Latch, Resolver, Direction, Thrust, Look, Replication, Journal, Pilot, Orbit, Console, Chase |

### Полигон: хост

Аргументы `host.tscn`: `--rate=<гц>` (60), `--autostart=<с>` (старт через N секунд после первого гостя), `--duration=<с>` (shutdown через N секунд прогона), `--console=<порт>` (19778), `--debug-console` (смонтировать `Debug`). Порт игры 19777.

Команды хоста сверх `NetConsole` (система `BenchCommands`): `start`, `status`, `rate <гц>` (только до старта, сообщает гостям), `shutdown [причина]` (CLOSE всем и выход через 0.5 с).
