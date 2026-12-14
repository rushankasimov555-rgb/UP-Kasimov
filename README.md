# УП 11.01. База данных сервисного центра (PostgreSQL)

Проектирование и реализация реляционной базы данных сервисного центра: учёт клиентов, устройств, сотрудников, услуг и заказов на ремонт.

## Предметная область

Сервисный центр принимает на ремонт устройства клиентов (у клиента может быть несколько устройств). На каждое устройство может быть оформлено несколько заказов в разные даты. Заказ имеет дату приёма, плановую дату завершения (если известна), статус (принят, выполняется, завершён, отменён), ответственного сотрудника и, для завершённого заказа, фактическую дату завершения. В заказ входят услуги из каталога с количеством и стоимостью на момент оформления (связь многие-ко-многим через позиции заказа). Стоимость заказа вычисляется по позициям.

## Параметры

| Параметр | Значение |
|---|---|
| СУБД | PostgreSQL; требуется версия 12 или новее (проверено на PostgreSQL 16.16) |
| База данных | `service_center_db` |
| Схема | `service_center` |
| Кодировка | UTF8 (кластер должен быть создан с UTF8) |
| Роли приложения | `sc_operator`, `sc_observer` (создаются скриптом `sql/08_roles.sql`) |
| Владелец базы и объектов | роль, под которой выполняются скрипты 01–08 |
| Параметры подключения | `host=localhost port=5432`, база `service_center_db`; пароли в материалах не публикуются |

## Структура проекта

```
UP_11_01_Фамилия/
├── README.md
├── design/        erd.pdf, data_dictionary.md
├── sql/           01_create_database.sql … 08_roles.sql
├── evidence/      plans_before.txt, plans_after.txt, acceptance.md
├── backup/        database.dump
└── report/
```

## Необходимые полномочия

Скрипты выполняются под ролью с правами `CREATEDB` и `CREATEROLE` (или суперпользователем) либо под контролем администратора сервера. Эта роль становится владельцем базы и объектов и используется только для администрирования. Скрипт 01 выполняется в подключении к служебной базе (`postgres`) вне транзакции; скрипты 02–08 — в подключении к `service_center_db`.

## Развёртывание с нуля

Команды выполняются из каталога проекта. Если параметры подключения отличаются, добавьте `-h`, `-p`, `-U`.

```\
sudo service postgresql start
sudo su - postgres
createdb service_center_db
cd /workspaces/UP_11_Kasimov
psql -d postgres          -f sql/01_create_database.sql
psql -d service_center_db -f sql/02_schema.sql
psql -d service_center_db -f sql/03_seed.sql
psql -d service_center_db -f sql/04_queries.sql
psql -d service_center_db -f sql/05_dml_transactions.sql
psql -d service_center_db -f sql/06_benchmark_data.sql
psql -d service_center_db -f sql/07_indexes.sql
psql -d service_center_db -f sql/08_roles.sql
```

Порядок обязателен. Назначение файлов:

| Файл | Содержание |
|---|---|
| `01_create_database.sql` | `CREATE DATABASE service_center_db` |
| `02_schema.sql` | схема, 6 таблиц, ключи и ограничения |
| `03_seed.sql` | основной набор: 20 клиентов, 30 устройств, 5 сотрудников, 10 услуг, 50 заказов, 119 позиций |
| `04_queries.sql` | запросы Q01–Q10, у каждого комментарий о назначении |
| `05_dml_transactions.sql` | D01–D04: транзакции с COMMIT и ROLLBACK, изменение и удаление тестовых записей |
| `06_benchmark_data.sql` | нагрузочный набор: 12 000 заказов (всего 12 051), 24 122 позиции, `ANALYZE` |
| `07_indexes.sql` | индексы I01–I03, `ANALYZE` |
| `08_roles.sql` | роли, права, `REVOKE` для PUBLIC |

Скрипты не идемпотентны: они рассчитаны на новую пустую базу и не удаляют существующие базы. Запросы выборки в `04_queries.sql` выполняются на основном наборе, до загрузки нагрузочных данных. Даты основного набора заданы относительно `CURRENT_DATE`.

Тестовые записи, оставшиеся в базе после `05_dml_transactions.sql`: заказ с пометкой `[ТЕСТ D01]` (создан в D01, завершён в D02). Тестовый заказ D03 удаляется в самом скрипте.

## Запросы Q01–Q10

Выполняются файлом `sql/04_queries.sql`. Q01 — активные заказы за период, Q02 — поиск по части имени, Q03 — заказы с клиентом, устройством и сотрудником, Q04 — клиенты с числом заказов (LEFT JOIN), Q05 — стоимость заказов, Q06 — сотрудники с числом завершённых заказов (HAVING), Q07 — заказы дороже средней стоимости (CTE), Q08 — просроченные незавершённые заказы, Q09 — самые востребованные услуги (LIMIT), Q10 — сводка за месяц (FILTER).

## Индексы и замеры

Индексы: `idx_repair_orders_device_id` (I01, поле внешнего ключа `device_id`; запросы Q03, Q04, P1), `idx_repair_orders_accepted_date` (I02, поле даты; запросы Q01, Q10), `idx_repair_orders_status_planned_date` (I03, составной по `status, planned_date`; запросы Q08, P2).

Замеры выполняются на нагрузочном наборе после `ANALYZE`, до и после `07_indexes.sql`, с командой `EXPLAIN (ANALYZE, BUFFERS)`. Настройки планировщика не изменяются. Запросы сравнения:

```sql
-- P1. Заказы устройства и стоимость каждого заказа
SELECT o.order_id, o.accepted_date, o.status, COALESCE(SUM(i.quantity * i.unit_price), 0) AS total_cost
FROM repair_orders o
LEFT JOIN order_items i ON i.order_id = o.order_id
WHERE o.device_id = 1500
GROUP BY o.order_id, o.accepted_date, o.status
ORDER BY o.accepted_date, o.order_id;

-- P2. Заказы в статусе in_progress с плановой датой в диапазоне
SELECT order_id, device_id, planned_date
FROM repair_orders
WHERE status = 'in_progress' AND planned_date BETWEEN DATE '2025-03-01' AND DATE '2025-03-14'
ORDER BY planned_date, order_id;
```

Для замера перед запросом выполняется `SET search_path TO service_center;`, перед запросом ставится `EXPLAIN (ANALYZE, BUFFERS)`. Результаты: `evidence/plans_before.txt`, `evidence/plans_after.txt`.

## Роли и пароли

Скрипт `08_roles.sql` создаёт роли `sc_operator` и `sc_observer` без паролей и без повышенных привилегий. Безопасный порядок назначения паролей: после выполнения скрипта подключиться под владельцем и задать пароли локально в интерактивном режиме (ввод не отображается и не попадает в файлы):

```
psql -d service_center_db
\password sc_operator
\password sc_observer
```

Пароли не хранятся в SQL-файлах, README, резервной копии и скриншотах.

Матрица прав:

| Объект | Владелец | `sc_operator` | `sc_observer` |
|---|---|---|---|
| База, подключение | да | CONNECT | CONNECT |
| Схема `service_center` | да | USAGE | USAGE |
| `clients`, `devices`, `employees`, `services` | все права | SELECT | SELECT |
| `repair_orders`, `order_items` | все права | SELECT, INSERT, UPDATE | SELECT |
| Последовательность `repair_orders_order_id_seq` | да | USAGE | — |
| DELETE, DDL, управление ролями | да | нет | нет |

У PUBLIC отозваны все права на базу, схему `public` и схему `service_center`. Проверки разрешённых и запрещённых операций выполнены отдельными подключениями под каждой ролью, результаты — в `evidence/acceptance.md`.

## Резервное копирование и восстановление

Резервная копия структуры и данных — `backup/database.dump` (формат custom, без владельцев и прав, чтобы дамп применялся на другом экземпляре независимо от набора ролей). Создана командой:

```
pg_dump -Fc --no-owner --no-acl -d service_center_db -f backup/database.dump
```

Восстановление в отдельную тестовую базу (оригинал не затрагивается), нужно право `CREATEDB`:

```
psql -d postgres -c "CREATE DATABASE service_center_db_restore"
pg_restore --no-owner --no-acl -d service_center_db_restore backup/database.dump
```

Права доступа в дамп не входят. На другом экземпляре после восстановления выполняется `sql/08_roles.sql` (под ролью с `CREATEROLE`, база должна называться `service_center_db`). Если роли `sc_operator` и `sc_observer` на сервере уже существуют, выполняется только часть скрипта, начиная с `REVOKE ALL ON DATABASE`. После восстановления сверяются таблицы, число записей, индексы и ограничения (запрос сверки — в `evidence/acceptance.md`, проверка A12).

## Проверка приёмки

Результаты проверок A01–A13, включая негативные проверки ограничений и прав с сообщениями PostgreSQL, — `evidence/acceptance.md`.
