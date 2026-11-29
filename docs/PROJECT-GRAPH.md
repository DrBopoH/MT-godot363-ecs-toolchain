# PROJECT-GRAPH — реестр модулей MT-godot363-ecs-toolchain

Автор: Δρ.ΒοροΗ. · MorangTong creative studio
Для Автора и исполнителя. По состоянию на v1.7.18 (Build 7): имена заморожены и код разложен по модулям 29.11. Имена модулей отсюда идут в названия веток `модуль/ММДД-ЧЧММ` (MT-git-reglament, 3.4); для шага 8 (заморозка имён и раскладка) реестр — источник правды, а не код.

## 1. Правила реестра

1. Модуль — единая система (MT-unify-systems): одна ответственность, один каталог. Ядро — сам `source/` (без `library/`), модули библиотеки — `source/library/<модуль>/`, кассеты библиотеки — `content/cassettes/`. Внутри модуля — подкаталоги по роли: `components/`, `adapters/`, `providers/`, `drivers/`, `actuators/`; пустые не заводятся, прочие классы модуля (оркестратор, загрузчики) лежат в корне его каталога. Алгоритмы — в `source/`, декларации составов и данные — в `content/`. Состав каждого модуля — в разделе 3.
2. Зависимость — прямое упоминание глобального класса (`class_name`) из другого модуля в нетестовом коде: компонент в `needs`/`owns`/`uses`, `extends`, вызов статической функции, создание экземпляра. Тесты (`examples/tests/`) не учитываются.
3. Граф ацикличен. Ядро (`core`) не знает ни одного модуля; адаптеры зовут ядро, ядро адаптеров не знает.
4. Новый класс, новый модуль, новая или снятая зависимость меняют этот файл в том же именованном коммите.

## 2. Модули

| Модуль | Ответственность | Зависит от |
|---|---|---|
| core | сущности, таблицы компонентов, пайплайн, кассеты, заявки, пауза и отложенные вызовы, одноразовые события, прокси-узел сущности | — |
| time | таймеры: период и обратный отсчёт | — |
| blueprint | значения компонентов на диске (`*.blueprint`), разбор значений по типу, шаблоны сущностей | — |
| journal | записи журнала: заметка, кольцевой журнал, файл, печать | core |
| input | ввод: привязки и зоны касания, намерения как биты и оси, клик против удержания, направление из намерений, шаги колеса | blueprint, core |
| motion | положение, скорость, ориентация: тяга, движение, обзор, орбита, следование, рычаг, упор луча | core, input |
| measure | скаляры в пределах: шаги по кривым (линейная, нормальная, экспоненциальная, логарифмическая) над любым компонентом | core, input |
| console | консоль рантайма: порт, команды, справка, журнал в консоль, чтение мира, отладка | blueprint, core, journal |
| life | время жизни и порождение: истечение, периодический выпуск, выстрел по удержанию | blueprint, core, input, motion, time |
| render | узлы Godot как прокси: создание из сцены, запись положения и позы, чтение позы физики | core, motion |
| net | авторитетный сервер: провод, репликация, интерполяция, сверка своей сущности, подтверждения ввода, сетевые события, адаптеры пира | core, input, motion |
| pilot | ИИ как пульт: случайные намерения по таймеру | core, input, time |
| grab | захват тел курсором: луч, точка хвата, пружина | core, input, motion |
| seats | места игроков: аватар на входе, учёт мест, снятие на выходе | blueprint, core, input, net |
| netconsole | сетевые команды консоли: игроки, выгнать, сказать | console, core, net, seats |
| cassettes | декларации составов библиотеки: консоль, отладка, сетевая консоль, камера от третьего лица, редактор | console, core, editor, grid, input, measure, motion, net, netconsole, render, seats |
| grid | сетка вокселей: клетки, грани снаружи, луч по клеткам, меш и коллизия из вокселей, пины «клетка + нормаль» и фильтр недоступных | core, measure, motion |
| editor | механика редактора: кисть вокселей, фокус вкладки, верстак вкладок, инспектор компонентов и материалов, дерево `content/`, сохранение blueprint и коллизии | blueprint, console, core, grid, input, measure, render |
| examples | зерно: стенды, полигон и тесты, общие кассеты `Controls` и `Walk` | blueprint, cassettes, console, core, editor, grab, input, journal, life, measure, motion, net, pilot, render, seats, time |

```mermaid
graph TD
  examples --> cassettes & grab & pilot & life & render
  cassettes --> netconsole & measure & editor
  editor --> grid & render & console
  grid --> measure & motion
  measure --> input
  netconsole --> console & net & seats
  seats --> net & blueprint
  grab --> motion
  pilot --> input & time
  life --> motion & blueprint & time
  net --> motion
  render --> motion
  console --> journal & blueprint
  motion --> input
  input --> blueprint
  input --> core
  journal --> core
```

На схеме опущены рёбра, которые следуют из других (у `examples` — во все модули), и рёбра в `core` выше первого уровня: от него зависят все, кроме `time` и `blueprint`.

## 3. Состав модулей

Семейство (база) идёт перед реализацией через косую черту. Путь класса — `source/library/<модуль>/<роль>/<Класс>.gd`, у ядра — `source/<роль>/<Класс>.gd` и `source/<Класс>.gd`, у кассет — `content/cassettes/<Класс>.gd`.

| Модуль | Компоненты | Системы (семейство/реализация, роль) | Прочее |
|---|---|---|---|
| core | `Root`, `Transient`, `Proxy`, `Origin` | `Transience`/`OneTick` (driver) | `Scheduler`, `PerfScheduler`, `Pipeline`, `Composer`, `Components`, `Functor`, `Requests`, `Cassette`, `Link` |
| time | `MT_Countdown`, `MT_Interval` | — | — |
| blueprint | `MT_Template` | — | `MT_Blueprint`, `MT_BlueprintLoader`, `MT_BlueprintSaver` (статическая `MT_BlueprintLoader.decode`) |
| journal | `MT_Note`, `MT_Journal`, `MT_JournalFile`, `MT_Capacity` | `MT_Transcription`/`MT_FileJournal`, `MT_Echo`/`MT_PrintNotes` (actuator) | — |
| input | `MT_Controlled`, `MT_Held`, `MT_Pressed`, `MT_Released`, `MT_Axes`, `MT_Trigger`, `MT_Bindings`, `MT_Zones`, `MT_Durations`, `MT_Clicked`, `MT_Sustained`, `MT_Mask`, `MT_Threshold`, `MT_Direction`, `MT_Directions`, `MT_Intents`, `MT_Increments` | `MT_Intention`/`MT_Latch` (provider), `MT_Resolution`/`MT_Resolver`, `MT_Conversion`/`MT_DirectionFromIntents`, `MT_Increment`/`MT_ScrollStep` (driver) | адаптер `MT_IntentInputs` |
| motion | `MT_Position`, `MT_Velocity`, `MT_Orientation`, `MT_Speed`, `MT_Sensitivity`, `MT_PitchLimits`, `MT_Orbit`, `MT_Target`, `MT_Offset`, `MT_Distance` | `MT_Thrust`/`MT_DirectThrust`, `MT_Thrust`/`MT_LocalThrust`, `MT_Movement`/`MT_LinearMovement`, `MT_Look`/`MT_RelativeEuler`, `MT_Revolution`/`MT_CircleOrbit`, `MT_Attachment`/`MT_AnchorFollow`, `MT_Attachment`/`MT_OrbitLever`, `MT_Occlusion`/`MT_RaycastClamp` (driver) | — |
| measure | `MT_Range`, `MT_Step`, `MT_Subject` | `MT_Gradation`/`MT_LinearStep`, `MT_NormalStep`, `MT_ExponentialStep`, `MT_LogarithmicStep` (driver) | — |
| life | `MT_Lifetime`, `MT_Reload` | `MT_Decay`/`MT_Expiry`, `MT_Emission`/`MT_Periodic`, `MT_Launch`/`MT_HeldLauncher` (driver) | — |
| pilot | `MT_Moves`, `MT_Rng` | `MT_Autopilot`/`MT_WanderPilot` (driver) | — |
| render | `MT_Scene`, `MT_Pose`, `MT_Mesh`, `MT_Materials`, `MT_Fitting` | `MT_Perception`/`MT_PoseReader` (provider), `MT_Embodiment`/`MT_Instancer`, `MT_Placement`/`MT_PoseWriter`, `MT_Translation`/`MT_DirectTranslator`, `MT_Rotation`/`MT_DirectRotator`, `MT_Skin`/`MT_MeshSkin` (actuator) | — |
| grab | `MT_Eye`, `MT_Grabber`, `MT_Grabbed`, `MT_Grip`, `MT_Reach`, `MT_Strength` | `MT_Capture`/`MT_RaycastPicker`, `MT_Aim`/`MT_CursorAnchor` (provider), `MT_Traction`/`MT_SpringFollow`, `MT_Traction`/`MT_ImpulseSpringFollow` (actuator) | — |
| net | `MT_NetWire`, `MT_NetId`, `MT_NetFields`, `MT_NetIssued`, `MT_NetIndex`, `MT_NetClock`, `MT_NetDelay`, `MT_NetHistory`, `MT_NetTrail`, `MT_Acked`, `MT_Predicted`, `MT_Corrections`, `MT_NetJoined`, `MT_NetLeft`, `MT_NetMessage`, `MT_NetTuning` | `MT_NetReception`/`MT_NetSnapshotReceive`, `MT_NetDispatch`/`MT_NetTransientEvents` (provider), `MT_Acknowledgement`/`MT_NetAcks`, `MT_Interpolation`/`MT_NetInterpolate`, `MT_Reconciliation`/`MT_NetReconcile`, `MT_Exclusion`/`MT_OwnExclusion` (driver), `MT_NetTransmission`/`MT_NetSnapshotSend` (actuator) | адаптеры `MT_NetLink`, `MT_NetHost`, `MT_NetGuest`, `MT_NetTicket`, `MT_HMACTicket` |
| seats | `MT_Seats`, `MT_Player` | `MT_Embarkation`/`MT_TemplateSeat`, `MT_Tally`/`MT_ControlledTally`, `MT_Disembarkation`/`MT_NetDisembark` (driver) | — |
| console | `MT_ConsoleWire`, `MT_Command`, `MT_Usage`, `MT_Deck` | `MT_Interpretation`/`MT_ConsoleCommands` (provider), `MT_ConsoleSession`, `MT_ConsolePipeline`, `MT_ConsoleDebug` (driver), `MT_ConsoleLog` (actuator) | адаптеры `MT_ConsolePort`, `MT_ConsoleView` |
| netconsole | — | `MT_ConsoleNet` (driver) | — |
| grid | `MT_Cells` (статические функции сетки), `MT_Pins`, `MT_Symmetry`, `MT_Palette` | `MT_Tessellation`/`MT_VoxelMesh` (actuator) | — |
| editor | `MT_Focus`, `MT_Tool` | `MT_Sculpture`/`MT_VoxelBrush` (provider), `MT_History`/`MT_Snapshots` (driver) | адаптеры `MT_EditorView`, `MT_Workbench`, `MT_Inspector`, `MT_ContentTree` |
| cassettes | — | — | `MT_Console`, `MT_Debug`, `MT_NetConsole`, `MT_ChaseCamera`, `MT_Editor` |
| examples | компоненты и системы стендов внутри их файлов | — | `examples/common`, `examples/<стенд>/seed.gd` (в том числе `editor`), `examples/bench`, `examples/tests` |

## 4. Уровни

| Уровень | Модули |
|---|---|
| 0 (листья) | core, time, blueprint |
| 1 | journal, input |
| 2 | motion, measure, pilot, console |
| 3 | life, render, grab, net, grid |
| 4 | seats, editor |
| 5 | netconsole |
| 6 | cassettes |
| 7 | examples (зерно) |

Уровень модуля — длина самой длинной цепочки зависимостей вниз. Ветка модуля вкладывается в ветку зависимого модуля на уровень выше (цепочка `dev → /netconsole → /seats → /net`).

## 5. Зерно и сироты

- Редактор — кассета `MT_Editor` из стандартного набора (сама заводит камеру и якорь, данные — поля кассеты), интерфейс — адаптер `MT_EditorView`. `examples/editor/seed.tscn` — образец зерна над ними, а не вторая точка входа: в проекте зерно одно, редактор он подключает кассетой.
- Зерно репозитория — `examples`: от него не зависит никто, оно собирает стенды, полигон и тесты. В игре зерном будет зерно Overlive, а `examples` в сабмодуле не участвует.
- Сироты живут в файлах зёрен стендов: настройка пиров ENet, разбор аргументов командной строки, интерфейс меню, `Perf` полигона. Общее для нескольких стендов вынесено в `examples/common` (`Controls`, `Walk`).
- Каждый модуль библиотеки достижим из зерна.

## 6. Зафиксированные отклонения

- `PerfScheduler` — ромб над `Scheduler` (п. 4.6): повторяет цикл тика с замером, потому что голова поверх `Scheduler.update` не видит отдельных систем.
- `Perf` полигона остаётся в зерне (п. 5.2): он читает кадры движка, счётчики `MT_NetLink` и внутренности `PerfScheduler`; системой ему пришлось бы выставлять эти внутренности наружу.
- `MT_NetLink` — адаптер зерна, а не система: настройку пира делает зерно, разнесение настройки и прокачки на две системы дало бы неявное объявление.

## 7. Решения заморозки (29.11)

- Таймеры `MT_Countdown` и `MT_Interval` — модуль `time`: `pilot` больше не зависит от `life`.
- `Proxy` — в `core` как общая граница с узлами; `MT_Eye` — в `grab`: `grab` больше не зависит от `render`.
- `MT_BlueprintLoader.decode` — статическая функция; консоль зовёт её без экземпляра загрузчика.
- `seats` — отдельный модуль: места понадобятся и вне боя (лобби).
- `Holding` → `MT_Sustained` (input); `Holder` → `MT_Grabber`, `Holds` → `MT_Grabbed` (grab).
- Семейство — существительное-процесс, без -ing и без -er/-or: `MT_Transcription`, `MT_Echo`, `MT_Look`, `MT_Revolution`, `MT_Attachment`, `MT_Decay`, `MT_Launch`, `MT_Autopilot`, `MT_Perception`, `MT_Placement`, `MT_Translation`, `MT_Rotation`, `MT_Capture`, `MT_Aim`, `MT_Traction`, `MT_NetReception`, `MT_NetTransmission`, `MT_NetDispatch`, `MT_Acknowledgement`, `MT_Embarkation`, `MT_Disembarkation`, `MT_Tally`, `MT_Interpretation`. Реализации прежние.
- Раскладка: ядро — корень `source/`, модули — `source/library/<модуль>/<роль>/`; `drivers/converters/` упразднён.
- Кассеты: механизм (`Cassette`, `Scheduler.include`/`exclude`) — в ядре; декларации составов библиотеки (`MT_Console`, `MT_Debug`, `MT_NetConsole`) — модуль `cassettes` в `content/cassettes/`, рядом с прочими данными. Кассеты стендов остаются в `examples/common`, кассеты игры — в её зерне и контенте.
- Реализации под новые семейства: `NetUnseat` → `MT_NetDisembark`, `ControlledSeats` → `MT_ControlledTally`; `MT_NetSnapshotReceive` и `MT_NetSnapshotSend` — глагольная форма, как `MT_NetInterpolate`, без изменений.
- Механика собирается из сегментов (камера от третьего лица, 29.11): общие куски — системы библиотеки (`MT_ScrollStep` — колесо в шаги, `MT_Gradation` — шаг по кривой, `MT_OrbitLever` — рычаг, `MT_RaycastClamp` — упор луча), связь между ними — данные кассеты, а не своя система. `MT_Gradation` двигает тот компонент, класс которого лежит в `MT_Subject` (как список классов в `MT_NetFields`): кассета `MT_ChaseCamera` отдаёт ему `MT_Distance`, и рычаг читает ту же `MT_Distance` — `motion` не зависит от `measure`. Отступ упора — общий `MT_Offset` системы (в осях луча: x вправо, y вверх, z к цели), а не отдельный `Margin`.
- Префиксы (29.11): все классы библиотеки и кассет — `MT_<Имя>`, файл `MT_<Имя>.gd`; ядро (`Scheduler`, `Functor`, `Cassette`, `Composer`, `Components`, `Pipeline`, `Requests`, `Link`, `PerfScheduler` и его компоненты и системы) — без префикса; внутренние классы тестов — `Test_<Имя>`. В консоли и blueprints имя пишется полностью (`MT_Position`). Префикс снимает столкновения со встроенными классами Godot (`Translation`, `Range`) и с классами игры, поэтому прежние обходные имена (`Displacement`, `Bounds`, `Mark`, `Stride`) возвращены к исходным.
