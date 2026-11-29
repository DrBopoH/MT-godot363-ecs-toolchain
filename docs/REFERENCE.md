# REFERENCE — справочник MT-godot363-ecs-toolchain

Для того, кто пишет зерно, кассету или систему, и для заморозки имён на шаге 8. По состоянию на v1.7.18 (Build 7) (имена заморожены); путь класса — `source/library/<модуль>/<роль>/<Класс>.gd` (ядро — `source/`, кассеты — `content/cassettes/`).
Устройство и причины — [ARCHITECTURE.md](ARCHITECTURE.md); модули и зависимости — [PROJECT-GRAPH.md](PROJECT-GRAPH.md). Разделы идут по модулям реестра снизу вверх.

Обозначения в таблицах систем: **needs** — подписка, **owns** — данные системы, **uses** — прочие таблицы; роль: P — provider, D — driver, A — actuator; ⏸ — работает на паузе (`always()`).

Содержание: [core](#core) · [time](#time) · [blueprint](#blueprint) · [journal](#journal) · [input](#input) · [motion](#motion) · [measure](#measure) · [grid](#grid) · [editor](#editor) · [console](#консоль) · [life](#life) · [render](#render) · [net](#net) · [pilot](#pilot) · [grab](#grab) · [seats](#seats) · [netconsole](#netconsole) · [examples](#examples)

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
| `Composer` | `components`, `requests`; `flush`, `spawn([компоненты]) -> id`, `add(id, компонент)`, `remove(id, Компонент)`, `kill(id)`, `bury({id: true})` (смерть пачкой: ссылки снимаются одним проходом), `adopt(система)`, `fits`, `subscribe`, `unsubscribe` |
| `Components` | `tables` (Компонент → массив), `count`, `free`, `capacity` (1024, удваивается), `links`; `declare(Компонент)`, `table(Компонент)`, `spawn`, `release` |
| `Functor` | `id`, `subscribers`, `tables`, `requests`; переопределяемые `needs`, `owns`, `uses`, `always`, `update(delta)`, `enter(id)`, `exit(id)` |
| `Requests` | `spawning` (`[[компоненты]]`), `appearing` (`[[id, компонент]]`), `removing` (`[[id, Компонент]]`), `dying` (`[id]`), `inputs` (`[[канал, намерение, значение]]`) |
| `Link` | база компонента-ссылки; `kill(цель)` снимает такие компоненты у всех, кто на неё ссылается |
| `Cassette` | `pipeline(deck)` (по умолчанию зовёт блоки по порядку), `providers(deck)`, `drivers(deck)`, `actuators(deck)` |

### Компоненты и системы

| Компонент | value | Смысл |
|---|---|---|
| `Root` | `Node` | узел, куда добавляются экземпляры сцен; заполняется из окружения |
| `Transient` | `bool` | одноразовая сущность (событие) |
| `Proxy` | `Spatial` | узел сущности |
| `Origin` | `int` (ссылка) | кто породил сущность (стрелок у снаряда); при смерти источника снимается |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `Transience` / `OneTick` | D ⏸ | `Transient` | — | — | убивает подписчиков в следующем тике после рождения |

## time

| Компонент | value | Смысл |
|---|---|---|
| `MT_Interval` | `float` | период, с |
| `MT_Countdown` | `float` | до следующего срабатывания, с |

## blueprint

| Класс | Что делает |
|---|---|
| `MT_Blueprint` | ресурс со списком носителей; при обходе (`for c in blueprint`) массивы и словари копируются |
| `MT_BlueprintLoader` | загрузчик `*.blueprint` (JSON: имя класса → значение); статическая `decode(Компонент, raw)` по типу `value`: `Vector3` из `[x, y, z]`, `int`, `float`, `bool`, ресурс по пути, прочее как есть |
| `MT_BlueprintSaver` | обратная запись; `Vector3` → массив, ресурс → путь |

| Компонент | value | Смысл |
|---|---|---|
| `MT_Template` | `Array` компонентов | шаблон сущности; `MT_Template.instance(компоненты)` даёт копию со свежими массивами и словарями |

## journal

| Компонент | value | Смысл |
|---|---|---|
| `MT_Note` | `[уровень, текст]` | заметка; уровни `MT_Note.INFO`, `WARN`, `ERROR`; `MT_Journal.entry(уровень, текст)` даёт `[MT_Note, Transient]` |
| `MT_Journal` | `[[мс, уровень, текст]]` | последние 256 записей |
| `MT_JournalFile` | `String` | путь файла журнала |
| `MT_Capacity` | `int` | сколько записей держать (у `MT_FileJournal`; без него 256) |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Transcription` / `MT_FileJournal` | A | `MT_Note` | `MT_Journal`, `MT_JournalFile` | — | запись в кольцо и строкой в файл (`мс УРОВЕНЬ текст`) |
| `MT_Echo` / `MT_PrintNotes` | A | `MT_Note` | — | — | печать в терминал (`мс текст`) |

## input

### IntentInputs (адаптер)

`MT_IntentInputs.new(приёмник | [приёмники], намерения: {имя: номер}, defaults: MT_Blueprint, overrides: путь, channel = 0)`

| Член | Что делает |
|---|---|
| `capture(event)` | из `_input` зерна: клавиши и кнопки мыши → `true/false`, движение мыши → `Vector2`, касания по зонам |
| `push(intent, value)` | отправить всем приёмникам `input(channel, intent, value)` |
| `screen` | размер видимой области для зон (задаёт зерно) |
| `TOUCH_MOUSE` | `-1`: устройство эмулированной мыши; вне зоны `point` пропускается |
| `chord(имя)` | код клавиши с модификаторами: `"Control+Z"`, `"Shift+Control+Z"`, `"Alt+1"`; отпускание клавиши отпускает все её сочетания |

Привязки — `MT_Bindings` из blueprint, пользовательский слой поверх по пути `overrides`. Клавиши — по `OS.find_scancode_from_string`, мышь — `Mouse_L`, `Mouse_R`, `Mouse_M`, `Wheel_Up`, `Wheel_Down`, `Motion`. Зоны (`MT_Zones`): `{kind, rect: [x0, y0, x1, y1] в долях экрана, intents}`; виды — `button` (нажатие на время касания), `stick` (4 намерения по отклонению, мёртвая зона 0.3, радиус 0.1 короткой стороны), `drag` (смещение как ось), `point` (только пропуск эмулированной мыши).

### Компоненты

| Компонент | value | Смысл |
|---|---|---|
| `MT_Controlled` | `int` | канал ввода сущности (на сервере — номер пира) |
| `MT_Held`, `MT_Pressed`, `MT_Released` | `int` | биты намерений: удерживается / нажато в этом тике / отпущено в этом тике |
| `MT_Axes` | `Dictionary` | намерение → значение оси за тик (сумма) |
| `MT_Trigger` | `int` | номер намерения, которым пользуется система |
| `MT_Bindings` | `Dictionary` | имя намерения → список клавиш |
| `MT_Zones` | `Array` | зоны касания |
| `MT_Durations` | `Dictionary` | намерение → секунд удержания |
| `MT_Clicked`, `MT_Sustained` | `int` | биты: короткий клик в этом тике / удержание дольше порога |
| `MT_Mask` | `int` | биты намерений, которые различает `MT_Resolver` |
| `MT_Threshold` | `float` | порог удержания, с |
| `MT_Direction` | `Vector3` | направление из намерений (−1…1 по осям) |
| `MT_Directions` | `Array` | 6 номеров: right, left, up, down, forward, back |
| `MT_Intents` | `Array` | номера намерений, которыми пользуется система (у `MT_ScrollStep`: ближе, дальше) |
| `MT_Increments` | `int` | шагов за тик: +1, −1 или 0 |

### Системы

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Intention` / `MT_Latch` | P | `MT_Controlled`, `MT_Held`, `MT_Pressed`, `MT_Released`, `MT_Axes` | — | — | раскладывает `Requests.inputs` по каналу; отпускание в тике нажатия переносит на следующий тик |
| `MT_Resolution` / `MT_Resolver` | D | `MT_Held`, `MT_Released`, `MT_Durations`, `MT_Clicked`, `MT_Sustained` | `MT_Mask`, `MT_Threshold` | — | клик против удержания по порогу |
| `MT_Conversion` / `MT_DirectionFromIntents` | D | `MT_Held`, `MT_Direction` | `MT_Directions` | — | биты → `MT_Direction` |
| `MT_Increment` / `MT_ScrollStep` | D | `MT_Pressed`, `MT_Increments` | `MT_Intents` | — | нажатие второго намерения → +1, первого → −1 (колесо мыши, кнопки зума) |

## motion

| Компонент | value | Смысл |
|---|---|---|
| `MT_Position` | `Vector3` | положение |
| `MT_Velocity` | `Vector3` | скорость, м/с |
| `MT_Orientation` | `Vector3` | углы Эйлера, рад |
| `MT_Speed` | `float` | модуль скорости, м/с |
| `MT_Sensitivity` | `float` | рад на единицу оси |
| `MT_PitchLimits` | `Vector2` | пределы наклона, градусы |
| `MT_Orbit` | `Vector3` | центр орбиты |
| `MT_Target` | `int` (ссылка) | сущность, за которой следовать |
| `MT_Offset` | `Vector3` | смещение от цели; у `MT_RaycastClamp` — отступ от препятствия в осях луча (x вправо, y вверх, z к цели) |
| `MT_Distance` | `float` | длина рычага: `MT_OrbitLever` берёт направление из `MT_Offset`, длину — отсюда |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Thrust` / `MT_DirectThrust` | D | `MT_Direction`, `MT_Speed`, `MT_Velocity` | — | `MT_Orientation` | скорость = направление·скорость в мировых осях |
| `MT_Thrust` / `MT_LocalThrust` | D | то же | — | `MT_Orientation` | то же в осях сущности по горизонтали |
| `MT_Movement` / `MT_LinearMovement` | D | `MT_Position`, `MT_Velocity` | — | — | `MT_Position += MT_Velocity·dt` |
| `MT_Look` / `MT_RelativeEuler` | D | `MT_Axes`, `MT_Orientation` | `MT_Trigger`, `MT_Sensitivity`, `MT_PitchLimits`, `MT_Mask` (необязательно: намерения, которые должны быть зажаты) | `MT_Held` | поворот по оси `MT_Trigger`, наклон в пределах; с `MT_Mask` — только пока зажаты эти намерения |
| `MT_Revolution` / `MT_CircleOrbit` | D | `MT_Orbit`, `MT_Speed`, `MT_Position`, `MT_Orientation` | — | — | движение по кругу вокруг центра лицом к нему |
| `MT_Attachment` / `MT_AnchorFollow` | D | `MT_Position`, `MT_Target`, `MT_Offset` | — | `MT_Orientation`, `MT_Distance` | положение = цель + смещение |
| `MT_Attachment` / `MT_OrbitLever` | D | то же | — | `MT_Orientation`, `MT_Distance` | положение = цель + смещение в осях цели (длина — `MT_Distance`, если есть), поворот = поворот цели |
| `MT_Occlusion` / `MT_RaycastClamp` | D | `MT_Position`, `MT_Target` | `MT_Offset` | `Proxy` | луч от цели к себе в мире физики узла цели (тело цели исключено); при ударе — точка удара + отступ |

## measure

| Компонент | value | Смысл |
|---|---|---|
| `MT_Range` | `Vector2` | пределы значения: мин, макс |
| `MT_Step` | `float` | шаг кривой |
| `MT_Subject` | `GDScript` | компонент-скаляр, который двигает система |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Gradation` / `MT_LinearStep` | D | `MT_Increments`, `MT_Range`, компонент из `MT_Subject` | `MT_Step`, `MT_Subject` | — | `v + n·step` |
| `MT_Gradation` / `MT_NormalStep` | D | то же | то же | — | `v + n·step·(макс − мин)`: шаг — доля диапазона |
| `MT_Gradation` / `MT_ExponentialStep` | D | то же | то же | — | `v·e^(n·step)`: равные отношения, мельче у минимума |
| `MT_Gradation` / `MT_LogarithmicStep` | D | то же | то же | — | `макс − (макс − v)·e^(−n·step)`: мельче у максимума |

Результат всегда в пределах `MT_Range`; при `MT_Increments` = 0 значение не трогается. `advance(v, шаги, пределы)` — кривая реализации, её можно звать и без пайплайна.

## grid

| Компонент | value | Смысл |
|---|---|---|
| `MT_Cells` | `Array` | занятые клетки `[x, y, z]` в единицах сетки; шаг в метрах — параметр сетки (данные систем, у редактора `MT_Workbench.STEP` = 0.25), в blueprint детали не пишется |
| `MT_Palette` | `Array` | цвета `MT_VoxelMesh`: оболочка, рёбра, пины, заливка пинов (`Color` или `[r, g, b, a]`) |
| `MT_Symmetry` | `Vector3` | зеркало кисти: 1 по оси — ставить и снимать ещё и отражённую клетку/пин |
| `MT_Pins` | `Array` | рабочие пины `[[x, y, z], [nx, ny, nz]]`: клетка и нормаль грани, к которой клеится деталь |

Статические функции `MT_Cells`: `occupied(клетки)` — множество; `outside(множество)` — пустые клетки, достижимые снаружи (заливка в рамке); `faces` — грани, смотрящие наружу; `reachable(клетки, пины)` — только пины на гранях, к которым можно прикоснуться извне (внутренние и в замкнутых полостях отсеиваются); `cast(множество, начало, направление, шаг)` — луч по клеткам до первой занятой с нормалью входа, иначе пол `y = −шаг/2`; `mesh(клетки, шаг)` — `ArrayMesh` наружных граней; `shape(клетки, шаг)` — `ConcavePolygonShape` для Area.

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Tessellation` / `MT_VoxelMesh` | A | `MT_Cells`, `Proxy` | `MT_Distance` (отступ рамки пина, доля шага; 0.1), `MT_Step` (шаг отрисовки) | `MT_Pins` | дочерние «voxels» (полупрозрачный меш клеток), «edges» (рёбра граней), «pins» (зелёные стрелки нормалей и рамка на грани с отступом), «pads» (полупрозрачная заливка рамки); пересобирает, когда меняются клетки, пины, шаг или отступ |

## editor

| Компонент | value | Смысл |
|---|---|---|
| `MT_Focus` | `int` (ссылка) | деталь открытой вкладки (данные кисти и истории) |
| `MT_Tool` | `int` | что правит мышь: `MT_VoxelBrush.NONE`, `CELLS`, `PINS` (выбранная строка инспектора) |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Sculpture` / `MT_VoxelBrush` | P | `MT_Pressed`, `MT_Released`, `Proxy` | `MT_Intents` (add, remove), `MT_Step`, `MT_Symmetry`, `MT_Tool`, `MT_Focus` (деталь открытой вкладки) | `MT_Cells`, `MT_Pins` | луч из камеры через курсор. `CELLS`: нажатие запоминает клетку, отпускание заполняет (add) или очищает (remove) прямоугольник от неё до клетки под курсором — щелчок даёт одну клетку; убранная клетка снимает свои пины, поставленная — пин закрытой грани. `PINS`: add ставит пин на грань, remove снимает. С `MT_Symmetry` — зеркально. Функции `hit`, `target`, `fill`, `mark` работают и без мыши |

| `MT_History` / `MT_Snapshots` | D | `MT_Pressed` | `MT_Intents` (undo, redo, ещё redo), `MT_Focus`, `MT_Deck` | все таблицы через `MT_Deck` | снимок постоянных компонентов детали при каждом изменении (и перед сменой фокуса), отмена и возврат по намерениям; добавленные и убранные компоненты возвращаются заявками |

Адаптеры (интерфейс, проекты заменяют своими):

| Адаптер | Что делает |
|---|---|
| `MT_EditorView.new(deck, корень = "res://")` | весь интерфейс по умолчанию: верстак, вкладки, инспектор, дерево, консоль, подсказка; сам — приёмник ввода (`input`): намерения `console`, `tab1`…`tab9`; `pump()` до тика, `tick(delta)` после |
| `MT_Workbench.new(deck)` | вкладки: одна сущность-деталь на вкладку; узел вкладок — под `Root` deck; `create()`, `open(путь)`, `choose(путь)` (по типу: деталь, меш, кассета — вкладкой; материал и шейдер — сигнал `assigned`) (`.blueprint` или меш — деталь; кассета `.gd` — вкладка-песочница: свой `Scheduler` с узлом вкладки как `Root`, те же намерения, кассета включена, тик идёт, пока вкладка открыта), `tick(delta)` (тик песочницы), `step()` (шаг сетки из данных кисти), `nudge(сдвиг, поворот)` (посадка меша), `setting(Компонент, значение)` (данные систем редактора), `inner()`, `focus(i)`, `close(i)`, `save(путь)` — blueprint из постоянных компонентов (узлы не пишутся, пины перед записью фильтруются), `collision(путь)` — `ConcavePolygonShape` из клеток; сигнал `focused` |
| `MT_Inspector.new(верстак)` | строки `MT_Cells` и `MT_Pins` — переключатели: выбранная включает мышь для этого компонента, ни одной — мышь выключена; зеркало X/Y/Z, посадка меша кнопками (сдвиг на ¼ шага, поворот на 90°); компоненты детали строками (значение — JSON как в blueprint, тип проверяется; строки, которые сейчас не правятся, обновляются из мира 4 раза в секунду); у вкладки-кассеты — данные каждой её системы по заголовкам, добавить по списку компонентов, убрать; сохранить blueprint и коллизию (`<имя>.shape.tres`); материалы по поверхностям: загрузить, новый `SpatialMaterial`/`ShaderMaterial`, свойства и параметры шейдера строками с превью текстур, сохранить |
| `MT_ContentTree.new(корень)` | дерево папок и файлов (`blueprint`, `tres`, `material`, `shader`, текстуры, сцены, `gd` — кассеты); двойной щелчок — сигнал `chosen(путь)` |
| `MT_ConsoleView.new(wire)` | консоль в окне (клиент −1): история, ввод, стрелки — прошлые команды |

Сцена `examples/editor/seed.tscn`: 3D по центру, камера на рычаге вокруг центра (зажатое колесо — вращение, прокрутка — дистанция), вкладки сверху (щелчок или Alt+1…9, «+» — новая, × — закрыть), справа «Entity» (зеркало, посадка меша, компоненты, материалы) и «Content» (дерево `res://`), Tab — консоль слева (`MT_Debug`). Мышь правит только выбранную справа строку `MT_Cells` или `MT_Pins`: ЛКМ добавляет, ПКМ убирает, протяжка — прямоугольник. Ctrl+Z — отмена, Ctrl+Shift+Z или Ctrl+Y — возврат, Tab — консоль, Alt+1…9 — вкладка: всё это намерения в `content/settings/editor.blueprint`, переназначаются как любые привязки. Двойной щелчок в дереве: `.blueprint`, меш и кассета `.gd` открываются вкладкой, материал и шейдер — в выбранную поверхность. Привязки — `content/settings/editor.blueprint`.

## Консоль

Модуль `console`.

### ConsolePort (адаптер)

`MT_ConsolePort.new(wire: Array, port: int, address = "127.0.0.1")`; `pump()` каждый тик до `update`; `close()`. Клиенту при входе — `connected as N, type help`. Подключение: `nc 127.0.0.1 19778` (`rlwrap nc …` — история и стрелки).

### Компоненты

| Компонент | value | Смысл |
|---|---|---|
| `MT_ConsoleWire` | `[INBOX, OUTBOX, CLIENTS, LOGS]` | провод: входящие `[клиент, строка]`, исходящие `[клиент \| EVERYONE, текст \| null]`, подключённые, клиенты журнала → уровень |
| `MT_Command` | `[клиент, имя, [слова], строка]` | событие команды |
| `MT_Usage` | `[[имя, синтаксис, описание]]` | команды обработчика |
| `MT_Deck` | `WeakRef` на `Scheduler` | доступ обработчика к оркестратору |

Статические функции `MT_ConsoleWire`: `fill`, `reply(wire, клиент, текст)`, `handles(usage, имя)`, `after(слова, с)`, `text(слова, с)`, `resolve(имя \| res://путь) -> GDScript`, `title(скрипт) -> имя`, `decode(Компонент, текст)` (JSON, иначе строка, затем `MT_BlueprintLoader.decode`), `values(["Компонент=значение"])`.

### Системы

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Interpretation` / `MT_ConsoleCommands` | P ⏸ | — | `MT_ConsoleWire` | — | строки → `[MT_Command, Transient]` |
| `MT_ConsoleSession` | D | `MT_Command` | `MT_ConsoleWire`, `MT_Usage` | `MT_Journal` | `help`, `who`, `quit`, `log`, `tail` |
| `MT_ConsolePipeline` | D | `MT_Command` | `MT_ConsoleWire`, `MT_Usage`, `MT_Deck` | — | `systems`, `cassettes`, `count`, `query`, `inspect`, `find` |
| `MT_ConsoleDebug` | D | `MT_Command` | `MT_ConsoleWire`, `MT_Usage`, `MT_Deck` | — | команды отладки |
| `MT_ConsoleLog` | A | `MT_Note` | `MT_ConsoleWire` | — | заметки клиентам из `LOGS` от их уровня |

Обработчики отвечают в `enter`, который зовёт `flush`; `flush` идёт и на паузе, а `MT_ConsoleCommands` помечен ⏸ — поэтому консоль отвечает на паузе.

### Кассеты

Декларации лежат в `content/cassettes/` (модуль `cassettes`).

| Кассета | Открывает |
|---|---|
| `MT_Console` | `MT_ConsoleCommands`, `MT_ConsoleSession`, `MT_ConsolePipeline`, `MT_ConsoleLog` и свой `MT_ConsoleWire` |
| `MT_Debug` | `MT_Console` и `MT_ConsoleDebug` |
| `MT_NetConsole` | `MT_Console` и `MT_ConsoleNet` |
| `MT_Editor` | намерения редактора, якорь и камера (сцена `content/scenes/editor_camera.tscn`), `MT_Latch`, `MT_VoxelBrush`, обзор `orbit` при зажатом `grip`, `MT_ChaseCamera`, `MT_Instancer`, `MT_ChaseCamera`, `MT_VoxelMesh`, `MT_MeshSkin`, запись в узлы, `MT_Debug`, `OneTick` |
| `MT_ChaseCamera` | `MT_ScrollStep` (намерения `closer`, `farther`), `MT_ExponentialStep` (шаг 0.15, `MT_Subject` = `MT_Distance`), `MT_OrbitLever`, `MT_RaycastClamp` (отступ `(0, 0.2, 0.3)`) — блок `drivers`; ставить после ввода и движения цели, до записи в узлы |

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
| `MT_Lifetime` | `float` | сколько ещё жить, с |
| `MT_Reload` | `float` | до готовности оружия, с |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Decay` / `MT_Expiry` | D | `MT_Lifetime` | — | — | убивает по истечении |
| `MT_Emission` / `MT_Periodic` | D | — | `MT_Interval`, `MT_Countdown`, `MT_Template` | — | сущность из шаблона раз в период |
| `MT_Launch` / `MT_HeldLauncher` | D | `MT_Held`, `MT_Position`, `MT_Orientation`, `MT_Reload` | `MT_Trigger`, `MT_Interval`, `MT_Template`, `MT_Speed` | — | пока удержано `MT_Trigger` и перезарядка прошла — снаряд из шаблона вперёд со скоростью и `Origin` = стрелок |

## render

| Компонент | value | Смысл |
|---|---|---|
| `MT_Scene` | `PackedScene` | из чего создать узел |
| `MT_Pose` | `Transform` | поза (для тел физики) |
| `MT_Mesh` | `Mesh` | сырой меш детали (`.tres`) |
| `MT_Materials` | `Array` | пути материалов по поверхностям меша (`.material`/`.tres`, `SpatialMaterial` или `ShaderMaterial`) |
| `MT_Fitting` | `Array` | посадка меша относительно сетки: `[x, y, z, поворот x°, y°, z°, масштаб]` |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Perception` / `MT_PoseReader` | P | `Proxy`, `MT_Pose` | — | — | поза узла → `MT_Pose`; на входе ставит узел в `MT_Pose` |
| `MT_Embodiment` / `MT_Instancer` | A | `MT_Scene` | `Root` | `Proxy` | экземпляр сцены под `Root` → `Proxy`; на выходе `queue_free` |
| `MT_Placement` / `MT_PoseWriter` | A | `MT_Pose`, `Proxy` | — | — | `MT_Pose` → узел |
| `MT_Translation` / `MT_DirectTranslator` | A | `MT_Position`, `Proxy` | — | — | `MT_Position` → `translation` |
| `MT_Rotation` / `MT_DirectRotator` | A | `MT_Orientation`, `Proxy` | — | — | `MT_Orientation` → `rotation` |
| `MT_Skin` / `MT_MeshSkin` | A | `MT_Mesh`, `Proxy` | — | `MT_Materials` | дочерний `MeshInstance` «mesh» с мешем, материалами поверхностей и посадкой `MT_Fitting`; пересобирается, когда меняются меш или пути |

## net

### Провод и протокол

`MT_NetWire.value` = `[INBOX, OUTBOX, CLOCK, EVENTS, ACKS]`: входящие пачки сообщений, исходящие пакеты `[цель, надёжно, [сообщения]]`, номер `SEQ` гостя, события `[вид, пир, данные]`, подтверждения пир → `SEQ`. `HOST = 1`, `EVERYONE = 0`. Статические: `fill`, `message(wire, цель, данные)`, `close(wire, цель, причина)`.

| Сообщение | Поля | Кто шлёт |
|---|---|---|
| `TICKET` | `[TICKET, билет]` | гость, первым |
| `JOIN` | `[JOIN, пир]` во INBOX хоста | `MT_NetHost` после билета (рассылка мира) |
| `APPEAR` | `[APPEAR, net, [[слот, значение]], тик]` | `MT_NetSnapshotSend`, надёжно |
| `STATE` | `[STATE, net, [[слот, значение]], тик]` | `MT_NetSnapshotSend`, ненадёжно, по 8 |
| `VANISH` | `[VANISH, net]` | `MT_NetSnapshotSend`, надёжно |
| `TICK` | `[TICK, тик]` | `MT_NetSnapshotSend`, каждый тик |
| `SEQ`, `INPUT` | `[SEQ, n]`, `[INPUT, намерение, значение]` | гость, пачкой за тик |
| `PING`, `PONG` | `[PING, мкс]` | гость раз в секунду, хост отвечает |
| `MESSAGE` | `[MESSAGE, данные]` | обе стороны: данные проекта |
| `CLOSE` | `[CLOSE, причина]` | хост: закрыть гостя |
| `LEAVE` | `[LEAVE, пир, причина]` в EVENTS | адаптеры: пир ушёл |

Слот — индекс компонента в `MT_NetFields`; значение ссылки (`Link`) идёт как `net`-номер цели.

### Адаптеры

| Адаптер | Члены |
|---|---|
| `MT_NetLink.new(peer, end)` | `pump()` — опрос пира, входящее в `end.received`, `end.commit()`, отправка OUTBOX; `sample()` — байты и пакеты за окно |
| `MT_NetHost.new(приёмник, wire, ticket)` | `joined`, `left`, `received`, `step()` (одна группа ввода за тик на пира; при очереди больше `backlog` (3) догоняет), `send(пир, данные)`, `close(причина)`, `targets`; сигнал `refused(peer)`; `players`, `acks` |
| `MT_NetGuest.new(wire, билет)` | `input` (приёмник для `MT_IntentInputs`), `send(данные)`, `commit()` (SEQ-пачка, пинг раз в `ping` мс (1000), проверка тишины), `silence()`, `limit` (3000 мс), `rtts`; сигналы `refused`, `departed(peer, reason)` — один раз, причины `""`, `silent`, текст `CLOSE` |
| `MT_NetTicket` | `verify(билет) -> игрок`: пустой → `guest` |
| `MT_HMACTicket.new(секрет, матч)` | `<base64 JSON>.<base64 HMAC-SHA256>`, JSON `{"v":1,"match","player","exp"}` |

### Компоненты

| Компонент | value | Смысл |
|---|---|---|
| `MT_NetWire` | `Array` | провод |
| `MT_NetId` | `int` | сетевой номер; метка «реплицировать» |
| `MT_NetFields` | `Array` классов | что реплицируется и в каком слоте |
| `MT_NetIssued` | `int` | следующий сетевой номер |
| `MT_NetIndex` | `Dictionary` | net → сущность (клиент) |
| `MT_NetClock` | `[тик хоста, тик показа]` | часы клиента |
| `MT_NetDelay` | `int` | отставание показа, тиков (2) |
| `MT_NetHistory` | `Dictionary` | слот → `[[тик, значение(, true)]]` до 16 |
| `MT_NetTrail` | `Dictionary` | SEQ → `[положение, ориентация]`; `-1` → последний сверенный тик |
| `MT_Acked` | `int` | последний применённый SEQ |
| `MT_Predicted` | `bool` | своя предсказываемая сущность |
| `MT_Corrections` | `Array` | длины сдвигов сверки (для замера) |
| `MT_NetJoined` | `[пир, игрок]` | событие входа |
| `MT_NetLeft` | `[пир, причина]` | событие выхода |
| `MT_NetMessage` | `[пир, данные]` | событие сообщения |
| `MT_NetTuning` | `Dictionary` | крутилки сетевых систем, отсутствующий ключ — значение по умолчанию: у отправки `chunk` (8), `refresh` (60), `epsilon` (0.01); у приёма `keep` (16); у интерполяции `drift` (0.05), `limit` (0.25), `jump` (10) |

### Системы

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_NetReception` / `MT_NetSnapshotReceive` | P | `MT_NetId` | `MT_NetWire`, `MT_NetIndex`, `MT_NetFields`, `MT_NetClock` | поля + `MT_NetHistory` | снимки → копии и история; ссылки на ещё не пришедших — на следующий тик |
| `MT_NetDispatch` / `MT_NetTransientEvents` | P | — | `MT_NetWire` | — | EVENTS → `MT_NetJoined`/`MT_NetLeft`/`MT_NetMessage` + `Transient` |
| `MT_Acknowledgement` / `MT_NetAcks` | D | `MT_Controlled`, `MT_Acked` | `MT_NetWire` | — | ACKS → `MT_Acked` по каналу |
| `MT_Interpolation` / `MT_NetInterpolate` | D | `MT_NetHistory` | `MT_NetClock`, `MT_NetDelay`, `MT_NetFields` | поля + `MT_Predicted` | показ на `MT_NetDelay` позади; после последнего снимка — одно значение и передача движению |
| `MT_Reconciliation` / `MT_NetReconcile` | D | `MT_Predicted`, `MT_NetHistory`, `MT_NetTrail`, `MT_Position` | `MT_NetWire`, `MT_NetFields`, `MT_Corrections` | `MT_Acked`, `MT_Orientation` | сверка своей сущности на подтверждённом SEQ |
| `MT_Exclusion` / `MT_OwnExclusion` | D | `Origin`, `MT_NetId` | — | `MT_Predicted` | реплика, порождённая своей предсказанной сущностью, умирает в том же `flush`, до первого кадра: свой выстрел клиент уже показал сам |
| `MT_NetTransmission` / `MT_NetSnapshotSend` | A | `MT_NetId` | `MT_NetWire`, `MT_NetIssued`, `MT_NetFields` | поля | APPEAR/STATE/VANISH/TICK; новому пиру — весь мир |

Константы `MT_NetSnapshotSend`: `CHUNK` 8, `REFRESH` 60, `EPSILON` 0.01. Статические `MT_NetInterpolate`: `smooth(значение)`, `at(записи, момент)`, `reckon(положения, скорости, момент, шаг)`.

## pilot

| Компонент | value | Смысл |
|---|---|---|
| `MT_Moves` | `Array` | четыре номера намерений: основной ход, два поворота, дополнительное |
| `MT_Rng` | `RandomNumberGenerator` | случайность пилота (семя задаёт кассета) |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Autopilot` / `MT_WanderPilot` | D | `MT_Controlled`, `MT_Held`, `MT_Countdown` | `MT_Moves`, `MT_Interval`, `MT_Rng` | — | раз в 0.5–1.5 интервала отпускает удержанные ходы и жмёт случайный набор (ход 70 %, поворот 50 %, дополнительное 30 %) через `Requests.inputs` |

## grab

| Компонент | value | Смысл |
|---|---|---|
| `MT_Eye` | `bool` | камера, из которой берут луч |
| `MT_Grabber` | `int` (ссылка) | кто держит (камера) |
| `MT_Grabbed` | `int` (ссылка) | что держит (тело) |
| `MT_Grip` | `Vector3` | точка хвата в осях тела |
| `MT_Reach` | `float` | дальность хвата |
| `MT_Strength` | `float` | жёсткость пружины на единицу массы |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Capture` / `MT_RaycastPicker` | P | `MT_Pressed`, `MT_Released`, `Proxy`, `MT_Eye` | `MT_Trigger` | `MT_Grabber` | луч из камеры по `MT_Trigger`: попадание в `RigidBody` → сущность хвата; отпускание — убить хват |
| `MT_Aim` / `MT_CursorAnchor` | P | `MT_Grabber`, `MT_Reach`, `MT_Position` | — | `Proxy` | точка под курсором на дальности → `MT_Position` хвата |
| `MT_Traction` / `MT_SpringFollow` | A | `MT_Grabbed`, `MT_Grip`, `MT_Position` | `MT_Strength` | `Proxy` | критически демпфированная пружина силой |
| `MT_Traction` / `MT_ImpulseSpringFollow` | A | то же | `MT_Strength` | `Proxy` | то же импульсом |

## seats

| Компонент | value | Смысл |
|---|---|---|
| `MT_Seats` | `Dictionary` | пир → аватар |
| `MT_Player` | `String` | игрок по билету |

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_Embarkation` / `MT_TemplateSeat` | D | `MT_NetJoined` | `MT_Template` | — | на входе — аватар из шаблона с `MT_Controlled` и `MT_Player` |
| `MT_Tally` / `MT_ControlledTally` | D | `MT_Controlled`, `MT_Player` | `MT_Seats` | — | ведёт `MT_Seats` (боты без `MT_Player` не попадают) |
| `MT_Disembarkation` / `MT_NetDisembark` | D | `MT_NetLeft` | `MT_Seats` | — | на выходе убивает аватар |

## netconsole

| Семейство / реализация | Роль | needs | owns | uses | Поведение |
|---|---|---|---|---|---|
| `MT_ConsoleNet` | D | `MT_Command` | `MT_ConsoleWire`, `MT_Usage`, `MT_NetWire`, `MT_Seats` | `MT_Player` | `peers`, `kick <пир> [причина]` (CLOSE пиру), `say <текст>` (MESSAGE `{"say": текст}` всем) |

Кассета `MT_NetConsole` (`content/cassettes/`) = `MT_Console` + `MT_ConsoleNet`; `MT_NetWire` и `MT_Seats` берёт из уже открытых систем (`deck.find`), поэтому включается после сети и мест.

## examples

| Путь | Что это |
|---|---|
| `examples/common/Controls.gd` | кассета: `declare` одиннадцати намерений (forward, back, left, right, fire, aim, look, up, down, closer, farther) |
| `examples/common/Walk.gd` | кассета: `MT_DirectionFromIntents`, `MT_DirectThrust`, `MT_LinearMovement` |
| `examples/stand_motion` | движение без ввода |
| `examples/dispenser` | образец зерна с кассетой внутри: периодический выпуск, время жизни |
| `examples/keyboard`, `look`, `grab` | ввод с клавиатуры, обзор мышью, захват тел |
| `examples/chase` | камера от третьего лица: `MT_ChaseCamera` над ходьбой, стены для упора луча, колесо меняет дистанцию |
| `examples/net` | сеть на двух окнах: места, предсказание, интерполяция |
| `examples/bench` | полигон: `bench.tscn` меню, `solo.tscn`, `host.tscn`, `guest.tscn`; кассеты и системы в `Polygon.gd`, замер в `Perf.gd`, журнал в `Overlay.gd` |
| `examples/tests` | `seed.tscn` запускает наборы: Scheduler, IntentInputs, Latch, Resolver, Direction, Thrust, Look, Replication, Journal, Pilot, Orbit, Console, Chase, Shot, Grid |

### Полигон: хост

Аргументы `host.tscn`: `--rate=<гц>` (60), `--autostart=<с>` (старт через N секунд после первого гостя), `--duration=<с>` (shutdown через N секунд прогона), `--console=<порт>` (19778), `--debug-console` (смонтировать `MT_Debug`). Порт игры 19777.

Команды хоста сверх `MT_NetConsole` (система `BenchCommands`): `start`, `status`, `rate <гц>` (только до старта, сообщает гостям), `shutdown [причина]` (CLOSE всем и выход через 0.5 с).
