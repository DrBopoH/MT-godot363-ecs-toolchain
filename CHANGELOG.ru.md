[English](CHANGELOG.md) · [Русский](CHANGELOG.ru.md) · [Українська](CHANGELOG.uk.md)

# Журнал изменений

Версии по схеме sky `vR.sB.C`: `a` — альфа-сборка, `B` — номер сборки, `C` — число коммитов.

## Build 7 alpha — Заморозка имён, редактор и воксельная сетка (v1.a7.18)

Добавлено
- Редактор: модуль `grid` (`MT_Cells` с функциями сетки — наружные грани, достижимость снаружи, луч по клеткам, меш и `ConcavePolygonShape` из вокселей; `MT_Pins`; `MT_Tessellation`/`MT_VoxelMesh`), модуль `editor` (`MT_Focus`, `MT_Sculpture`/`MT_VoxelBrush`, адаптеры `MT_Workbench`, `MT_Inspector`, `MT_ContentTree`), в render `MT_Mesh`, `MT_Materials`, `MT_Skin`/`MT_MeshSkin`, в консоли `MT_ConsoleView`; кассета `MT_Editor` и сцена `examples/editor/seed.tscn` (вкладки, камера вокруг центра, инспектор, дерево content, консоль по Tab; кассета открывается вкладкой-песочницей с данными её систем в инспекторе; мышь правит выбранную в инспекторе строку клеток или пинов (ЛКМ добавляет, ПКМ убирает, протяжка — прямоугольник, зеркало), зажатое колесо вращает камеру, отмена и возврат, посадка меша, превью текстур, шаг сетки — параметр сетки, а не детали). Ответы консоли `EVERYONE` раздаются каждой подключённой консоли; `MT_ConsolePort` не трогает строки чужих консолей. `MT_BlueprintSaver.encode` статическая.
- Предсказание своего выстрела: `MT_HeldLauncher` ставит на каждый снаряд `Origin` (ссылка ядра: кто породил); гость открывает тот же пускатель для своего предсказанного пилота и видит выстрел сразу, у своего куба, а `MT_Exclusion`/`MT_OwnExclusion` убирает серверную копию своих снарядов до первого кадра. Стенд `bench`: `Origin` реплицируется, `--drive` ещё и стреляет.
- `docs/`: `ARCHITECTURE.md` (принципы, тик, подсистемы, инварианты, рецепты), `PROJECT-GRAPH.md` (реестр модулей с зависимостями, уровнями, зерном и вопросами к заморозке имён), `REFERENCE.md` (каждый класс, компонент, система, адаптер, кассета, команда консоли и сетевое сообщение).
- Камера от третьего лица из сегментов (OrbitLever, RaycastClamp и RangeStep из prototype1, разобранные на части): `MT_Increment`/`MT_ScrollStep` превращает два намерения в `MT_Increments`; модуль `measure` двигает любой скалярный компонент, названный в `MT_Subject`, в пределах `MT_Range` по кривой (`MT_Gradation`/`MT_LinearStep`, `MT_NormalStep`, `MT_ExponentialStep`, `MT_LogarithmicStep`); `MT_Attachment`/`MT_OrbitLever` ставит сущность на рычаг в осях цели с длиной из `MT_Distance`; `MT_Occlusion`/`MT_RaycastClamp` не пускает её в стены, отступ — `MT_Offset` в осях луча. Кассета `MT_ChaseCamera` соединяет их, стенд `examples/chase` показывает. `Controls` объявляет `closer` и `farther` (колесо мыши).

Изменено
- Крутилки — данные, а не константы: `MT_NetTuning` (у отправки chunk/refresh/epsilon, у приёма keep, у интерполяции drift/limit/jump), `MT_Capacity` у `MT_FileJournal`, `MT_Palette` у `MT_VoxelMesh`, `MT_NetHost.backlog`, `MT_NetGuest.ping`, `MT_Inspector.spatial`, `MT_ContentTree.shown`; значения по умолчанию прежние. `MT_IntentInputs` понимает сочетания (`"Control+Z"`, `MT_IntentInputs.chord`). Отмена — система `MT_History`/`MT_Snapshots` (для неё `Requests.removing`); горячие клавиши редактора — намерения, `MT_EditorView` — приёмник ввода; `MT_Workbench` не держит историю и берёт шаг сетки у кисти.
- Раскладка редактора: `MT_Editor` сама заводит камеру и якорь и держит данные в полях; интерфейс по умолчанию — адаптер `MT_EditorView`; `examples/editor/seed.tscn` — только образец зерна (сцена ушла из `content/`, привязки — `content/settings/editor.blueprint`); `MT_Focus` — данные кисти; `MT_Look` умеет требовать зажатые намерения (`MT_Mask`), через это редактор вращает камеру на зажатом колесе.
- Префиксы: каждый класс библиотеки и кассет — `MT_<Имя>` в `MT_<Имя>.gd` (ядро — `Scheduler`, `Functor`, `Cassette` и прочие — без префикса), внутренние классы тестов — `Test_<Имя>`; в командах консоли и blueprints имя полное (`MT_Position`). Ломающее. Обходные имена `Displacement` и `Bounds` вернулись к `MT_Translation` и `MT_Range`.
- Заморозка имён и раскладка по модулям, ломающая: ядро остаётся в `source/`, базовый набор переезжает в `source/library/<модуль>/<роль>/` (time, blueprint, journal, input, motion, life, pilot, render, grab, net, seats, console, netconsole), кассеты библиотеки `MT_Console`, `MT_Debug`, `MT_NetConsole` — составы в `content/cassettes/`. `MT_Countdown` и `MT_Interval` — модуль `time`, `Proxy` — в ядре, `MT_Eye` — в grab, `MT_BlueprintLoader.decode` статическая.
- Семейства — существительные-процессы: `Journaling` → `MT_Transcription`, `Echoing` → `MT_Echo`, `Looking` → `MT_Look`, `Orbiting` → `MT_Revolution`, `Following` → `MT_Attachment`, `Aging` → `MT_Decay`, `Launching` → `MT_Launch`, `Piloting` → `MT_Autopilot`, `Sensing` → `MT_Perception`, `Posing` → `MT_Placement`, `Translator` → `MT_Translation`, `Rotator` → `MT_Rotation`, `Picking` → `MT_Capture`, `Pointing` → `MT_Aim`, `Springing` → `MT_Traction`, `NetReceive` → `MT_NetReception`, `NetSend` → `MT_NetTransmission`, `NetEvents` → `MT_NetDispatch`, `Acking` → `MT_Acknowledgement`, `Seating` → `MT_Embarkation`, `Unseating` → `MT_Disembarkation`, `Seatkeeping` → `MT_Tally`, `Commanding` → `MT_Interpretation`.
- Компоненты и реализации: `Holding` → `MT_Sustained`, `Holder` → `MT_Grabber`, `Holds` → `MT_Grabbed`, `NetUnseat` → `MT_NetDisembark`, `ControlledSeats` → `MT_ControlledTally`.

Производительность
- `MT_NetSnapshotSend` сравнивает по колонкам (таблицы берутся раз за тик, без вызовов на значение): отправка хоста в тяжёлой фазе 3,2 → 1,1 мс, тик хоста 5,1 → 2,9 мс (без окна, 2 гостя, 250 реплицируемых сущностей).
- `MT_NetInterpolate` выбирает значение в цикле с готовыми колонками: 1,7 → 1,1 мс у гостя в тяжёлой фазе; `MT_NetSnapshotReceive` кэширует колонки. `MT_NetInterpolate.blend` убран.
- Смерти идут пачкой (`Composer.bury`): ссылки на все умирающие снимаются одним проходом. 400 смертей среди 700 сущностей 48 → 4 мс; хост больше не замирает на смене фаз, и гости не получают многотиковых поправок от догоняния ввода (в одном прогоне было 4,4 м).

## Build 6 alpha — Кассеты и консоль рантайма (v1.a6.7)

Добавлено
- Кассеты: `Cassette` — сохранённый кусок пайплайна: `pipeline(deck)` или блоки `providers`, `drivers`, `actuators`, которые он вызывает по порядку; поля кассеты — её локальные данные, свежие при каждом подключении. `Scheduler.include` монтирует кассету один раз (в глубину), `exclude` снимает то, что она открыла, и подключённые ею кассеты с учётом общих; `close(position)` убирает одну систему и отпускает её подписчиков; `find(Component)` возвращает значение, которое держит система, — для адаптеров зерна.
- Намерения по именам: `Scheduler.declare(names)` нумерует намерения в порядке объявления (хост и гость с одинаковым списком получают одинаковые номера), `intent(name)` или `intent([names])` и `mask(names)` их читают, `intents` отдаётся в `IntentInputs`; необъявленное имя — ошибка. Стенды используют общую кассету `examples/common/Controls.gd` вместо своих таблиц.
- `Template.instance(components)` копирует шаблон со свежими массивами и словарями; им пользуются `Periodic`, `HeldLauncher` и `TemplateSeat`.
- `Journal.entry(level, text)` собирает сущность-запись; `Echoing`/`PrintNotes` печатает записи в терминал.
- `NetWire.message(wire, target, payload)` собирает сообщение проекта.
- `Corrections` собирает сдвиги `NetReconcile`.
- События сети: адаптеры кладут входы, выходы и сообщения проекта в `NetWire` (слот `EVENTS`), `NetEvents`/`NetTransientEvents` превращает их в сущности на один тик `NetJoined`, `NetLeft`, `NetMessage`; подтверждения ввода идут в слот `ACKS`, и `Acking`/`NetAcks` пишет их в `Acked` сущностей этого пира.
- Консоль рантайма: адаптер `ConsolePort` слушает локальный TCP-порт (`nc 127.0.0.1 19778` из соседнего терминала) и говорит с ядром через `ConsoleWire`; `Commanding`/`ConsoleCommands` делает из строк одноразовые события `Command`, отвечает любая система с `needs [Command]` и таблицей `Usage`, `help` перечисляет смонтированное. Кассеты: `Console` (help, who, quit, log, tail, systems, cassettes, count, query, inspect, find — только чтение), `Debug` (плюс include, exclude, open, close, swap, param, pause, resume, step, get, set, add, remove, spawn, kill), `NetConsole` (плюс peers, kick, say).
- `Functor.always()` — система работает и на паузе; `Scheduler.paused`, `steps` и `defer(цель, метод, аргументы)` (смена структуры после тика). `OneTick` работает всегда.
- `NetWire.close(wire, target, reason)`.
- Места: `Seating`/`TemplateSeat` по входу пира создаёт аватар из `Template` с `Controlled` и `Player`, `Seatkeeping`/`ControlledSeats` ведёт `Seats` (пир → аватар), `Unseating`/`NetUnseat` убирает аватар, когда пир уходит.

Изменено
- `Scheduler.open(System, [данные])` сам создаёт систему и берёт её семейство из родительского класса; возвращает систему. `swap(System)` так же. Ломающее: форма `open(Family, System.new(), [...])` убрана.
- `NetHost` больше не шлёт сигналы `admitted`, `departed` и `message`, `NetGuest` — `message`: ядро читает их как события. `NetGuest.departed` остаётся для интерфейса. `NetWire.fill` дополняет провод всеми слотами.
- `IntentInputs` принимает один приёмник или список, `push(intent, value)` шлёт во все.
- `NetGuest` сам уходит после `limit` мс тишины с причиной `silent` (один раз, как и при закрытии или потере); `NetLink` ничего не шлёт, если связь закрылась во время commit.
- `FileJournal` держит в `Journal` последние 256 записей.
- `MeteredScheduler` теперь `PerfScheduler`. Ломающее.
- `Scheduler.new(root)` отдаёт корневой узел каждой системе, которая владеет `Root` и не получила его, — `Instancer` больше не нужен `Root` в данных.
- Стенд `bench`: сцены — файлы `.tscn` в `content/`, в зёрнах остались только адаптеры; входы, выходы, цвета, отчёты, свой пилот и фазы идут через системы (`TemplateSeat`, `Paintjob`, `Reports`, `Announce`, `Hearing`, `Adopt`, `Greet`, `Farewell`); пробы замера — отдельная кассета `Probes` (система `Watch`), поэтому их цена теперь видна в тике. Стенд `net` сажает игроков местами из библиотеки.
- Стенды `keyboard`, `grab`, `net` используют общую кассету `examples/common/Walk.gd`. Стенд `bench`: обзорная камера — сцена, `Perf` сохраняет отчёты и собирает трафик, в зёрнах нет развилки ввода и таймера тишины.
- Стенд `bench`: хост принимает команды на порту консоли вместо stdin (`BenchCommands`: start, status, rate, shutdown; `--console=<порт>`, `--debug-console` монтирует `Debug`), `--autostart` и `--duration` отдают те же команды; гости показывают `say`.
- Стенды переведены на новую форму; `dispenser` — зерно с кассетой, `bench` собран из кассет (`Motion`, `Simulation`, `Render`, `Tail`, роли `Solo`, `Host`, `Guest`, меню `Backdrop`).

Исправлено
- Стенд `net`: гость открывает `NetClock` и `NetInterpolate`, нужные приёмнику с Build 5.

## Build 5 alpha — Полигон и экономная репликация (v1.a5.18)

Добавлено
- Стенд `bench`: полигон, связывающий все системы под ступенчатой нагрузкой (разминка, лёгкая, средняя, тяжёлая, спад) в ролях соло, хост и гость; меню поверх арены (`bench.tscn`: частота тиков, ник и цвет куба, соло, адрес сервера, вход, отчёт с копированием, выход), журнал-оверлей `Overlay` как в Minecraft, консоль сервера (`start`, `status`, `rate`, `kick`, `shutdown`, `help`; `--autostart`, `--duration`), отчёты в файл и на хост, модалка при закрытом, молчащем или потерянном хосте. Собирается под Android и Linux пресетами экспорта редактора.
- `MeteredScheduler` замеряет каждую систему и границу тика; `sample()` отдаёт среднее, p95 и максимум за окно.
- Протокол: пинг/понг для RTT, `NetHost.close(reason)` разом отключает всех гостей, `MESSAGE` — данные проекта в обе стороны; `NetGuest.silence()`; счётчики трафика `NetLink.sample()`.
- Плавные копии: `STATE` несёт тик хоста, `TICK` каждый тик держит часы клиента, `APPEAR` несёт свой тик; `NetHistory`, `NetClock`, `NetDelay` и `Interpolation`/`NetInterpolate` показывают чужие сущности на пару тиков позади, смешивая Vector3, Transform и float, и, пройдя последний снимок, отдают копию `Movement`.
- Предсказание своей сущности: ввод сгруппирован по `SEQ`, `NetHost.step()` применяет одну группу за тик хоста и запоминает `acks`, `Acked` реплицируется; `Reconciliation`/`NetReconcile` ведёт `NetTrail` и сдвигает его на ошибку хоста на подтверждённом вводе; `Predicted` помечает предсказываемую сущность.
- `Pose` с `PoseReader` (тело → данные) и `PoseWriter` (данные → узел) для физических тел; `Eye` помечает камеру для захвата.
- `Launching`/`HeldLauncher` выпускает шаблон по взгляду стрелка, пока держат намерение; `Piloting`/`WanderPilot` — бот с зерном, жмёт намерения своего канала как игрок.
- Тач в `IntentInputs`: `Zones` в blueprint биндов — стик, кнопка, перетаскивание и точка, палец закреплён за зоной; эмулированная мышь засчитывается только в зонах `point`.
- Журнал: запись — сущность с `Note` ([уровень, текст]) и `Transient`; `Journaling`/`FileJournal` дописывает её в буфер `Journal` и в файл.
- `Orbit` (центр) с `Orbiting`/`CircleOrbit`: сущность облетает центр со своей `Speed` и смотрит на него.

Изменено
- Репликация шлёт только то, что клиент не угадает сам: `Position` — когда она уходит от `Position + Velocity·dt` с последней отправки, остальное — при изменении, каждую сущность целиком раз в `REFRESH` тиков. Замер на телефонах: трафик тяжёлой фазы с ~3 МБ/с до 0,1–0,5 МБ/с на гостя, тик гостя в 2–3 раза ниже.
- Снимки идут пакетами по 8 сущностей, чтобы не превышать MTU, — ненадёжно и без порядка.
- `NetSnapshotReceive` запоминает, какие слоты — ссылки, для неинтерполируемых значений хранит только последнюю запись и разрешает ссылки на ещё неизвестные сущности тиком позже.
- `Picking` требует `Eye`.
- Тач опирается на эмуляцию мыши движка (`emulate_mouse_from_touch`) вместо подкладывания своих событий; при растягивании проекта задайте `IntentInputs.screen` размером видимой области вьюпорта.

Исправлено
- Сущность из spawn собирается целиком до подписки систем: `enter` больше не видит недостроенную сущность.
- `NetGuest.departed` срабатывает только для хоста, а не для других гостей.

## Build 4 alpha — Репликация и сеть (v1.a4.7)

Добавлено
- Сеть: `NetId` помечает сущность для репликации; `NetSend`/`NetSnapshotSend` и `NetReceive`/`NetSnapshotReceive` переносят компоненты из `NetFields` через границу `NetWire` (появление и пропажа — надёжно, значения — быстро, ссылки переводятся, вошедший посреди игры получает всё).
- Сетевые адаптеры: `NetLink` опрашивает `NetworkedMultiplayerPeer` (ENet, WebSocket…), `NetHost` допускает пиров по билету и превращает их намерения в `Scheduler.input`, отпуская зажатые кнопки при отключении; `NetGuest` шлёт намерения и билет. Контракт `NetTicket` и `HMACTicket` (HMAC-SHA256).
- `NetGuest.departed` сообщает о потере или недоступности хоста, чтобы проект мог отреагировать.
- Стенд `net`: сервер и несколько клиентов на одной машине.

Изменено
- `IntentInputs` пишет в любой приёмник с `input(channel, intent, value)` — `Scheduler` или `NetGuest`.
- `Scheduler.open` записывает параметры системы до привязки таблиц, поэтому её контракт может от них зависеть.

Исправлено
- Повторное добавление уже имеющегося компонента больше не подписывает системы дважды.
- Сущности из одного blueprint больше не делят изменяемые значения.

## Build 3 alpha — Ввод слоями и захват (v1.a3.18)

Добавлено
- Ввод слоями: адаптер `IntentInputs` принимает весь поток событий Godot и переводит клавиши в намерения по биндам; `Scheduler.input(channel, intent, value)` ставит их в очередь; `Controlled` связывает сущность с каналом управления (игрок, сеть, ИИ — одинаково).
- Provider `Latch`: маски `Held`, `Pressed`, `Released` и суммированные за тик `Axes`; отпуск в том же тике, что и нажатие, переносится на следующий.
- `Resolver`: клик или зажим по маске намерений (`Mask`, `Threshold`, `Durations`, `Clicked`, `Holding`).
- Converter `DirectionFromIntents`, `Thrust`/`DirectThrust` со `Speed`.
- Бинды как blueprints со слоями: заводские в `res://`, изменения игрока в `user://`; `BlueprintSaver` записывает blueprints; компоненты `Trigger` и `Bindings`.
- Стенд `keyboard`: куб через всю цепочку ввода.
- Обзор мышью: `Orientation`, `Looking`/`RelativeEuler` с `Sensitivity` и `PitchLimits` (градусы), `Rotator`/`DirectRotator`; `LocalThrust` двигает в осях взгляда без вертикали. Стенд `look`.
- События как обычные сущности: компонент `Transient` и `Transience`/`OneTick`, убивающая подписчиков в конце тика; ставится последней в пайплайне.
- Захват по курсору: хват — сущность со ссылками `Holder` и `Holds`, `Grip`, `Reach` и `Position`. `Picking`/`RaycastPicker` пускает луч через курсор, `Pointing`/`CursorAnchor` держит хват на луче курсора, `Springing` тянет тело пружиной с критическим демпфированием (`Strength`): `SpringFollow` силой, `ImpulseSpringFollow` импульсом. Стенд `grab`.
- README на английском, русском и украинском; этот журнал изменений.
- Mozilla Public License 2.0: `LICENSE` и лицензионная шапка в каждом скрипте.

Изменено
- Actuators работают на физическом тике, ноды двигаются только там; для плавного отображения включи в проекте `physics/common/physics_interpolation`. `DirectTranslator` ставит новое тело на место и сбрасывает его интерполяцию в `enter`.
- `BlueprintLoader` и `BlueprintSaver` — скрипты `tool`, работают в редакторе.
- `Scheduler.physic` теперь `Scheduler.update`.

Удалено
- Частота `RENDER`, `rate()` в контракте системы и `Scheduler.render`: один пайплайн на физическом тике; плавность отображения даёт интерполяция физики (проверка обзора: 20 тиков с интерполяцией лучше 60 без неё). Ломающее: семейства без `rate()`, зёрна без `_process`.
- Базовый класс `Event`: событие — сущность с `Transient`.

## Build 2 alpha — Жизнь сущностей и blueprints (v1.a2.17)

Добавлено
- `Requests`: системы просят изменений через очереди `spawning`, `appearing`, `dying`; composer выполняет их после физического тика в этом порядке.
- `Composer`: состав сущностей вынесен из `Scheduler` (`spawn`, `add`, `remove`, `kill`, подписка).
- `uses()` в контракте системы: данные, которые система трогает, не подписываясь по ним.
- `Link`: компоненты-ссылки на другую сущность; ссылки снимаются до смерти цели.
- `Event`: сущности-события на один тик.
- Переиспользование освобождённых номеров; массивы компонентов удваиваются, когда номера кончаются.
- `Blueprint` и `BlueprintLoader`: файлы `*.blueprint` (JSON) грузятся через `preload` и передаются прямо в `spawn`, `open` или `Template`.
- Базовый набор в `source/`: компоненты `Position`, `Proxy`, `Scene`, `Root`, `Lifetime`, `Interval`, `Countdown`, `Template`, `Velocity`, `Offset`, `Target`; actuators `Translator`/`DirectTranslator`, `Embodiment`/`Instancer`; drivers `Aging`/`Expiry`, `Emission`/`Periodic`, `Movement`/`LinearMovement`, `Following`/`AnchorFollow`.
- Стенды `dispenser` и `grab`.

Изменено
- `kill` вызывает все `exit`, пока сущность целая, и только потом очищает её; `kill` уже освобождённого номера ничего не делает.
- У систем без `needs` нет подписчиков.
- Имена файлов в PascalCase по `class_name`; тесты перенесены в `examples/tests/`.
- Ломающее: `scheduler.spawn` и соседи переехали в `scheduler.composer`; системы пишут `requests.dying` вместо `dying`.

## Build 1 alpha — Ядро ECS (v1.a1.13)

Добавлено
- Ядро: `Scheduler`, `Components`, `Pipeline`, `Functor`.
- Сущности — номера, компоненты — классы с типизированным `value`, данные — массивы по номеру сущности.
- Семейства систем объявляют `needs`, `owns` и `rate`; системы — сущности, их параметры — компоненты по их номеру.
- Автоподписка по `needs` при `spawn`, `add` и `open`; `remove` с отпиской; горячая замена `swap` внутри семейства.
- Очередь смерти после физического тика; крючки `enter` и `exit`.
- Стенд `stand_motion` и зерно тестов.
