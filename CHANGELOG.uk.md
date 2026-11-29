[English](CHANGELOG.md) · [Русский](CHANGELOG.ru.md) · [Українська](CHANGELOG.uk.md)

# Журнал змін

Версії за схемою sky `vR.sB.C`: `a` — альфа-збірка, `B` — номер збірки, `C` — кількість комітів.

## Build 7 alpha — Заморожування імен, редактор і воксельна сітка (v1.a7.18)

Додано
- Редактор: модуль `grid` (`MT_Cells` з функціями сітки — зовнішні грані, досяжність ззовні, промінь по клітинках, меш і `ConcavePolygonShape` з вокселів; `MT_Pins`; `MT_Tessellation`/`MT_VoxelMesh`), модуль `editor` (`MT_Focus`, `MT_Sculpture`/`MT_VoxelBrush`, адаптери `MT_Workbench`, `MT_Inspector`, `MT_ContentTree`), у render `MT_Mesh`, `MT_Materials`, `MT_Skin`/`MT_MeshSkin`, у консолі `MT_ConsoleView`; касета `MT_Editor` і сцена `examples/editor/seed.tscn` (вкладки, камера навколо центру, інспектор, дерево content, консоль на Tab; касета відкривається вкладкою-пісочницею з даними її систем в інспекторі; миша править обраний в інспекторі рядок клітинок або пінів (ЛКМ додає, ПКМ прибирає, протяжка — прямокутник, дзеркало), затиснуте колесо обертає камеру, скасування й повернення, посадка меша, превʼю текстур, крок сітки — параметр сітки, а не деталі). Відповіді консолі `EVERYONE` роздаються кожній підключеній консолі; `MT_ConsolePort` не чіпає рядки чужих консолей. `MT_BlueprintSaver.encode` статична.
- Передбачення свого пострілу: `MT_HeldLauncher` ставить на кожен снаряд `Origin` (посилання ядра: хто породив); гість відкриває той самий пускач для свого передбаченого пілота й бачить постріл одразу, біля свого куба, а `MT_Exclusion`/`MT_OwnExclusion` прибирає серверну копію своїх снарядів до першого кадру. Стенд `bench`: `Origin` реплікується, `--drive` ще й стріляє.
- `docs/`: `ARCHITECTURE.md` (принципи, тік, підсистеми, інваріанти, рецепти), `PROJECT-GRAPH.md` (реєстр модулів із залежностями, рівнями, зерном і питаннями до заморожування імен), `REFERENCE.md` (кожен клас, компонент, система, адаптер, касета, команда консолі й мережеве повідомлення), російською.
- Камера від третьої особи із сегментів (OrbitLever, RaycastClamp і RangeStep із prototype1, розібрані на частини): `MT_Increment`/`MT_ScrollStep` перетворює два наміри на `MT_Increments`; модуль `measure` рухає будь-який скалярний компонент, названий у `MT_Subject`, у межах `MT_Range` за кривою (`MT_Gradation`/`MT_LinearStep`, `MT_NormalStep`, `MT_ExponentialStep`, `MT_LogarithmicStep`); `MT_Attachment`/`MT_OrbitLever` ставить сутність на важіль в осях цілі з довжиною з `MT_Distance`; `MT_Occlusion`/`MT_RaycastClamp` не пускає її в стіни, відступ — `MT_Offset` в осях променя. Касета `MT_ChaseCamera` поєднує їх, стенд `examples/chase` показує. `Controls` оголошує `closer` і `farther` (колесо миші).

Змінено
- Крутилки — дані, а не константи: `MT_NetTuning` (у надсилання chunk/refresh/epsilon, у приймання keep, в інтерполяції drift/limit/jump), `MT_Capacity` у `MT_FileJournal`, `MT_Palette` у `MT_VoxelMesh`, `MT_NetHost.backlog`, `MT_NetGuest.ping`, `MT_Inspector.spatial`, `MT_ContentTree.shown`; типові значення ті самі. `MT_IntentInputs` розуміє поєднання (`"Control+Z"`, `MT_IntentInputs.chord`). Скасування — система `MT_History`/`MT_Snapshots` (для неї `Requests.removing`); гарячі клавіші редактора — наміри, `MT_EditorView` — приймач вводу; `MT_Workbench` не тримає історію і бере крок сітки в пензля.
- Розкладка редактора: `MT_Editor` сама заводить камеру і якір і тримає дані в полях; інтерфейс за замовчуванням — адаптер `MT_EditorView`; `examples/editor/seed.tscn` — лише зразок зерна (сцена пішла з `content/`, привʼязки — `content/settings/editor.blueprint`); `MT_Focus` — дані пензля; `MT_Look` уміє вимагати затиснуті наміри (`MT_Mask`), через це редактор обертає камеру на затиснутому колесі.
- Префікси: кожен клас бібліотеки й касет — `MT_<Ім'я>` у `MT_<Ім'я>.gd` (ядро — `Scheduler`, `Functor`, `Cassette` та інші — без префікса), внутрішні класи тестів — `Test_<Ім'я>`; у командах консолі й blueprints ім'я повне (`MT_Position`). Ламає сумісність. Обхідні імена `Displacement` і `Bounds` повернулися до `MT_Translation` і `MT_Range`.
- Заморожування імен і розкладка за модулями, ламає сумісність: ядро лишається в `source/`, базовий набір переїжджає в `source/library/<модуль>/<роль>/` (time, blueprint, journal, input, motion, life, pilot, render, grab, net, seats, console, netconsole), касети бібліотеки `MT_Console`, `MT_Debug`, `MT_NetConsole` — склади в `content/cassettes/`. `MT_Countdown` и `MT_Interval` — модуль `time`, `Proxy` — у ядрі, `MT_Eye` — у grab, `MT_BlueprintLoader.decode` статична.
- Сімейства — іменники-процеси: `Journaling` → `MT_Transcription`, `Echoing` → `MT_Echo`, `Looking` → `MT_Look`, `Orbiting` → `MT_Revolution`, `Following` → `MT_Attachment`, `Aging` → `MT_Decay`, `Launching` → `MT_Launch`, `Piloting` → `MT_Autopilot`, `Sensing` → `MT_Perception`, `Posing` → `MT_Placement`, `Translator` → `MT_Translation`, `Rotator` → `MT_Rotation`, `Picking` → `MT_Capture`, `Pointing` → `MT_Aim`, `Springing` → `MT_Traction`, `NetReceive` → `MT_NetReception`, `NetSend` → `MT_NetTransmission`, `NetEvents` → `MT_NetDispatch`, `Acking` → `MT_Acknowledgement`, `Seating` → `MT_Embarkation`, `Unseating` → `MT_Disembarkation`, `Seatkeeping` → `MT_Tally`, `Commanding` → `MT_Interpretation`.
- Компоненти й реалізації: `Holding` → `MT_Sustained`, `Holder` → `MT_Grabber`, `Holds` → `MT_Grabbed`, `NetUnseat` → `MT_NetDisembark`, `ControlledSeats` → `MT_ControlledTally`.

Продуктивність
- `MT_NetSnapshotSend` порівнює за колонками (таблиці беруться раз за тік, без викликів на значення): надсилання хоста у важкій фазі 3,2 → 1,1 мс, тік хоста 5,1 → 2,9 мс (без вікна, 2 гості, 250 реплікованих сутностей).
- `MT_NetInterpolate` вибирає значення в циклі з готовими колонками: 1,7 → 1,1 мс у гостя у важкій фазі; `MT_NetSnapshotReceive` кешує колонки. `MT_NetInterpolate.blend` прибрано.
- Смерті йдуть пачкою (`Composer.bury`): посилання на всі сутності, що вмирають, знімаються одним проходом. 400 смертей серед 700 сутностей 48 → 4 мс; хост більше не завмирає на зміні фаз, і гості не отримують багатотікових поправок від наздоганяння вводу (в одному прогоні було 4,4 м).

## Build 6 alpha — Касети і консоль рантайму (v1.a6.7)

Додано
- Касети: `Cassette` — збережений шматок пайплайна: `pipeline(deck)` або блоки `providers`, `drivers`, `actuators`, які він викликає по черзі; поля касети — її локальні дані, свіжі при кожному підключенні. `Scheduler.include` монтує касету один раз (вглиб), `exclude` знімає те, що вона відкрила, і підключені нею касети з урахуванням спільних; `close(position)` прибирає одну систему й відпускає її підписників; `find(Component)` повертає значення, яке тримає система, — для адаптерів зерна.
- Наміри за іменами: `Scheduler.declare(names)` нумерує наміри в порядку оголошення (хост і гість з однаковим списком отримують однакові номери), `intent(name)` або `intent([names])` і `mask(names)` їх читають, `intents` віддається в `IntentInputs`; неоголошене ім'я — помилка. Стенди використовують спільну касету `examples/common/Controls.gd` замість власних таблиць.
- `Template.instance(components)` копіює шаблон зі свіжими масивами й словниками; ним користуються `Periodic`, `HeldLauncher` і `TemplateSeat`.
- `Journal.entry(level, text)` збирає сутність-запис; `Echoing`/`PrintNotes` друкує записи в термінал.
- `NetWire.message(wire, target, payload)` збирає повідомлення проєкту.
- `Corrections` збирає зсуви `NetReconcile`.
- Події мережі: адаптери кладуть входи, виходи й повідомлення проєкту в `NetWire` (слот `EVENTS`), `NetEvents`/`NetTransientEvents` перетворює їх на сутності на один тік `NetJoined`, `NetLeft`, `NetMessage`; підтвердження вводу йдуть у слот `ACKS`, і `Acking`/`NetAcks` пише їх в `Acked` сутностей цього піра.
- Консоль рантайму: адаптер `ConsolePort` слухає локальний TCP-порт (`nc 127.0.0.1 19778` із сусіднього термінала) і говорить з ядром через `ConsoleWire`; `Commanding`/`ConsoleCommands` робить із рядків одноразові події `Command`, відповідає будь-яка система з `needs [Command]` і таблицею `Usage`, `help` перелічує змонтоване. Касети: `Console` (help, who, quit, log, tail, systems, cassettes, count, query, inspect, find — тільки читання), `Debug` (плюс include, exclude, open, close, swap, param, pause, resume, step, get, set, add, remove, spawn, kill), `NetConsole` (плюс peers, kick, say).
- `Functor.always()` — система працює і на паузі; `Scheduler.paused`, `steps` і `defer(ціль, метод, аргументи)` (зміна структури після тіку). `OneTick` працює завжди.
- `NetWire.close(wire, target, reason)`.
- Місця: `Seating`/`TemplateSeat` при вході піра створює аватар із `Template` з `Controlled` і `Player`, `Seatkeeping`/`ControlledSeats` веде `Seats` (пір → аватар), `Unseating`/`NetUnseat` прибирає аватар, коли пір іде.

Змінено
- `Scheduler.open(System, [дані])` сам створює систему й бере її сімейство з батьківського класу; повертає систему. `swap(System)` так само. Ламальне: форму `open(Family, System.new(), [...])` прибрано.
- `NetHost` більше не надсилає сигнали `admitted`, `departed` і `message`, `NetGuest` — `message`: ядро читає їх як події. `NetGuest.departed` лишається для інтерфейсу. `NetWire.fill` доповнює провід усіма слотами.
- `IntentInputs` приймає один приймач або список, `push(intent, value)` шле в усі.
- `NetGuest` сам іде після `limit` мс тиші з причиною `silent` (один раз, як і при закритті чи втраті); `NetLink` нічого не шле, якщо зв'язок закрився під час commit.
- `FileJournal` тримає в `Journal` останні 256 записів.
- `MeteredScheduler` тепер `PerfScheduler`. Ламальне.
- `Scheduler.new(root)` віддає кореневий вузол кожній системі, що володіє `Root` і не отримала його, — `Instancer` більше не потребує `Root` у даних.
- Стенд `bench`: сцени — файли `.tscn` у `content/`, у зернах лишилися тільки адаптери; входи, виходи, кольори, звіти, свій пілот і фази йдуть через системи (`TemplateSeat`, `Paintjob`, `Reports`, `Announce`, `Hearing`, `Adopt`, `Greet`, `Farewell`); проби заміру — окрема касета `Probes` (система `Watch`), тож їхня ціна тепер видна в тіку. Стенд `net` садить гравців місцями з бібліотеки.
- Стенди `keyboard`, `grab`, `net` використовують спільну касету `examples/common/Walk.gd`. Стенд `bench`: оглядова камера — сцена, `Perf` зберігає звіти й збирає трафік, у зернах немає розвилки вводу й таймера тиші.
- Стенд `bench`: хост приймає команди на порту консолі замість stdin (`BenchCommands`: start, status, rate, shutdown; `--console=<порт>`, `--debug-console` монтує `Debug`), `--autostart` і `--duration` віддають ті самі команди; гості показують `say`.
- Стенди переведено на нову форму; `dispenser` — зерно з касетою, `bench` зібраний з касет (`Motion`, `Simulation`, `Render`, `Tail`, ролі `Solo`, `Host`, `Guest`, меню `Backdrop`).

Виправлено
- Стенд `net`: гість відкриває `NetClock` і `NetInterpolate`, потрібні приймачу з Build 5.

## Build 5 alpha — Полігон і ощадлива реплікація (v1.a5.18)

Додано
- Стенд `bench`: полігон, що поєднує всі системи під ступінчастим навантаженням (розминка, легка, середня, важка, спад) у ролях соло, хост і гість; меню поверх арени (`bench.tscn`: частота тіків, нік і колір куба, соло, адреса сервера, вхід, звіт із копіюванням, вихід), журнал-оверлей `Overlay` як у Minecraft, консоль сервера (`start`, `status`, `rate`, `kick`, `shutdown`, `help`; `--autostart`, `--duration`), звіти у файл і на хост, модалка при закритому, мовчазному або втраченому хості. Збирається під Android і Linux пресетами експорту редактора.
- `MeteredScheduler` заміряє кожну систему й межу тіку; `sample()` віддає середнє, p95 і максимум за вікно.
- Протокол: пінг/понг для RTT, `NetHost.close(reason)` разом відключає всіх гостей, `MESSAGE` — дані проєкту в обидва боки; `NetGuest.silence()`; лічильники трафіку `NetLink.sample()`.
- Плавні копії: `STATE` несе тік хоста, `TICK` щотіку тримає годинник клієнта, `APPEAR` несе свій тік; `NetHistory`, `NetClock`, `NetDelay` і `Interpolation`/`NetInterpolate` показують чужі сутності на кілька тіків позаду, змішуючи Vector3, Transform і float, і, пройшовши останній знімок, віддають копію `Movement`.
- Передбачення своєї сутності: ввід згрупований за `SEQ`, `NetHost.step()` застосовує одну групу за тік хоста й запам'ятовує `acks`, `Acked` реплікується; `Reconciliation`/`NetReconcile` веде `NetTrail` і зсуває його на помилку хоста на підтвердженому вводі; `Predicted` позначає передбачувану сутність.
- `Pose` з `PoseReader` (тіло → дані) і `PoseWriter` (дані → вузол) для фізичних тіл; `Eye` позначає камеру для захоплення.
- `Launching`/`HeldLauncher` випускає шаблон за поглядом стрільця, поки тримають намір; `Piloting`/`WanderPilot` — бот із зерном, тисне наміри свого каналу як гравець.
- Тач у `IntentInputs`: `Zones` у blueprint біндів — стік, кнопка, перетягування й точка, палець закріплений за зоною; емульована миша зараховується лише в зонах `point`.
- Журнал: запис — сутність із `Note` ([рівень, текст]) і `Transient`; `Journaling`/`FileJournal` дописує її в буфер `Journal` і у файл.
- `Orbit` (центр) з `Orbiting`/`CircleOrbit`: сутність облітає центр зі своєю `Speed` і дивиться на нього.

Змінено
- Реплікація надсилає лише те, що клієнт не вгадає сам: `Position` — коли вона відходить від `Position + Velocity·dt` з останнього надсилання, решту — при зміні, кожну сутність повністю раз на `REFRESH` тіків. Замір на телефонах: трафік важкої фази з ~3 МБ/с до 0,1–0,5 МБ/с на гостя, тік гостя у 2–3 рази нижчий.
- Знімки йдуть пакетами по 8 сутностей, щоб не перевищувати MTU, — ненадійно й без порядку.
- `NetSnapshotReceive` запам'ятовує, які слоти — посилання, для неінтерпольованих значень зберігає лише останній запис і розв'язує посилання на ще невідомі сутності тіком пізніше.
- `Picking` потребує `Eye`.
- Тач спирається на емуляцію миші рушія (`emulate_mouse_from_touch`) замість підкладання власних подій; під час розтягування проєкту задайте `IntentInputs.screen` розміром видимої області в'юпорта.

Виправлено
- Сутність зі spawn збирається повністю до підписки систем: `enter` більше не бачить недобудовану сутність.
- `NetGuest.departed` спрацьовує лише для хоста, а не для інших гостей.

## Build 4 alpha — Реплікація і мережа (v1.a4.7)

Додано
- Мережа: `NetId` позначає сутність для реплікації; `NetSend`/`NetSnapshotSend` і `NetReceive`/`NetSnapshotReceive` переносять компоненти з `NetFields` через межу `NetWire` (поява і зникнення — надійно, значення — швидко, посилання перекладаються, той, хто зайшов посеред гри, отримує все).
- Мережеві адаптери: `NetLink` опитує `NetworkedMultiplayerPeer` (ENet, WebSocket…), `NetHost` допускає пірів за квитком і перетворює їхні наміри на `Scheduler.input`, відпускаючи затиснуті кнопки при відключенні; `NetGuest` надсилає наміри й квиток. Контракт `NetTicket` і `HMACTicket` (HMAC-SHA256).
- `NetGuest.departed` повідомляє про втрату або недоступність хоста, щоб проєкт міг відреагувати.
- Стенд `net`: сервер і кілька клієнтів на одній машині.

Змінено
- `IntentInputs` пише в будь-який приймач з `input(channel, intent, value)` — `Scheduler` або `NetGuest`.
- `Scheduler.open` записує параметри системи до прив'язки таблиць, тож її контракт може від них залежати.

Виправлено
- Повторне додавання наявного компонента більше не підписує системи двічі.
- Сутності з одного blueprint більше не ділять змінні значення.

## Build 3 alpha — Ввід шарами і захоплення (v1.a3.18)

Додано
- Ввід шарами: адаптер `IntentInputs` приймає весь потік подій Godot і перетворює клавіші на наміри за біндами; `Scheduler.input(channel, intent, value)` ставить їх у чергу; `Controlled` пов'язує сутність із каналом керування (гравець, мережа, ШІ — однаково).
- Provider `Latch`: маски `Held`, `Pressed`, `Released` і підсумовані за тік `Axes`; відпускання в тому ж тіку, що й натискання, переноситься на наступний.
- `Resolver`: клік або затиск за маскою намірів (`Mask`, `Threshold`, `Durations`, `Clicked`, `Holding`).
- Converter `DirectionFromIntents`, `Thrust`/`DirectThrust` зі `Speed`.
- Бінди як blueprints із шарами: заводські в `res://`, зміни гравця в `user://`; `BlueprintSaver` записує blueprints; компоненти `Trigger` і `Bindings`.
- Стенд `keyboard`: куб через увесь ланцюжок вводу.
- Огляд мишею: `Orientation`, `Looking`/`RelativeEuler` із `Sensitivity` і `PitchLimits` (градуси), `Rotator`/`DirectRotator`; `LocalThrust` рухає в осях погляду без вертикалі. Стенд `look`.
- Події як звичайні сутності: компонент `Transient` і `Transience`/`OneTick`, що вбиває підписників наприкінці тіку; ставиться останньою в пайплайні.
- Захоплення курсором: хват — сутність із посиланнями `Holder` і `Holds`, `Grip`, `Reach` і `Position`. `Picking`/`RaycastPicker` пускає промінь крізь курсор, `Pointing`/`CursorAnchor` тримає хват на промені курсора, `Springing` тягне тіло пружиною з критичним демпфуванням (`Strength`): `SpringFollow` силою, `ImpulseSpringFollow` імпульсом. Стенд `grab`.
- README англійською, російською й українською; цей журнал змін.
- Mozilla Public License 2.0: `LICENSE` і ліцензійна шапка в кожному скрипті.

Змінено
- Actuators працюють на фізичному тіку, ноди рухаються лише там; для плавного відображення увімкни в проєкті `physics/common/physics_interpolation`. `DirectTranslator` ставить нове тіло на місце і скидає його інтерполяцію в `enter`.
- `BlueprintLoader` і `BlueprintSaver` — скрипти `tool`, працюють у редакторі.
- `Scheduler.physic` тепер `Scheduler.update`.

Видалено
- Частота `RENDER`, `rate()` у контракті системи і `Scheduler.render`: один пайплайн на фізичному тіку; плавність відображення дає інтерполяція фізики (перевірка огляду: 20 тіків з інтерполяцією краще за 60 без неї). Ламаюче: сімейства без `rate()`, зерна без `_process`.
- Базовий клас `Event`: подія — сутність із `Transient`.

## Build 2 alpha — Життя сутностей і blueprints (v1.a2.17)

Додано
- `Requests`: системи просять змін через черги `spawning`, `appearing`, `dying`; composer виконує їх після фізичного тіку в цьому порядку.
- `Composer`: склад сутностей винесено з `Scheduler` (`spawn`, `add`, `remove`, `kill`, підписка).
- `uses()` у контракті системи: дані, яких система торкається, не підписуючись за ними.
- `Link`: компоненти-посилання на іншу сутність; посилання знімаються до смерті цілі.
- `Event`: сутності-події на один тік.
- Повторне використання звільнених номерів; масиви компонентів подвоюються, коли номери закінчуються.
- `Blueprint` і `BlueprintLoader`: файли `*.blueprint` (JSON) вантажаться через `preload` і передаються прямо в `spawn`, `open` або `Template`.
- Базовий набір у `source/`: компоненти `Position`, `Proxy`, `Scene`, `Root`, `Lifetime`, `Interval`, `Countdown`, `Template`, `Velocity`, `Offset`, `Target`; actuators `Translator`/`DirectTranslator`, `Embodiment`/`Instancer`; drivers `Aging`/`Expiry`, `Emission`/`Periodic`, `Movement`/`LinearMovement`, `Following`/`AnchorFollow`.
- Стенди `dispenser` і `grab`.

Змінено
- `kill` викликає всі `exit`, поки сутність ціла, і лише потім очищає її; `kill` уже звільненого номера нічого не робить.
- Системи без `needs` не мають підписників.
- Імена файлів у PascalCase за `class_name`; тести перенесено в `examples/tests/`.
- Ламаюче: `scheduler.spawn` і сусіди переїхали в `scheduler.composer`; системи пишуть `requests.dying` замість `dying`.

## Build 1 alpha — Ядро ECS (v1.a1.13)

Додано
- Ядро: `Scheduler`, `Components`, `Pipeline`, `Functor`.
- Сутності — номери, компоненти — класи з типізованим `value`, дані — масиви за номером сутності.
- Сімейства систем оголошують `needs`, `owns` і `rate`; системи — сутності, їхні параметри — компоненти за їхнім номером.
- Автопідписка за `needs` при `spawn`, `add` і `open`; `remove` з відпискою; гаряча заміна `swap` усередині сімейства.
- Черга смерті після фізичного тіку; гачки `enter` і `exit`.
- Стенд `stand_motion` і зерно тестів.
