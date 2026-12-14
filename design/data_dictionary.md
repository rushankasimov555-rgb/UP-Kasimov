# Словарь данных

База данных: `service_center_db`, схема: `service_center`. СУБД: PostgreSQL.

Словарь соответствует фактической структуре базы, созданной скриптом `sql/02_schema.sql` (сформирован по системному каталогу PostgreSQL).

## clients

Клиенты сервисного центра.

| Поле | Тип | Обязательность | Ключ | Значение по умолчанию | Описание |
|---|---|---|---|---|---|
| `client_id` | integer | NOT NULL | PK | GENERATED ALWAYS AS IDENTITY | Идентификатор клиента (автоинкремент). |
| `full_name` | varchar(150) | NOT NULL | — | — | ФИО клиента. |
| `phone` | varchar(20) | NOT NULL | UNIQUE | — | Контактный телефон (уникален). |
| `registered_at` | date | NOT NULL | — | CURRENT_DATE | Дата регистрации клиента. |

Ограничения таблицы:

- PRIMARY KEY `pk_clients` (client_id)
- UNIQUE `uq_clients_phone` (phone)
- CHECK `ck_clients_full_name`: ((length(btrim((full_name)::text)) > 0))

## devices

Устройства клиентов. У одного клиента может быть несколько устройств.

| Поле | Тип | Обязательность | Ключ | Значение по умолчанию | Описание |
|---|---|---|---|---|---|
| `device_id` | integer | NOT NULL | PK | GENERATED ALWAYS AS IDENTITY | Идентификатор устройства (автоинкремент). |
| `client_id` | integer | NOT NULL | FK → clients.client_id | — | Владелец устройства — ссылка на clients. |
| `device_type` | varchar(50) | NOT NULL | — | — | Тип устройства (смартфон, ноутбук и т. п.). |
| `brand` | varchar(50) | NOT NULL | — | — | Производитель. |

Ограничения таблицы:

- PRIMARY KEY `pk_devices` (device_id)
- FOREIGN KEY `fk_devices_client` (client_id) → clients(client_id) ON UPDATE CASCADE ON DELETE RESTRICT

## repair_orders

Заказы на ремонт. Один заказ относится к одному устройству; у устройства может быть несколько заказов в разные даты.

| Поле | Тип | Обязательность | Ключ | Значение по умолчанию | Описание |
|---|---|---|---|---|---|
| `order_id` | integer | NOT NULL | PK | GENERATED ALWAYS AS IDENTITY | Идентификатор заказа (автоинкремент). |
| `device_id` | integer | NOT NULL | FK → devices.device_id | — | Устройство, принятое в ремонт — ссылка на devices. |
| `employee_id` | integer | NOT NULL | FK → employees.employee_id | — | Ответственный сотрудник — ссылка на employees. |
| `accepted_date` | date | NOT NULL | — | CURRENT_DATE | Дата приёма заказа. |
| `planned_date` | date | NULL | — | — | Плановая дата завершения (если известна). |
| `completed_date` | date | NULL | — | — | Фактическая дата завершения; заполнена только у завершённого заказа. |
| `status` | varchar(20) | NOT NULL | — | 'accepted'::character varying | Статус: accepted — принят, in_progress — выполняется, completed — завершён, cancelled — отменён. |
| `problem_description` | varchar(500) | NULL | — | — | Описание неисправности. |

Ограничения таблицы:

- PRIMARY KEY `pk_repair_orders` (order_id)
- FOREIGN KEY `fk_orders_device` (device_id) → devices(device_id) ON UPDATE CASCADE ON DELETE RESTRICT
- FOREIGN KEY `fk_orders_employee` (employee_id) → employees(employee_id) ON UPDATE CASCADE ON DELETE RESTRICT
- CHECK `ck_orders_completed_consistency`: ((((status)::text = 'completed'::text) = (completed_date IS NOT NULL)))
- CHECK `ck_orders_completed_date`: (((completed_date IS NULL) OR (completed_date >= accepted_date)))
- CHECK `ck_orders_planned_date`: (((planned_date IS NULL) OR (planned_date >= accepted_date)))
- CHECK `ck_orders_status`: (((status)::text = ANY ((ARRAY['accepted'::character varying, 'in_progress'::character varying, 'completed'::character varying, 'cancelled'::character varying])::text[])))

## employees

Сотрудники сервисного центра.

| Поле | Тип | Обязательность | Ключ | Значение по умолчанию | Описание |
|---|---|---|---|---|---|
| `employee_id` | integer | NOT NULL | PK | GENERATED ALWAYS AS IDENTITY | Идентификатор сотрудника (автоинкремент). |
| `full_name` | varchar(150) | NOT NULL | — | — | ФИО сотрудника. |
| `position` | varchar(80) | NOT NULL | — | — | Должность. |
| `phone` | varchar(20) | NOT NULL | UNIQUE | — | Телефон (уникален). |
| `hired_at` | date | NOT NULL | — | CURRENT_DATE | Дата приёма на работу. |

Ограничения таблицы:

- PRIMARY KEY `pk_employees` (employee_id)
- UNIQUE `uq_employees_phone` (phone)
- CHECK `ck_employees_full_name`: ((length(btrim((full_name)::text)) > 0))

## order_items

Позиции заказов — таблица связи многие-ко-многим между заказами и услугами.

| Поле | Тип | Обязательность | Ключ | Значение по умолчанию | Описание |
|---|---|---|---|---|---|
| `order_id` | integer | NOT NULL | PK, FK → repair_orders.order_id | — | Заказ — ссылка на repair_orders (часть составного первичного ключа). |
| `service_id` | integer | NOT NULL | PK, FK → services.service_id | — | Услуга — ссылка на services (часть составного первичного ключа). |
| `quantity` | integer | NOT NULL | — | 1 | Количество, строго больше нуля. |
| `unit_price` | numeric(10,2) | NOT NULL | — | — | Стоимость единицы услуги на момент оформления заказа, не отрицательная. |

Ограничения таблицы:

- PRIMARY KEY `pk_order_items` (order_id, service_id)
- FOREIGN KEY `fk_items_order` (order_id) → repair_orders(order_id) ON UPDATE CASCADE ON DELETE CASCADE
- FOREIGN KEY `fk_items_service` (service_id) → services(service_id) ON UPDATE CASCADE ON DELETE RESTRICT
- CHECK `ck_items_quantity`: ((quantity > 0))
- CHECK `ck_items_unit_price`: ((unit_price >= (0)::numeric))

## services

Каталог услуг с текущей стоимостью.

| Поле | Тип | Обязательность | Ключ | Значение по умолчанию | Описание |
|---|---|---|---|---|---|
| `service_id` | integer | NOT NULL | PK | GENERATED ALWAYS AS IDENTITY | Идентификатор услуги (автоинкремент). |
| `service_name` | varchar(120) | NOT NULL | UNIQUE | — | Наименование услуги (уникально). |
| `price` | numeric(10,2) | NOT NULL | — | — | Текущая стоимость услуги, не отрицательная. |

Ограничения таблицы:

- PRIMARY KEY `pk_services` (service_id)
- UNIQUE `uq_services_name` (service_name)
- CHECK `ck_services_price`: ((price >= (0)::numeric))

## Связи

| Родительская таблица | Дочерняя таблица | Кратность | Обязательность | Удаление родителя |
|---|---|---|---|---|
| clients | devices | 1 : N | у устройства обязательно есть клиент | RESTRICT |
| devices | repair_orders | 1 : N | у заказа обязательно есть устройство | RESTRICT |
| employees | repair_orders | 1 : N | у заказа обязательно есть ответственный сотрудник | RESTRICT |
| repair_orders | order_items | 1 : N | позиция принадлежит заказу | CASCADE |
| services | order_items | 1 : N | позиция ссылается на услугу | RESTRICT |
| repair_orders — services | через order_items | M : N | заказ содержит несколько услуг, услуга входит в разные заказы | — |

Изменение первичных ключей распространяется на дочерние таблицы (ON UPDATE CASCADE).

## Нормализация

Все таблицы приведены к третьей нормальной форме: поля атомарны, неключевые атрибуты зависят только от первичного ключа. Данные клиента хранятся в `clients`, устройства — в `devices`, сотрудника — в `employees`, услуги — в `services`. Общая стоимость заказа не хранится, а вычисляется по позициям (`quantity * unit_price`). Поле `unit_price` в `order_items` намеренно хранит стоимость услуги на момент оформления заказа (по ТЗ) и не является нарушением 3НФ: при изменении цены в каталоге уже оформленные заказы не меняются.
