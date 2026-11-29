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
| `Scheduler` | оркестрация: один пайплайн на физическом тике, `open` и горячий `swap` систем |
| `Composer` | состав сущностей: `spawn`, `add`, `remove`, `kill`; подписывает сущности на системы по их компонентам |
| `Requests` | очереди, через которые системы просят изменений (`spawning`, `appearing`, `dying`); выполняются после физического тика |
| `Link` | база для компонентов-ссылок на другую сущность; ссылки снимаются до смерти цели |
| `Transient` | метка сущности-события; `Transience`/`OneTick` убирает её в конце тика |
| `Blueprint` | значения компонентов на диске (`*.blueprint`, внутри JSON), грузятся через `preload` |

Роли систем: providers приносят внешний мир в компоненты, drivers — чистая математика над компонентами, actuators переносят компоненты в ноды.

## Зерно

```gdscript
extends Spatial

const CRATE = preload("res://content/blueprints/crate.blueprint")

var scheduler: Scheduler = Scheduler.new()


func _ready() -> void:
	scheduler.open(Translator, DirectTranslator.new(), [])
	scheduler.open(Embodiment, Instancer.new(), [Root.new(self)])
	scheduler.open(Aging, Expiry.new(), [])
	scheduler.composer.spawn(CRATE)

func _physics_process(delta: float) -> void: scheduler.update(delta)
```

```json
{
	"Position": [0, 0, -5],
	"Scene": "res://crate.tscn",
	"Lifetime": 0.8
}
```

## Система

```gdscript
class_name Aging
extends Functor


func needs() -> Array: return [Lifetime]
```

```gdscript
class_name Expiry
extends Aging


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
Адаптеры: `NetLink` опрашивает любой `NetworkedMultiplayerPeer`, `NetHost` допускает пиров по билету (`NetTicket`, `HMACTicket`), `NetGuest` шлёт намерения и сообщает о закрытом, молчащем или потерянном хосте.

## Полигон

`examples/bench` связывает все системы под ступенчатой нагрузкой (разминка, лёгкая, средняя, тяжёлая, спад) и отчитывается временем тика по системам, кадрами, трафиком, пингом и ошибкой предсказания.
`bench.tscn` — меню для соло и входа на сервер; `host.tscn` — сервер, лучше запускать серверной сборкой Godot 3.6.3 без окна; из консоли принимает `start`, `status`, `rate <гц>`, `kick <пир>`, `shutdown [причина]`.

## Раскладка

```
source/        библиотека: ядро и базовый набор (components/, systems/actuators|drivers)
content/       данные, blueprints
examples/      стенды (stand_motion, dispenser, keyboard, look, grab, net, bench) и тесты (examples/tests/seed.tscn)
```

## Планы

Кассеты (декларативное монтирование систем и сущностей), затем заморозка имён и раскладки перед подключением фреймворка в Overlive сабмодулем.

## Изменения

См. [CHANGELOG.ru.md](CHANGELOG.ru.md).

## Лицензия

[Mozilla Public License 2.0](LICENSE).
