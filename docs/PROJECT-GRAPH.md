# PROJECT-GRAPH — реестр модулей MT-godot363-ecs-toolchain

Автор: Δρ.ΒοροΗ. · MorangTong creative studio
Для Автора и исполнителя. По состоянию на v1.6.6 (Build 6 alpha). Имена модулей отсюда идут в названия веток `модуль/ММДД-ЧЧММ` (MT-git-reglament, 3.4); для шага 8 (заморозка имён и раскладка) реестр — источник правды, а не код.

## 1. Правила реестра

1. Модуль — единая система (MT-unify-systems): одна ответственность, после раскладки шага 8 — один каталог `source/<модуль>/`. Сейчас каталоги разложены по ролям систем (`components/`, `systems/providers|drivers|actuators`, `adapters/`), модули логические; состав каждого — в разделе 3.
2. Зависимость — прямое упоминание глобального класса (`class_name`) из другого модуля в нетестовом коде: компонент в `needs`/`owns`/`uses`, `extends`, вызов статической функции, создание экземпляра. Тесты (`examples/tests/`) не учитываются.
3. Граф ацикличен. Ядро (`core`) не знает ни одного модуля; адаптеры зовут ядро, ядро адаптеров не знает.
4. Новый класс, новый модуль, новая или снятая зависимость меняют этот файл в том же именованном коммите.

## 2. Модули

| Модуль | Ответственность | Зависит от |
|---|---|---|
| core | сущности, таблицы компонентов, пайплайн, кассеты, заявки, пауза и отложенные вызовы, одноразовые события | — |
| blueprint | значения компонентов на диске (`*.blueprint`) и шаблоны сущностей | — |
| journal | записи журнала: заметка, кольцевой журнал, файл, печать | core |
| input | ввод: привязки и зоны касания, намерения как биты и оси, клик против удержания, направление из намерений | blueprint, core |
| motion | положение, скорость, ориентация: тяга, движение, обзор, орбита, следование | core, input |
| console | консоль рантайма: порт, команды, справка, журнал в консоль, чтение мира, отладка | blueprint, core, journal |
| life | время жизни и порождение: истечение, периодический выпуск, выстрел по удержанию | blueprint, core, input, motion |
| render | узлы Godot как прокси: создание из сцены, запись положения и позы, чтение позы физики | core, motion |
| net | авторитетный сервер: провод, репликация, интерполяция, сверка своей сущности, подтверждения ввода, сетевые события, адаптеры пира | core, input, motion |
| pilot | ИИ как пульт: случайные намерения по таймеру | core, input, life |
| grab | захват тел курсором: луч, точка хвата, пружина | core, input, motion, render |
| seats | места игроков: аватар на входе, учёт мест, снятие на выходе | blueprint, core, input, net |
| netconsole | сетевые команды консоли: игроки, выгнать, сказать | console, core, net, seats |
| examples | зерно: стенды, полигон и тесты, общие кассеты `Controls` и `Walk` | blueprint, console, core, grab, input, journal, life, motion, net, netconsole, pilot, render, seats |

```mermaid
graph TD
  examples --> netconsole & grab & pilot & seats & life & render & net & console & journal
  netconsole --> console & net & seats
  seats --> net & input & blueprint
  grab --> render & motion & input
  pilot --> life & input
  net --> motion & input
  render --> motion
  life --> motion & input & blueprint
  console --> journal & blueprint
  motion --> input
  input --> blueprint
  journal --> core
  input --> core
```

На схеме опущены рёбра в `core` у модулей выше первого уровня: от него зависят все, кроме `blueprint`.

## 3. Состав модулей

Каталог — где класс лежит сейчас. Семейство (база) идёт перед реализацией через косую черту.

| Модуль | Компоненты | Системы (семейство/реализация, роль) | Прочее |
|---|---|---|---|
| core | `Root`, `Transient` | `Transience`/`OneTick` (driver) | `Scheduler`, `PerfScheduler`, `Pipeline`, `Composer`, `Components`, `Functor`, `Requests`, `Cassette`, `Link` |
| blueprint | `Template` | — | `Blueprint`, `BlueprintLoader`, `BlueprintSaver` |
| journal | `Note`, `Journal`, `JournalFile` | `Journaling`/`FileJournal`, `Echoing`/`PrintNotes` (actuator) | — |
| input | `Controlled`, `Held`, `Pressed`, `Released`, `Axes`, `Trigger`, `Bindings`, `Zones`, `Durations`, `Clicked`, `Holding`, `Mask`, `Threshold`, `Direction`, `Directions` | `Intention`/`Latch` (provider), `Resolution`/`Resolver` (driver), `Conversion`/`DirectionFromIntents` (driver, каталог `drivers/converters/`) | адаптер `IntentInputs` |
| motion | `Position`, `Velocity`, `Orientation`, `Speed`, `Sensitivity`, `PitchLimits`, `Orbit`, `Target`, `Offset` | `Thrust`/`DirectThrust`, `Thrust`/`LocalThrust`, `Movement`/`LinearMovement`, `Looking`/`RelativeEuler`, `Orbiting`/`CircleOrbit`, `Following`/`AnchorFollow` (driver) | — |
| life | `Lifetime`, `Interval`, `Countdown`, `Reload` | `Aging`/`Expiry`, `Emission`/`Periodic`, `Launching`/`HeldLauncher` (driver) | — |
| pilot | `Moves`, `Rng` | `Piloting`/`WanderPilot` (driver) | — |
| render | `Proxy`, `Scene`, `Pose`, `Eye` | `Sensing`/`PoseReader` (provider), `Embodiment`/`Instancer`, `Posing`/`PoseWriter`, `Translator`/`DirectTranslator`, `Rotator`/`DirectRotator` (actuator) | — |
| grab | `Holder`, `Holds`, `Grip`, `Reach`, `Strength` | `Picking`/`RaycastPicker`, `Pointing`/`CursorAnchor` (provider), `Springing`/`SpringFollow`, `Springing`/`ImpulseSpringFollow` (actuator) | — |
| net | `NetWire`, `NetId`, `NetFields`, `NetIssued`, `NetIndex`, `NetClock`, `NetDelay`, `NetHistory`, `NetTrail`, `Acked`, `Predicted`, `Corrections`, `NetJoined`, `NetLeft`, `NetMessage` | `NetReceive`/`NetSnapshotReceive`, `NetEvents`/`NetTransientEvents` (provider), `Acking`/`NetAcks`, `Interpolation`/`NetInterpolate`, `Reconciliation`/`NetReconcile` (driver), `NetSend`/`NetSnapshotSend` (actuator) | адаптеры `NetLink`, `NetHost`, `NetGuest`, `NetTicket`, `HMACTicket` |
| seats | `Seats`, `Player` | `Seating`/`TemplateSeat`, `Seatkeeping`/`ControlledSeats`, `Unseating`/`NetUnseat` (driver) | — |
| console | `ConsoleWire`, `Command`, `Usage`, `Deck` | `Commanding`/`ConsoleCommands` (provider), `ConsoleSession`, `ConsolePipeline`, `ConsoleDebug` (driver), `ConsoleLog` (actuator) | адаптер `ConsolePort`; кассеты `Console`, `Debug` |
| netconsole | — | `ConsoleNet` (driver) | кассета `NetConsole` |
| examples | компоненты и системы стендов внутри их файлов | — | `examples/common`, `examples/<стенд>/seed.gd`, `examples/bench`, `examples/tests` |

## 4. Уровни

| Уровень | Модули |
|---|---|
| 0 (листья) | core, blueprint |
| 1 | journal, input |
| 2 | motion, console |
| 3 | life, render, net |
| 4 | pilot, grab, seats |
| 5 | netconsole |
| 6 | examples (зерно) |

Уровень модуля — длина самой длинной цепочки зависимостей вниз. Ветка модуля вкладывается в ветку зависимого модуля на уровень выше (цепочка `dev → /netconsole → /seats → /net`).

## 5. Зерно и сироты

- Зерно репозитория — `examples`: от него не зависит никто, оно собирает стенды, полигон и тесты. В игре зерном будет зерно Overlive, а `examples` в сабмодуле не участвует.
- Сироты живут в файлах зёрен стендов: настройка пиров ENet, разбор аргументов командной строки, интерфейс меню, `Perf` полигона. Общее для нескольких стендов вынесено в `examples/common` (`Controls`, `Walk`).
- Каждый модуль библиотеки достижим из зерна.

## 6. Зафиксированные отклонения

- Модули пока логические, каталоги — по ролям. Раскладка по каталогам модулей — шаг 8; до неё ветки модулей не заводятся, изменения идут в зерно (`--seed`).
- `PerfScheduler` — ромб над `Scheduler` (п. 4.6): повторяет цикл тика с замером, потому что голова поверх `Scheduler.update` не видит отдельных систем.
- `Perf` полигона остаётся в зерне (п. 5.2): он читает кадры движка, счётчики `NetLink` и внутренности `PerfScheduler`; системой ему пришлось бы выставлять эти внутренности наружу.
- `NetLink` — адаптер зерна, а не система: настройку пира делает зерно, разнесение настройки и прокачки на две системы дало бы неявное объявление.

## 7. На заморозку (шаг 8)

Наблюдения по графу, решение за Автором:

| Место | Что видно | Варианты |
|---|---|---|
| `pilot → life` | только ради `Countdown` и `Interval` | таймеры — общий модуль или `core` |
| `grab → render` | ради `Proxy` и `Eye` | `Proxy` — граница с узлами, может быть в `core` |
| `console → blueprint` | `ConsoleWire.decode` берёт `BlueprintLoader.decode` | общий разбор значений в `blueprint` как статическая функция |
| `seats → net` | места нужны только сети (`NetJoined`, `NetLeft`) | `seats` как часть `net` или как есть |
| `Holding` (input) рядом с `Holder`/`Holds` (grab) | три похожих имени о разном: удержание кнопки и захват тела | переименовать одно из семейств |
| `drivers/converters/` | единственный подкаталог ролей | уйдёт с раскладкой |
| имена семейств | глаголы на -ing (`Aging`, `Seating`, `Looking`) рядом с существительными (`Thrust`, `Movement`, `Resolution`, `Interpolation`, `Emission`, `Embodiment`, `Intention`) | одно правило для всех |
