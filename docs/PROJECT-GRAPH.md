# PROJECT-GRAPH — реестр модулей MT-godot363-ecs-toolchain

Автор: Δρ.ΒοροΗ. · MorangTong creative studio
Для Автора и исполнителя. По состоянию на v1.7.3: имена заморожены и код разложен по модулям 29.11. Имена модулей отсюда идут в названия веток `модуль/ММДД-ЧЧММ` (MT-git-reglament, 3.4); для шага 8 (заморозка имён и раскладка) реестр — источник правды, а не код.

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
| cassettes | декларации составов библиотеки: консоль, отладка, сетевая консоль, камера от третьего лица | console, core, input, measure, motion, net, netconsole, seats |
| examples | зерно: стенды, полигон и тесты, общие кассеты `Controls` и `Walk` | blueprint, cassettes, console, core, grab, input, journal, life, measure, motion, net, pilot, render, seats, time |

```mermaid
graph TD
  examples --> cassettes & grab & pilot & life & render
  cassettes --> netconsole & measure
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
| core | `Root`, `Transient`, `Proxy` | `Transience`/`OneTick` (driver) | `Scheduler`, `PerfScheduler`, `Pipeline`, `Composer`, `Components`, `Functor`, `Requests`, `Cassette`, `Link` |
| time | `Countdown`, `Interval` | — | — |
| blueprint | `Template` | — | `Blueprint`, `BlueprintLoader`, `BlueprintSaver` (статическая `BlueprintLoader.decode`) |
| journal | `Note`, `Journal`, `JournalFile` | `Transcription`/`FileJournal`, `Echo`/`PrintNotes` (actuator) | — |
| input | `Controlled`, `Held`, `Pressed`, `Released`, `Axes`, `Trigger`, `Bindings`, `Zones`, `Durations`, `Clicked`, `Sustained`, `Mask`, `Threshold`, `Direction`, `Directions`, `Intents`, `Increments` | `Intention`/`Latch` (provider), `Resolution`/`Resolver`, `Conversion`/`DirectionFromIntents`, `Increment`/`ScrollStep` (driver) | адаптер `IntentInputs` |
| motion | `Position`, `Velocity`, `Orientation`, `Speed`, `Sensitivity`, `PitchLimits`, `Orbit`, `Target`, `Offset`, `Distance` | `Thrust`/`DirectThrust`, `Thrust`/`LocalThrust`, `Movement`/`LinearMovement`, `Look`/`RelativeEuler`, `Revolution`/`CircleOrbit`, `Attachment`/`AnchorFollow`, `Attachment`/`OrbitLever`, `Occlusion`/`RaycastClamp` (driver) | — |
| measure | `Bounds`, `Step`, `Subject` | `Gradation`/`LinearStep`, `NormalStep`, `ExponentialStep`, `LogarithmicStep` (driver) | — |
| life | `Lifetime`, `Reload` | `Decay`/`Expiry`, `Emission`/`Periodic`, `Launch`/`HeldLauncher` (driver) | — |
| pilot | `Moves`, `Rng` | `Autopilot`/`WanderPilot` (driver) | — |
| render | `Scene`, `Pose` | `Perception`/`PoseReader` (provider), `Embodiment`/`Instancer`, `Placement`/`PoseWriter`, `Displacement`/`DirectTranslator`, `Rotation`/`DirectRotator` (actuator) | — |
| grab | `Eye`, `Grabber`, `Grabbed`, `Grip`, `Reach`, `Strength` | `Capture`/`RaycastPicker`, `Aim`/`CursorAnchor` (provider), `Traction`/`SpringFollow`, `Traction`/`ImpulseSpringFollow` (actuator) | — |
| net | `NetWire`, `NetId`, `NetFields`, `NetIssued`, `NetIndex`, `NetClock`, `NetDelay`, `NetHistory`, `NetTrail`, `Acked`, `Predicted`, `Corrections`, `NetJoined`, `NetLeft`, `NetMessage` | `NetReception`/`NetSnapshotReceive`, `NetDispatch`/`NetTransientEvents` (provider), `Acknowledgement`/`NetAcks`, `Interpolation`/`NetInterpolate`, `Reconciliation`/`NetReconcile` (driver), `NetTransmission`/`NetSnapshotSend` (actuator) | адаптеры `NetLink`, `NetHost`, `NetGuest`, `NetTicket`, `HMACTicket` |
| seats | `Seats`, `Player` | `Embarkation`/`TemplateSeat`, `Tally`/`ControlledTally`, `Disembarkation`/`NetDisembark` (driver) | — |
| console | `ConsoleWire`, `Command`, `Usage`, `Deck` | `Interpretation`/`ConsoleCommands` (provider), `ConsoleSession`, `ConsolePipeline`, `ConsoleDebug` (driver), `ConsoleLog` (actuator) | адаптер `ConsolePort` |
| netconsole | — | `ConsoleNet` (driver) | — |
| cassettes | — | — | `Console`, `Debug`, `NetConsole`, `ChaseCamera` |
| examples | компоненты и системы стендов внутри их файлов | — | `examples/common`, `examples/<стенд>/seed.gd`, `examples/bench`, `examples/tests` |

## 4. Уровни

| Уровень | Модули |
|---|---|
| 0 (листья) | core, time, blueprint |
| 1 | journal, input |
| 2 | motion, measure, pilot, console |
| 3 | life, render, grab, net |
| 4 | seats |
| 5 | netconsole |
| 6 | cassettes |
| 7 | examples (зерно) |

Уровень модуля — длина самой длинной цепочки зависимостей вниз. Ветка модуля вкладывается в ветку зависимого модуля на уровень выше (цепочка `dev → /netconsole → /seats → /net`).

## 5. Зерно и сироты

- Зерно репозитория — `examples`: от него не зависит никто, оно собирает стенды, полигон и тесты. В игре зерном будет зерно Overlive, а `examples` в сабмодуле не участвует.
- Сироты живут в файлах зёрен стендов: настройка пиров ENet, разбор аргументов командной строки, интерфейс меню, `Perf` полигона. Общее для нескольких стендов вынесено в `examples/common` (`Controls`, `Walk`).
- Каждый модуль библиотеки достижим из зерна.

## 6. Зафиксированные отклонения

- `PerfScheduler` — ромб над `Scheduler` (п. 4.6): повторяет цикл тика с замером, потому что голова поверх `Scheduler.update` не видит отдельных систем.
- `Perf` полигона остаётся в зерне (п. 5.2): он читает кадры движка, счётчики `NetLink` и внутренности `PerfScheduler`; системой ему пришлось бы выставлять эти внутренности наружу.
- `NetLink` — адаптер зерна, а не система: настройку пира делает зерно, разнесение настройки и прокачки на две системы дало бы неявное объявление.

## 7. Решения заморозки (29.11)

- Таймеры `Countdown` и `Interval` — модуль `time`: `pilot` больше не зависит от `life`.
- `Proxy` — в `core` как общая граница с узлами; `Eye` — в `grab`: `grab` больше не зависит от `render`.
- `BlueprintLoader.decode` — статическая функция; консоль зовёт её без экземпляра загрузчика.
- `seats` — отдельный модуль: места понадобятся и вне боя (лобби).
- `Holding` → `Sustained` (input); `Holder` → `Grabber`, `Holds` → `Grabbed` (grab).
- Семейство — существительное-процесс, без -ing и без -er/-or: `Transcription`, `Echo`, `Look`, `Revolution`, `Attachment`, `Decay`, `Launch`, `Autopilot`, `Perception`, `Placement`, `Displacement`, `Rotation`, `Capture`, `Aim`, `Traction`, `NetReception`, `NetTransmission`, `NetDispatch`, `Acknowledgement`, `Embarkation`, `Disembarkation`, `Tally`, `Interpretation`. Реализации прежние. `Translation` занят классом движка (локализация), поэтому семейство записи положения — `Displacement`.
- Раскладка: ядро — корень `source/`, модули — `source/library/<модуль>/<роль>/`; `drivers/converters/` упразднён.
- Кассеты: механизм (`Cassette`, `Scheduler.include`/`exclude`) — в ядре; декларации составов библиотеки (`Console`, `Debug`, `NetConsole`) — модуль `cassettes` в `content/cassettes/`, рядом с прочими данными. Кассеты стендов остаются в `examples/common`, кассеты игры — в её зерне и контенте.
- Реализации под новые семейства: `NetUnseat` → `NetDisembark`, `ControlledSeats` → `ControlledTally`; `NetSnapshotReceive` и `NetSnapshotSend` — глагольная форма, как `NetInterpolate`, без изменений.
- Механика собирается из сегментов (камера от третьего лица, 29.11): общие куски — системы библиотеки (`ScrollStep` — колесо в шаги, `Gradation` — шаг по кривой, `OrbitLever` — рычаг, `RaycastClamp` — упор луча), связь между ними — данные кассеты, а не своя система. `Gradation` двигает тот компонент, класс которого лежит в `Subject` (как список классов в `NetFields`): кассета `ChaseCamera` отдаёт ему `Distance`, и рычаг читает ту же `Distance` — `motion` не зависит от `measure`. Отступ упора — общий `Offset` системы (в осях луча: x вправо, y вверх, z к цели), а не отдельный `Margin`. `Range` занят классом движка → `Bounds`.
