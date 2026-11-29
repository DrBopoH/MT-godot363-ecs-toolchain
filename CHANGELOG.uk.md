[English](CHANGELOG.md) · [Русский](CHANGELOG.ru.md) · [Українська](CHANGELOG.uk.md)

# Журнал змін

Версії за схемою sky `vR.sB.C`: `a` — альфа-збірка, `B` — номер збірки, `C` — кількість комітів.

## Не випущено

Додано
- Стенд `bench`: меню `bench.tscn` поверх арени (частота тіків, соло, адреса сервера, вхід, звіт із копіюванням, вихід) і оверлей журналу `Overlay` як у Minecraft; гість повертається в меню з модалкою, коли хост закрився, мовчить 3 с або втрачений; хост читає з консолі `start`, `status`, `rate`, `kick`, `shutdown`, `help` і приймає `--duration`.
- Мережа: `NetId` позначає сутність для реплікації; `NetSend`/`NetSnapshotSend` і `NetReceive`/`NetSnapshotReceive` переносять компоненти з `NetFields` через межу `NetWire` (поява і зникнення — надійно, значення — швидко, посилання перекладаються, хто ввійшов посеред гри, отримує все).
- Мережеві адаптери: `NetLink` опитує `NetworkedMultiplayerPeer` (ENet, WebSocket…), `NetHost` допускає пірів за квитком і перетворює їхні наміри на `Scheduler.input`, відпускаючи затиснуті кнопки при відключенні; `NetGuest` надсилає наміри й квиток. Контракт `NetTicket` і `HMACTicket` (HMAC-SHA256).
- Стенд `net`: сервер і кілька клієнтів на одній машині.
- `MeteredScheduler` вимірює кожну систему й межу тіку; `sample()` віддає середнє, p95 і максимум за вікно.
- Протокол: пінг/понг для RTT, `NetHost.close(reason)` — одразу відключає всіх гостей, `MESSAGE` — дані проєкту в обидва боки; `NetGuest.silence()`; лічильники трафіку `NetLink.sample()`.
- `Pose` з `PoseReader` (тіло → дані) і `PoseWriter` (дані → вузол) для фізичних тіл; `Eye` позначає камеру для захоплення — `Picking` тепер її вимагає.
- `NetSnapshotSend` ріже значення на пакети по 8 сутностей, щоб швидкі знімки не перевищували MTU.
- Стенд `bench`: полігон, що зв'язує всі системи під ступінчастим навантаженням (ролі соло, хост і гість).
- `Launching`/`HeldLauncher` випускає шаблон за поглядом стрілка, поки тримають намір; `Piloting`/`WanderPilot` — бот із зерном, тисне наміри свого каналу як гравець.
- Тач в `IntentInputs`: `Zones` у blueprint біндів — стік, кнопка, перетягування й точка (вибіркова емуляція миші), палець закріплений за зоною.
- Журнал: запис — сутність з `Note` ([рівень, текст]) і `Transient`; `Journaling`/`FileJournal` дописує її в буфер `Journal` і у файл.
- `NetGuest.departed` повідомляє про втрату або недоступність хоста, щоб проєкт міг відреагувати.

Змінено
- `IntentInputs` пише в будь-який приймач з `input(channel, intent, value)` — `Scheduler` або `NetGuest`.
- `Scheduler.open` записує параметри системи до прив'язки таблиць, тож її контракт може від них залежати.

Додано (за стендом)
- Кожен `STATE` несе тік хоста; `NetSnapshotReceive` зберігає в копії коротку `NetHistory` і рухає `NetClock`.
- `Interpolation`/`NetInterpolate` показує копії на `NetDelay` тіків позаду свіжого знімка, змішуючи Vector3, Transform і float, — нерівний прихід (0/1/2 за тік) більше не смикає.
- Ввід згрупований за `SEQ`: `NetGuest` нумерує кожен тік, `NetHost.step()` застосовує одну групу за тік хоста (наздоганяє, якщо більше 3) і запам'ятовує `acks`; реплікований `Acked` повідомляє гостю, який ввід уже враховано у стані.
- `Reconciliation`/`NetReconcile` веде `NetTrail` передбаченої сутності й зсуває його на помилку хоста на підтвердженому вводі; `Predicted` тепер просто мітка.

Видалено
- `Smoothing`, `SmoothTranslator`, `SmoothPoseWriter` і допуск `Predicted`: ховали помилки часу, а не виправляли їх.

Виправлено
- Шматки знімка йдуть ненадійно без порядку — шматок, що прийшов раніше, більше не відкидає сусідів.
- `NetGuest.departed` спрацьовує лише для хоста, а не для інших гостей.
- Сутність зі spawn збирається повністю до підписки систем: `enter` більше не бачить недобудовану сутність.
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
