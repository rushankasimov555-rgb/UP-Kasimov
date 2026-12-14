# Протокол проверок и критерии приёмки A01–A13

Проверки выполнены на PostgreSQL 16.16 (локальный экземпляр, 08–13.12.2026) на базе `service_center_db`, развёрнутой с нуля скриптами `sql/01`–`sql/08` (перед развёртыванием база и роли удалены; все скрипты выполнены с `ON_ERROR_STOP` без ошибок). Все данные вымышленные. Пароли в материалах не приводятся.

## Таблица результатов проверок

| Код | Действие | Ожидаемый результат | Фактический результат | Статус | Подтверждение |
|---|---|---|---|---|---|
| A01 | Сверка ER-диаграммы и словаря с фактической схемой | Совпадают со схемой БД | Словарь и диаграмма сформированы по системному каталогу БД: 6 таблиц, 5 внешних ключей, 6 первичных, 5 UNIQUE, 9 CHECK | пройден | `design/erd.pdf`, `design/data_dictionary.md`, раздел A12 |
| A02 | Развёртывание с нуля скриптами 01–08, подсчёт таблиц | База и схема созданы; не менее 6 связанных таблиц | Созданы база, схема и 6 таблиц, связи 1:N и M:N (`order_items`); скрипты выполнены без ошибок | пройден | `sql/01_create_database.sql`, `sql/02_schema.sql`, раздел A12 |
| A03 | Добавление записей с несуществующими внешними ключами; удаление клиента с устройствами | Отказ по внешнему ключу | 6 из 6 операций отклонены (`violates foreign key constraint`) | пройден | раздел «Негативные проверки A03, A04» |
| A04 | Дубликаты уникальных значений, нарушение CHECK, пропуск обязательных полей | Отказ | 13 из 13 операций отклонены (UNIQUE, CHECK, NOT NULL, PRIMARY KEY) | пройден | раздел «Негативные проверки A03, A04» |
| A05 | Подсчёт записей основного и нагрузочного наборов | Основной: 20/30/5/10/50/100+; нагрузочный: 10 000+ заказов | Основной: 20 клиентов, 30 устройств, 5 сотрудников, 10 услуг, 50 заказов, 119 позиций; после нагрузочного набора: 1020 клиентов, 2030 устройств, 12 051 заказ, 24 122 позиции | пройден | раздел «A05» |
| A06 | Выполнение Q01–Q10 | Корректные содержательные результаты | Все запросы выполнены; число строк: Q01 9, Q02 7, Q03 50, Q04 20, Q05 50, Q06 4, Q07 22, Q08 11, Q09 5, Q10 1 | пройден | `sql/04_queries.sql`, раздел «A06» |
| A07 | D01 (заказ и позиции в одной транзакции), D02, D03 | Атомарное создание; корректные изменение и удаление | D01: заказ и 3 позиции сохранены COMMIT; D02: статус `completed` с датой завершения; D03: тестовый заказ и его позиция удалены | пройден | `sql/05_dml_transactions.sql`, раздел «A07, A08» |
| A08 | D04: изменение в транзакции и ROLLBACK | Изменение отменено | Внутри транзакции статус `cancelled`, после ROLLBACK снова `completed` | пройден | раздел «A07, A08» |
| A09 | Индексы I01–I03; планы P1 и P2 до и после | 3 индекса; 2 сравнения планов; результаты совпадают | Созданы 3 индекса; 4 плана сохранены; число строк и md5 результатов до и после совпадают | пройден | `sql/07_indexes.sql`, `evidence/plans_before.txt`, `evidence/plans_after.txt`, раздел «A09» |
| A10 | Проверки под ролью `sc_operator` отдельным подключением | Чтение, INSERT/UPDATE заказов и позиций; остальное запрещено | Разрешённые операции выполнены; 14 запрещённых отклонены (`permission denied`, `must be owner`) | пройден | раздел «A10, A11» |
| A11 | Проверки под ролью `sc_observer` отдельным подключением | Только чтение | Чтение выполнено; 9 запрещённых операций отклонены | пройден | раздел «A10, A11» |
| A12 | Резервная копия, восстановление в отдельную базу, сверка | Структура, индексы, ограничения, число записей совпадают | Дамп восстановлен в `service_center_db_restore`; число записей, md5 данных, определения индексов и состав ограничений совпадают | пройден | `backup/database.dump`, раздел «A12» |
| A13 | Воспроизводимость комплекта, отсутствие секретов, наличие итогового отчёта | Комплект воспроизводим; секретов нет; отчёт сдан | Техническая часть: скрипты выполнены на чистой базе без ошибок, паролей в материалах нет. Наличие итогового отчёта отметить после 12.12.2026 | техническая часть пройдена; отчёт — отметить позже | `README.md`, все материалы проекта |

## Негативные проверки A03, A04

Проверки выполнены отдельными операторами под ролью-владельцем вне основного сценария развёртывания. Каждая операция отклонена, данные не изменены. Ниже — оператор и сообщение PostgreSQL.

**A03. Заказ с несуществующим устройством**

```sql
INSERT INTO repair_orders (device_id, employee_id) VALUES (999999, 1);
```
```
ERROR:  insert or update on table "repair_orders" violates foreign key constraint "fk_orders_device"
DETAIL:  Key (device_id)=(999999) is not present in table "devices".
```

**A03. Заказ с несуществующим сотрудником**

```sql
INSERT INTO repair_orders (device_id, employee_id) VALUES (1, 999999);
```
```
ERROR:  insert or update on table "repair_orders" violates foreign key constraint "fk_orders_employee"
DETAIL:  Key (employee_id)=(999999) is not present in table "employees".
```

**A03. Устройство с несуществующим клиентом**

```sql
INSERT INTO devices (client_id, device_type, brand) VALUES (999999, 'Смартфон', 'Test');
```
```
ERROR:  insert or update on table "devices" violates foreign key constraint "fk_devices_client"
DETAIL:  Key (client_id)=(999999) is not present in table "clients".
```

**A03. Позиция с несуществующим заказом**

```sql
INSERT INTO order_items (order_id, service_id, quantity, unit_price) VALUES (999999, 1, 1, 100);
```
```
ERROR:  insert or update on table "order_items" violates foreign key constraint "fk_items_order"
DETAIL:  Key (order_id)=(999999) is not present in table "repair_orders".
```

**A03. Позиция с несуществующей услугой**

```sql
INSERT INTO order_items (order_id, service_id, quantity, unit_price) VALUES (1, 999999, 1, 100);
```
```
ERROR:  insert or update on table "order_items" violates foreign key constraint "fk_items_service"
DETAIL:  Key (service_id)=(999999) is not present in table "services".
```

**A03. Удаление клиента, у которого есть устройства (ON DELETE RESTRICT)**

```sql
DELETE FROM clients WHERE client_id = 1;
```
```
ERROR:  update or delete on table "clients" violates foreign key constraint "fk_devices_client" on table "devices"
DETAIL:  Key (client_id)=(1) is still referenced from table "devices".
```

**A04. Дубликат уникального телефона клиента**

```sql
INSERT INTO clients (full_name, phone) VALUES ('Тест Дубликат', '+7-900-100-00-01');
```
```
ERROR:  duplicate key value violates unique constraint "uq_clients_phone"
DETAIL:  Key (phone)=(+7-900-100-00-01) already exists.
```

**A04. Дубликат наименования услуги**

```sql
INSERT INTO services (service_name, price) VALUES ('Замена экрана', 100);
```
```
ERROR:  duplicate key value violates unique constraint "uq_services_name"
DETAIL:  Key (service_name)=(Замена экрана) already exists.
```

**A04. CHECK: отрицательная цена услуги**

```sql
INSERT INTO services (service_name, price) VALUES ('Тестовая услуга', -1);
```
```
ERROR:  new row for relation "services" violates check constraint "ck_services_price"
DETAIL:  Failing row contains (16, Тестовая услуга, -1.00).
```

**A04. CHECK: недопустимый статус заказа**

```sql
INSERT INTO repair_orders (device_id, employee_id, status) VALUES (1, 1, 'unknown');
```
```
ERROR:  new row for relation "repair_orders" violates check constraint "ck_orders_status"
DETAIL:  Failing row contains (12069, 1, 1, 2026-12-13, null, null, unknown, null).
```

**A04. CHECK: плановая дата раньше даты приёма**

```sql
INSERT INTO repair_orders (device_id, employee_id, accepted_date, planned_date) VALUES (1, 1, DATE '2026-12-10', DATE '2026-12-01');
```
```
ERROR:  new row for relation "repair_orders" violates check constraint "ck_orders_planned_date"
DETAIL:  Failing row contains (12070, 1, 1, 2026-12-10, 2026-12-01, null, accepted, null).
```

**A04. CHECK: завершённый заказ без фактической даты завершения**

```sql
INSERT INTO repair_orders (device_id, employee_id, status) VALUES (1, 1, 'completed');
```
```
ERROR:  new row for relation "repair_orders" violates check constraint "ck_orders_completed_consistency"
DETAIL:  Failing row contains (12071, 1, 1, 2026-12-13, null, null, completed, null).
```

**A04. CHECK: фактическая дата завершения у незавершённого заказа**

```sql
INSERT INTO repair_orders (device_id, employee_id, status, completed_date) VALUES (1, 1, 'accepted', CURRENT_DATE);
```
```
ERROR:  new row for relation "repair_orders" violates check constraint "ck_orders_completed_consistency"
DETAIL:  Failing row contains (12072, 1, 1, 2026-12-13, null, 2026-12-13, accepted, null).
```

**A04. CHECK: нулевое количество в позиции**

```sql
INSERT INTO order_items (order_id, service_id, quantity, unit_price) VALUES (1, 1, 0, 100);
```
```
ERROR:  new row for relation "order_items" violates check constraint "ck_items_quantity"
DETAIL:  Failing row contains (1, 1, 0, 100.00).
```

**A04. CHECK: отрицательная цена в позиции**

```sql
INSERT INTO order_items (order_id, service_id, quantity, unit_price) VALUES (1, 1, 1, -5);
```
```
ERROR:  new row for relation "order_items" violates check constraint "ck_items_unit_price"
DETAIL:  Failing row contains (1, 1, 1, -5.00).
```

**A04. Повторная позиция (заказ, услуга) нарушает составной первичный ключ**

```sql
INSERT INTO order_items (order_id, service_id, quantity, unit_price) SELECT order_id, service_id, 1, 1 FROM order_items LIMIT 1;
```
```
ERROR:  duplicate key value violates unique constraint "pk_order_items"
DETAIL:  Key (order_id, service_id)=(1, 4) already exists.
```

**A04. NOT NULL: клиент без имени**

```sql
INSERT INTO clients (full_name, phone) VALUES (NULL, '+7-900-999-99-99');
```
```
ERROR:  null value in column "full_name" of relation "clients" violates not-null constraint
DETAIL:  Failing row contains (1028, null, +7-900-999-99-99, 2026-12-13).
```

**A04. NOT NULL: клиент без телефона**

```sql
INSERT INTO clients (full_name) VALUES ('Тест Без Телефона');
```
```
ERROR:  null value in column "phone" of relation "clients" violates not-null constraint
DETAIL:  Failing row contains (1029, Тест Без Телефона, null, 2026-12-13).
```

**A04. NOT NULL: устройство без клиента**

```sql
INSERT INTO devices (device_type, brand) VALUES ('Смартфон','Test');
```
```
ERROR:  null value in column "client_id" of relation "devices" violates not-null constraint
DETAIL:  Failing row contains (2036, null, Смартфон, Test).
```

## A05. Объём наборов данных

Основной набор (после `sql/03_seed.sql`): 20 клиентов, 30 устройств, 5 сотрудников, 10 услуг, 50 заказов, 119 позиций. Статусы основных заказов: завершён 30, выполняется 10, принят 5, отменён 5; просроченных активных заказов на дату проверки 11. Есть клиенты без заказов (3), сотрудник без заказов (1), клиенты с несколькими устройствами (10), заказы с несколькими услугами (36).

После `sql/06_benchmark_data.sql`: 1020 клиентов, 2030 устройств, 5 сотрудников, 10 услуг, 12 051 заказ (50 основных, 1 тестовый D01, 12 000 нагрузочных), 24 122 позиции. Даты приёма нагрузочных заказов распределены на 900 дней с 2024-01-01, используются все 2030 устройств.

## A06. Результаты запросов Q01–Q10

Полный вывод выполнения `sql/04_queries.sql` на основном наборе данных (даты результатов зависят от даты запуска):

```
SET
 order_id | device_id | employee_id | accepted_date | planned_date |   status    
----------+-----------+-------------+---------------+--------------+-------------
       26 |        19 |           3 | 2026-10-26    | 2026-11-23   | in_progress
       27 |        24 |           4 | 2026-10-28    | 2026-11-11   | in_progress
       28 |         1 |           1 | 2026-10-30    | 2026-11-20   | accepted
       36 |        13 |           1 | 2026-11-15    | 2026-11-29   | in_progress
       37 |        18 |           2 | 2026-11-17    | 2026-12-08   | in_progress
       38 |        23 |           3 | 2026-11-19    | 2026-12-17   | accepted
       46 |         7 |           3 | 2026-12-05    | 2026-12-26   | in_progress
       47 |        12 |           4 | 2026-12-07    | 2027-01-04   | in_progress
       48 |        17 |           1 | 2026-12-09    | 2026-12-23   | accepted
(9 rows)

 entity | id |          name           
--------+----+-------------------------
 client |  1 | Иванов Алексей Петрович
 client |  2 | Петрова Мария Сергеевна
 device |  1 | Смартфон Samsung
 device | 10 | Смартфон Samsung
 device | 11 | Планшет Samsung
 device | 18 | Телевизор Samsung
 device | 22 | Смартфон Samsung
(7 rows)

 order_id | accepted_date |   status    |            client            |   client_phone   |   device_type   |   brand   |          employee          
----------+---------------+-------------+------------------------------+------------------+-----------------+-----------+----------------------------
        1 | 2026-09-06    | completed   | Сидоров Дмитрий Иванович     | +7-900-100-00-03 | Монитор         | LG        | Громов Вадим Сергеевич
        2 | 2026-09-08    | completed   | Смирнов Николай Олегович     | +7-900-100-00-05 | Планшет         | Samsung   | Дорохова Алина Павловна
        3 | 2026-09-10    | completed   | Соколова Ольга Дмитриевна    | +7-900-100-00-08 | Смартфон        | Apple     | Зайцев Роман Андреевич
        4 | 2026-09-12    | completed   | Новикова Татьяна Игоревна    | +7-900-100-00-10 | Принтер         | Canon     | Белов Артём Константинович
        5 | 2026-09-14    | completed   | Лебедев Максим Евгеньевич    | +7-900-100-00-15 | Монитор         | Dell      | Громов Вадим Сергеевич
        6 | 2026-09-16    | in_progress | Петрова Мария Сергеевна      | +7-900-100-00-02 | Смартфон        | Apple     | Дорохова Алина Павловна
        7 | 2026-09-18    | in_progress | Кузнецова Елена Викторовна   | +7-900-100-00-04 | Принтер         | HP        | Зайцев Роман Андреевич
        8 | 2026-09-20    | accepted    | Попова Анна Андреевна        | +7-900-100-00-06 | Смартфон        | Huawei    | Белов Артём Константинович
        9 | 2026-09-22    | cancelled   | Михайлов Павел Александрович | +7-900-100-00-09 | Телевизор       | Samsung   | Громов Вадим Сергеевич
       10 | 2026-09-24    | completed   | Морозова Екатерина Павловна  | +7-900-100-00-12 | Планшет         | Lenovo    | Дорохова Алина Павловна
       11 | 2026-09-26    | completed   | Егоров Виктор Степанович     | +7-900-100-00-17 | Смартфон        | Honor     | Зайцев Роман Андреевич
       12 | 2026-09-28    | completed   | Сидоров Дмитрий Иванович     | +7-900-100-00-03 | Ноутбук         | ASUS      | Белов Артём Константинович
       13 | 2026-09-30    | completed   | Смирнов Николай Олегович     | +7-900-100-00-05 | Смартфон        | Samsung   | Громов Вадим Сергеевич
       14 | 2026-10-02    | completed   | Васильев Игорь Николаевич    | +7-900-100-00-07 | Игровая консоль | Sony      | Дорохова Алина Павловна
       15 | 2026-10-04    | completed   | Новикова Татьяна Игоревна    | +7-900-100-00-10 | Ноутбук         | Dell      | Зайцев Роман Андреевич
       16 | 2026-10-06    | in_progress | Алексеева Наталья Юрьевна    | +7-900-100-00-14 | Смартфон        | Apple     | Белов Артём Константинович
       17 | 2026-10-08    | in_progress | Иванов Алексей Петрович      | +7-900-100-00-01 | Ноутбук         | Lenovo    | Громов Вадим Сергеевич
       18 | 2026-10-10    | accepted    | Кузнецова Елена Викторовна   | +7-900-100-00-04 | Смартфон        | Xiaomi    | Дорохова Алина Павловна
       19 | 2026-10-12    | cancelled   | Попова Анна Андреевна        | +7-900-100-00-06 | Телевизор       | Sony      | Зайцев Роман Андреевич
       20 | 2026-10-14    | completed   | Соколова Ольга Дмитриевна    | +7-900-100-00-08 | Ноутбук         | Apple     | Белов Артём Константинович
       21 | 2026-10-16    | completed   | Фёдоров Сергей Васильевич    | +7-900-100-00-11 | Смартфон        | Samsung   | Громов Вадим Сергеевич
       22 | 2026-10-18    | completed   | Семенова Ирина Борисовна     | +7-900-100-00-16 | Игровая консоль | Microsoft | Дорохова Алина Павловна
       23 | 2026-10-20    | completed   | Петрова Мария Сергеевна      | +7-900-100-00-02 | Планшет         | Apple     | Зайцев Роман Андреевич
       24 | 2026-10-22    | completed   | Смирнов Николай Олегович     | +7-900-100-00-05 | Ноутбук         | HP        | Белов Артём Константинович
       25 | 2026-10-24    | completed   | Васильев Игорь Николаевич    | +7-900-100-00-07 | Ноутбук         | Acer      | Громов Вадим Сергеевич
       26 | 2026-10-26    | in_progress | Михайлов Павел Александрович | +7-900-100-00-09 | Смартфон        | Xiaomi    | Дорохова Алина Павловна
       27 | 2026-10-28    | in_progress | Волков Андрей Дмитриевич     | +7-900-100-00-13 | Ноутбук         | MSI       | Зайцев Роман Андреевич
       28 | 2026-10-30    | accepted    | Иванов Алексей Петрович      | +7-900-100-00-01 | Смартфон        | Samsung   | Белов Артём Константинович
       29 | 2026-11-01    | cancelled   | Сидоров Дмитрий Иванович     | +7-900-100-00-03 | Монитор         | LG        | Громов Вадим Сергеевич
       30 | 2026-11-03    | completed   | Смирнов Николай Олегович     | +7-900-100-00-05 | Планшет         | Samsung   | Дорохова Алина Павловна
       31 | 2026-11-05    | completed   | Соколова Ольга Дмитриевна    | +7-900-100-00-08 | Смартфон        | Apple     | Зайцев Роман Андреевич
       32 | 2026-11-07    | completed   | Новикова Татьяна Игоревна    | +7-900-100-00-10 | Принтер         | Canon     | Белов Артём Константинович
       33 | 2026-11-09    | completed   | Лебедев Максим Евгеньевич    | +7-900-100-00-15 | Монитор         | Dell      | Громов Вадим Сергеевич
       34 | 2026-11-11    | completed   | Петрова Мария Сергеевна      | +7-900-100-00-02 | Смартфон        | Apple     | Дорохова Алина Павловна
       35 | 2026-11-13    | completed   | Кузнецова Елена Викторовна   | +7-900-100-00-04 | Принтер         | HP        | Зайцев Роман Андреевич
       36 | 2026-11-15    | in_progress | Попова Анна Андреевна        | +7-900-100-00-06 | Смартфон        | Huawei    | Белов Артём Константинович
       37 | 2026-11-17    | in_progress | Михайлов Павел Александрович | +7-900-100-00-09 | Телевизор       | Samsung   | Громов Вадим Сергеевич
       38 | 2026-11-19    | accepted    | Морозова Екатерина Павловна  | +7-900-100-00-12 | Планшет         | Lenovo    | Дорохова Алина Павловна
       39 | 2026-11-21    | cancelled   | Егоров Виктор Степанович     | +7-900-100-00-17 | Смартфон        | Honor     | Зайцев Роман Андреевич
       40 | 2026-11-23    | completed   | Сидоров Дмитрий Иванович     | +7-900-100-00-03 | Ноутбук         | ASUS      | Белов Артём Константинович
       41 | 2026-11-25    | completed   | Смирнов Николай Олегович     | +7-900-100-00-05 | Смартфон        | Samsung   | Громов Вадим Сергеевич
       42 | 2026-11-27    | completed   | Васильев Игорь Николаевич    | +7-900-100-00-07 | Игровая консоль | Sony      | Дорохова Алина Павловна
       43 | 2026-11-29    | completed   | Новикова Татьяна Игоревна    | +7-900-100-00-10 | Ноутбук         | Dell      | Зайцев Роман Андреевич
       44 | 2026-12-01    | completed   | Алексеева Наталья Юрьевна    | +7-900-100-00-14 | Смартфон        | Apple     | Белов Артём Константинович
       45 | 2026-12-03    | completed   | Иванов Алексей Петрович      | +7-900-100-00-01 | Ноутбук         | Lenovo    | Громов Вадим Сергеевич
       46 | 2026-12-05    | in_progress | Кузнецова Елена Викторовна   | +7-900-100-00-04 | Смартфон        | Xiaomi    | Дорохова Алина Павловна
       47 | 2026-12-07    | in_progress | Попова Анна Андреевна        | +7-900-100-00-06 | Телевизор       | Sony      | Зайцев Роман Андреевич
       48 | 2026-12-09    | accepted    | Соколова Ольга Дмитриевна    | +7-900-100-00-08 | Ноутбук         | Apple     | Белов Артём Константинович
       49 | 2026-12-11    | cancelled   | Фёдоров Сергей Васильевич    | +7-900-100-00-11 | Смартфон        | Samsung   | Громов Вадим Сергеевич
       50 | 2026-12-13    | completed   | Семенова Ирина Борисовна     | +7-900-100-00-16 | Игровая консоль | Microsoft | Дорохова Алина Павловна
(50 rows)

 client_id |          full_name           | orders_count 
-----------+------------------------------+--------------
         5 | Смирнов Николай Олегович     |            5
         3 | Сидоров Дмитрий Иванович     |            4
         4 | Кузнецова Елена Викторовна   |            4
         6 | Попова Анна Андреевна        |            4
         8 | Соколова Ольга Дмитриевна    |            4
        10 | Новикова Татьяна Игоревна    |            4
         1 | Иванов Алексей Петрович      |            3
         2 | Петрова Мария Сергеевна      |            3
         7 | Васильев Игорь Николаевич    |            3
         9 | Михайлов Павел Александрович |            3
        11 | Фёдоров Сергей Васильевич    |            2
        12 | Морозова Екатерина Павловна  |            2
        14 | Алексеева Наталья Юрьевна    |            2
        15 | Лебедев Максим Евгеньевич    |            2
        16 | Семенова Ирина Борисовна     |            2
        17 | Егоров Виктор Степанович     |            2
        13 | Волков Андрей Дмитриевич     |            1
        18 | Павлова Светлана Романовна   |            0
        19 | Козлов Денис Анатольевич     |            0
        20 | Орлова Юлия Михайловна       |            0
(20 rows)

 order_id |   status    | total_cost 
----------+-------------+------------
        1 | completed   |    7020.00
        2 | completed   |   11520.00
        3 | completed   |   13590.00
        4 | completed   |    3960.00
        5 | completed   |    6570.00
        6 | in_progress |   19260.00
        7 | in_progress |   16830.00
        8 | accepted    |    2430.00
        9 | cancelled   |          0
       10 | completed   |    9180.00
       11 | completed   |   17010.00
       12 | completed   |    3150.00
       13 | completed   |    8280.00
       14 | completed   |    9990.00
       15 | completed   |   11250.00
       16 | in_progress |   11700.00
       17 | in_progress |   13500.00
       18 | accepted    |   18450.00
       19 | cancelled   |          0
       20 | completed   |    1500.00
       21 | completed   |    4800.00
       22 | completed   |    9400.00
       23 | completed   |   26700.00
       24 | completed   |    2200.00
       25 | completed   |   11400.00
       26 | in_progress |   28700.00
       27 | in_progress |   17100.00
       28 | accepted    |    1800.00
       29 | cancelled   |    9900.00
       30 | completed   |   21800.00
       31 | completed   |   15300.00
       32 | completed   |   10500.00
       33 | completed   |    5200.00
       34 | completed   |   15400.00
       35 | completed   |   15100.00
       36 | in_progress |    6500.00
       37 | in_progress |   13500.00
       38 | accepted    |   13600.00
       39 | cancelled   |   18100.00
       40 | completed   |    1000.00
       41 | completed   |    5400.00
       42 | completed   |    7200.00
       43 | completed   |   20000.00
       44 | completed   |    6600.00
       45 | completed   |    7100.00
       46 | in_progress |   23100.00
       47 | in_progress |   24200.00
       48 | accepted    |     900.00
       49 | cancelled   |   17100.00
       50 | completed   |   15400.00
(50 rows)

 employee_id |         full_name          | completed_orders 
-------------+----------------------------+------------------
           2 | Громов Вадим Сергеевич     |                8
           3 | Дорохова Алина Павловна    |                8
           1 | Белов Артём Константинович |                7
           4 | Зайцев Роман Андреевич     |                7
(4 rows)

 order_id | total_cost 
----------+------------
       26 |   28700.00
       23 |   26700.00
       47 |   24200.00
       46 |   23100.00
       30 |   21800.00
       43 |   20000.00
        6 |   19260.00
       18 |   18450.00
       39 |   18100.00
       27 |   17100.00
       49 |   17100.00
       11 |   17010.00
        7 |   16830.00
       34 |   15400.00
       50 |   15400.00
       31 |   15300.00
       35 |   15100.00
       38 |   13600.00
        3 |   13590.00
       17 |   13500.00
       37 |   13500.00
       16 |   11700.00
(22 rows)

 order_id | device_id | employee_id | planned_date |   status    | days_overdue 
----------+-----------+-------------+--------------+-------------+--------------
        6 |         3 |           3 | 2026-09-30   | in_progress |           74
        7 |         8 |           4 | 2026-10-09   | in_progress |           65
        8 |        13 |           1 | 2026-10-18   | accepted    |           56
       18 |         7 |           3 | 2026-10-24   | accepted    |           50
       16 |        25 |           1 | 2026-10-27   | in_progress |           47
       17 |         2 |           2 | 2026-11-05   | in_progress |           38
       27 |        24 |           4 | 2026-11-11   | in_progress |           32
       28 |         1 |           1 | 2026-11-20   | accepted    |           23
       26 |        19 |           3 | 2026-11-23   | in_progress |           20
       36 |        13 |           1 | 2026-11-29   | in_progress |           14
       37 |        18 |           2 | 2026-12-08   | in_progress |            5
(11 rows)

 service_id |            service_name            | orders_count | total_quantity 
------------+------------------------------------+--------------+----------------
          4 | Чистка от пыли и загрязнений       |           15 |             33
          6 | Переустановка операционной системы |           13 |             28
          2 | Замена экрана                      |           13 |             26
          8 | Замена разъёма зарядки             |           13 |             26
         10 | Замена клавиатуры                  |           14 |             25
(5 rows)

 month_start | orders_total | accepted | in_progress | completed | cancelled | completed_cost 
-------------+--------------+----------+-------------+-----------+-----------+----------------
 2026-11-01  |           15 |        1 |           2 |        10 |         2 |      116900.00
(1 row)
```

## A07, A08. Транзакции D01–D04

Вывод выполнения `sql/05_dml_transactions.sql`:

```
SET
BEGIN
INSERT 0 3
COMMIT
 order_id |  status  | problem_description | service_id | quantity | unit_price 
----------+----------+---------------------+------------+----------+------------
       51 | accepted | [ТЕСТ D01]          |          1 |        1 |     500.00
       51 | accepted | [ТЕСТ D01]          |          2 |        1 |    4500.00
       51 | accepted | [ТЕСТ D01]          |          4 |        2 |    1200.00
(3 rows)

BEGIN
UPDATE 1
UPDATE 1
COMMIT
 order_id |  status   | accepted_date | planned_date | completed_date 
----------+-----------+---------------+--------------+----------------
       51 | completed | 2026-12-13    | 2026-12-18   | 2026-12-13
(1 row)

BEGIN
INSERT 0 1
COMMIT
 test_orders | test_items 
-------------+------------
           1 |          1
(1 row)

BEGIN
DELETE 1
DELETE 1
COMMIT
 test_orders | test_items 
-------------+------------
           0 |          0
(1 row)

 order_id |  status   | before_change 
----------+-----------+---------------
       51 | completed | 2026-12-13
(1 row)

BEGIN
UPDATE 1
 order_id |  status   | inside_transaction 
----------+-----------+--------------------
       51 | cancelled | 
(1 row)

ROLLBACK
 order_id |  status   | after_rollback 
----------+-----------+----------------
       51 | completed | 2026-12-13
(1 row)
```

## A09. Сравнение планов до и после индексов

Нагрузочный набор: 12 051 заказ. Перед замерами выполнен `ANALYZE`. Планы — `evidence/plans_before.txt` и `evidence/plans_after.txt` (каждый запрос выполнялся дважды, сохранён второй результат). Результаты выборки до и после совпадают (P1: 6 строк, md5 `bc8b918f8c33710dcefe37084d6c7920`; P2: 13 строк, md5 `03208f0a20b04ad705d9f5417803e4c3`).

| Запрос | Индекс | План до | План после | Время выполнения до / после | Буферы (shared hit) до / после |
|---|---|---|---|---|---|
| P1 — заказы устройства 1500 | I01 `idx_repair_orders_device_id` | Seq Scan по `repair_orders`, отброшено 12 045 строк | Bitmap Index Scan по I01 + Bitmap Heap Scan | 0.790 мс / 0.175 мс | 185 / 38 |
| P2 — `in_progress` с плановой датой в диапазоне | I03 `idx_repair_orders_status_planned_date` | Seq Scan, отброшено 12 038 строк | Bitmap Index Scan по I03 + Bitmap Heap Scan | 0.871 мс / 0.108 мс | 161 / 21 |

Пояснение. Без индексов планировщик читает все 155 страниц таблицы `repair_orders` и фильтрует 12 051 строку ради 6 и 13 строк результата. После создания индексов он читает только нужные страницы индекса и таблицы, поэтому число обращений к буферам снизилось (185 → 38 и 161 → 21), а время выполнения сократилось. Абсолютные значения малы, так как таблица небольшая и целиком находится в кэше; разница растёт с размером таблицы. Время планирования после создания индексов немного выше (больше вариантов плана), на общий результат это не влияет. Настройки планировщика не изменялись, последовательное сканирование не отключалось.

Индекс I02 `idx_repair_orders_accepted_date` обоснован запросами Q01 и Q10 (отбор заказов за период по дате приёма): для запроса Q01 на нагрузочном наборе планировщик использует его через Bitmap Index Scan. I01 и I03 не дублируют индексы первичных ключей и UNIQUE-ограничений (составной ключ `pk_order_items` начинается с `order_id`).

## A10, A11. Роли и права

Роли `sc_operator` и `sc_observer` созданы командами CREATE ROLE в `sql/08_roles.sql`, права назначены через GRANT и REVOKE. Проверки выполнены отдельными подключениями под каждой ролью (`psql -h 127.0.0.1 -U <роль>`); пароли заданы локально командой ALTER ROLE и в материалы не включены. Разрешённые операции оператора, связанные с изменением данных, выполнены в транзакции и отменены ROLLBACK, чтобы не менять основной набор.

**A10. Разрешённые операции оператора (INSERT/UPDATE заказов и позиций выполнены в транзакции и отменены ROLLBACK)** (роль: `sc_operator`)

```sql
BEGIN;
SELECT count(*) AS clients FROM clients;
SELECT count(*) AS devices FROM devices;
SELECT count(*) AS employees FROM employees;
SELECT count(*) AS services FROM services;
SELECT count(*) AS repair_orders FROM repair_orders;
SELECT count(*) AS order_items FROM order_items;
INSERT INTO repair_orders (device_id, employee_id, problem_description) VALUES (3, 2, '[ТЕСТ A10]') RETURNING order_id, status;
INSERT INTO order_items (order_id, service_id, quantity, unit_price) SELECT order_id, 1, 1, 500 FROM repair_orders WHERE problem_description = '[ТЕСТ A10]';
UPDATE repair_orders SET status = 'in_progress' WHERE problem_description = '[ТЕСТ A10]';
UPDATE order_items SET quantity = 2 WHERE order_id IN (SELECT order_id FROM repair_orders WHERE problem_description = '[ТЕСТ A10]');
SELECT order_id, status FROM repair_orders WHERE problem_description = '[ТЕСТ A10]';
ROLLBACK;
SELECT count(*) AS test_rows_left FROM repair_orders WHERE problem_description = '[ТЕСТ A10]';
```
```
BEGIN
 clients 
---------
    1020
(1 row)

 devices 
---------
    2030
(1 row)

 employees 
-----------
         5
(1 row)

 services 
----------
       10
(1 row)

 repair_orders 
---------------
         12051
(1 row)

 order_items 
-------------
       24122
(1 row)

 order_id |  status  
----------+----------
    12073 | accepted
(1 row)

INSERT 0 1
INSERT 0 1
UPDATE 1
UPDATE 1
 order_id |   status    
----------+-------------
    12073 | in_progress
(1 row)

ROLLBACK
 test_rows_left 
----------------
              0
(1 row)
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
DELETE FROM repair_orders WHERE order_id = 51;
```
```
ERROR:  permission denied for table repair_orders
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
DELETE FROM order_items WHERE order_id = 51;
```
```
ERROR:  permission denied for table order_items
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
TRUNCATE order_items;
```
```
ERROR:  permission denied for table order_items
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
UPDATE services SET price = price + 1 WHERE service_id = 1;
```
```
ERROR:  permission denied for table services
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
INSERT INTO services (service_name, price) VALUES ('Новая услуга', 100);
```
```
ERROR:  permission denied for table services
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
UPDATE clients SET full_name = 'X' WHERE client_id = 1;
```
```
ERROR:  permission denied for table clients
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
INSERT INTO clients (full_name, phone) VALUES ('Тест', '+7-900-888-88-88');
```
```
ERROR:  permission denied for table clients
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
UPDATE devices SET brand = 'X' WHERE device_id = 1;
```
```
ERROR:  permission denied for table devices
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
UPDATE employees SET position = 'X' WHERE employee_id = 1;
```
```
ERROR:  permission denied for table employees
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
CREATE TABLE service_center.t_op (id int);
```
```
ERROR:  permission denied for schema service_center
LINE 1: CREATE TABLE service_center.t_op (id int);
                     ^
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
CREATE TABLE public.t_op (id int);
```
```
ERROR:  permission denied for schema public
LINE 1: CREATE TABLE public.t_op (id int);
                     ^
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
ALTER TABLE repair_orders ADD COLUMN x int;
```
```
ERROR:  must be owner of table repair_orders
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
DROP TABLE order_items;
```
```
ERROR:  must be owner of table order_items
```

**A10. Запрещённая операция оператора** (роль: `sc_operator`)

```sql
CREATE ROLE sc_hacker LOGIN;
```
```
ERROR:  permission denied to create role
DETAIL:  Only roles with the CREATEROLE attribute may create roles.
```

**A11. Разрешённые операции наблюдателя (чтение всех рабочих таблиц)** (роль: `sc_observer`)

```sql
SELECT count(*) AS clients FROM clients;
SELECT count(*) AS devices FROM devices;
SELECT count(*) AS employees FROM employees;
SELECT count(*) AS services FROM services;
SELECT count(*) AS repair_orders FROM repair_orders;
SELECT count(*) AS order_items FROM order_items;
```
```
clients 
---------
    1020
(1 row)

 devices 
---------
    2030
(1 row)

 employees 
-----------
         5
(1 row)

 services 
----------
       10
(1 row)

 repair_orders 
---------------
         12051
(1 row)

 order_items 
-------------
       24122
(1 row)
```

**A11. Запрещённая операция наблюдателя** (роль: `sc_observer`)

```sql
INSERT INTO repair_orders (device_id, employee_id) VALUES (3, 2);
```
```
ERROR:  permission denied for table repair_orders
```

**A11. Запрещённая операция наблюдателя** (роль: `sc_observer`)

```sql
INSERT INTO order_items (order_id, service_id, quantity, unit_price) VALUES (1, 1, 1, 1);
```
```
ERROR:  permission denied for table order_items
```

**A11. Запрещённая операция наблюдателя** (роль: `sc_observer`)

```sql
UPDATE repair_orders SET status = 'cancelled' WHERE order_id = 51;
```
```
ERROR:  permission denied for table repair_orders
```

**A11. Запрещённая операция наблюдателя** (роль: `sc_observer`)

```sql
DELETE FROM repair_orders WHERE order_id = 51;
```
```
ERROR:  permission denied for table repair_orders
```

**A11. Запрещённая операция наблюдателя** (роль: `sc_observer`)

```sql
UPDATE services SET price = 1 WHERE service_id = 1;
```
```
ERROR:  permission denied for table services
```

**A11. Запрещённая операция наблюдателя** (роль: `sc_observer`)

```sql
CREATE TABLE service_center.t_ob (id int);
```
```
ERROR:  permission denied for schema service_center
LINE 1: CREATE TABLE service_center.t_ob (id int);
                     ^
```

**A11. Запрещённая операция наблюдателя** (роль: `sc_observer`)

```sql
CREATE TABLE public.t_ob (id int);
```
```
ERROR:  permission denied for schema public
LINE 1: CREATE TABLE public.t_ob (id int);
                     ^
```

**A11. Запрещённая операция наблюдателя** (роль: `sc_observer`)

```sql
DROP TABLE clients;
```
```
ERROR:  must be owner of table clients
```

**A11. Запрещённая операция наблюдателя** (роль: `sc_observer`)

```sql
CREATE ROLE sc_hacker LOGIN;
```
```
ERROR:  permission denied to create role
DETAIL:  Only roles with the CREATEROLE attribute may create roles.
```

**A10, A11. Атрибуты ролей, членство в других ролях и владение объектами** (подключение: `владелец`)

```sql
SELECT rolname, rolsuper, rolcreatedb, rolcreaterole, rolreplication, rolbypassrls, rolcanlogin
FROM pg_roles WHERE rolname IN ('sc_operator','sc_observer') ORDER BY rolname;
SELECT r.rolname, count(m.*) AS member_of_roles
FROM pg_roles r LEFT JOIN pg_auth_members m ON m.member = r.oid
WHERE r.rolname IN ('sc_operator','sc_observer') GROUP BY r.rolname ORDER BY r.rolname;
SELECT r.rolname, (SELECT count(*) FROM pg_class c WHERE c.relowner = r.oid) AS owned_relations,
       (SELECT count(*) FROM pg_namespace n WHERE n.nspowner = r.oid) AS owned_schemas,
       (SELECT count(*) FROM pg_database d WHERE d.datdba = r.oid) AS owned_databases
FROM pg_roles r WHERE r.rolname IN ('sc_operator','sc_observer') ORDER BY r.rolname;
```
```
rolname   | rolsuper | rolcreatedb | rolcreaterole | rolreplication | rolbypassrls | rolcanlogin 
-------------+----------+-------------+---------------+----------------+--------------+-------------
 sc_observer | f        | f           | f             | f              | f            | t
 sc_operator | f        | f           | f             | f              | f            | t
(2 rows)

   rolname   | member_of_roles 
-------------+-----------------
 sc_observer |               0
 sc_operator |               0
(2 rows)

   rolname   | owned_relations | owned_schemas | owned_databases 
-------------+-----------------+---------------+-----------------
 sc_observer |               0 |             0 |               0
 sc_operator |               0 |             0 |               0
(2 rows)
```

**A10, A11. Права PUBLIC на базу, схемы и таблицы** (подключение: `владелец`)

```sql
SELECT 'database service_center_db' AS object,
       has_database_privilege('public','service_center_db','CONNECT') AS connect_or_usage,
       has_database_privilege('public','service_center_db','TEMPORARY') AS temp_or_create,
       has_database_privilege('public','service_center_db','CREATE') AS create_priv
UNION ALL SELECT 'schema public', has_schema_privilege('public','public','USAGE'), false, has_schema_privilege('public','public','CREATE')
UNION ALL SELECT 'schema service_center', has_schema_privilege('public','service_center','USAGE'), false, has_schema_privilege('public','service_center','CREATE');
SELECT c.relname, has_table_privilege('public', c.oid, 'SELECT') AS public_select,
       has_table_privilege('public', c.oid, 'INSERT') AS public_insert,
       has_table_privilege('public', c.oid, 'UPDATE') AS public_update,
       has_table_privilege('public', c.oid, 'DELETE') AS public_delete
FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'service_center' AND c.relkind = 'r' ORDER BY c.relname;
```
```
object           | connect_or_usage | temp_or_create | create_priv 
----------------------------+------------------+----------------+-------------
 database service_center_db | f                | f              | f
 schema public              | f                | f              | f
 schema service_center      | f                | f              | f
(3 rows)

    relname    | public_select | public_insert | public_update | public_delete 
---------------+---------------+---------------+---------------+---------------
 clients       | f             | f             | f             | f
 devices       | f             | f             | f             | f
 employees     | f             | f             | f             | f
 order_items   | f             | f             | f             | f
 repair_orders | f             | f             | f             | f
 services      | f             | f             | f             | f
(6 rows)
```

**A10, A11. Матрица фактических прав (ACL таблиц и последовательностей; r=SELECT, a=INSERT, w=UPDATE, U=USAGE)** (подключение: `владелец`)

```sql
SELECT c.relname, c.relacl FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='service_center' AND c.relkind IN ('r','S') ORDER BY c.relname;
```
```
relname           |                                   relacl                                    
----------------------------+-----------------------------------------------------------------------------
 clients                    | {postgres=arwdDxt/postgres,sc_observer=r/postgres,sc_operator=r/postgres}
 clients_client_id_seq      | {postgres=rwU/postgres}
 devices                    | {postgres=arwdDxt/postgres,sc_observer=r/postgres,sc_operator=r/postgres}
 devices_device_id_seq      | {postgres=rwU/postgres}
 employees                  | {postgres=arwdDxt/postgres,sc_observer=r/postgres,sc_operator=r/postgres}
 employees_employee_id_seq  | {postgres=rwU/postgres}
 order_items                | {postgres=arwdDxt/postgres,sc_observer=r/postgres,sc_operator=arw/postgres}
 repair_orders              | {postgres=arwdDxt/postgres,sc_observer=r/postgres,sc_operator=arw/postgres}
 repair_orders_order_id_seq | {postgres=rwU/postgres,sc_operator=U/postgres}
 services                   | {postgres=arwdDxt/postgres,sc_observer=r/postgres,sc_operator=r/postgres}
 services_service_id_seq    | {postgres=rwU/postgres}
(11 rows)
```

**A10, A11. Посторонняя роль без выданных прав не может подключиться к базе (ограничение PUBLIC)** (подключение: `sc_tmp_outsider`)

```sql
SELECT 1;
```
```
psql: error: connection to server at "127.0.0.1", port 5432 failed: FATAL:  permission denied for database "service_center_db"
DETAIL:  User does not have CONNECT privilege.
```

**A10, A11. Состояние базы после всех проверок** (подключение: `владелец`)

```sql
SELECT counts ...
```
```
repair_orders | order_items | a10_rows 
---------------+-------------+----------
         12051 |       24122 |        0
(1 row)
```

## A12. Резервное копирование и восстановление

Резервная копия создана `pg_dump -Fc --no-owner --no-acl -d service_center_db -f backup/database.dump` и восстановлена `pg_restore --no-owner --no-acl` в отдельную базу `service_center_db_restore`; оригинальная база не изменялась. Для сверки в обеих базах выполнен один и тот же запрос:

```sql
SELECT tbl, rows_count, data_md5 FROM (
SELECT 1 AS o, 'clients' AS tbl, count(*) AS rows_count, md5(string_agg(t::text,'|' ORDER BY client_id)) AS data_md5 FROM service_center.clients t
UNION ALL SELECT 2, 'devices', count(*), md5(string_agg(t::text,'|' ORDER BY device_id)) FROM service_center.devices t
UNION ALL SELECT 3, 'employees', count(*), md5(string_agg(t::text,'|' ORDER BY employee_id)) FROM service_center.employees t
UNION ALL SELECT 4, 'services', count(*), md5(string_agg(t::text,'|' ORDER BY service_id)) FROM service_center.services t
UNION ALL SELECT 5, 'repair_orders', count(*), md5(string_agg(t::text,'|' ORDER BY order_id)) FROM service_center.repair_orders t
UNION ALL SELECT 6, 'order_items', count(*), md5(string_agg(t::text,'|' ORDER BY order_id, service_id)) FROM service_center.order_items t) x ORDER BY o;
SELECT object, cnt FROM (
SELECT 1 AS o, 'tables' AS object, count(*) AS cnt FROM pg_tables WHERE schemaname='service_center'
UNION ALL SELECT 2, 'indexes (всего)', count(*) FROM pg_indexes WHERE schemaname='service_center'
UNION ALL SELECT 3, 'дополнительные индексы idx_*', count(*) FROM pg_indexes WHERE schemaname='service_center' AND indexname LIKE 'idx\_%'
UNION ALL SELECT 4, 'ограничения PRIMARY KEY', count(*) FROM pg_constraint WHERE connamespace='service_center'::regnamespace AND contype='p'
UNION ALL SELECT 5, 'ограничения FOREIGN KEY', count(*) FROM pg_constraint WHERE connamespace='service_center'::regnamespace AND contype='f'
UNION ALL SELECT 6, 'ограничения UNIQUE', count(*) FROM pg_constraint WHERE connamespace='service_center'::regnamespace AND contype='u'
UNION ALL SELECT 7, 'ограничения CHECK', count(*) FROM pg_constraint WHERE connamespace='service_center'::regnamespace AND contype='c') x ORDER BY o;
SELECT 'индексы (определения), md5' AS what, md5(string_agg(indexdef, '|' ORDER BY indexname)) AS md5 FROM pg_indexes WHERE schemaname='service_center'
UNION ALL SELECT 'ограничения (таблица, имя, тип), md5', md5(string_agg(conrelid::regclass::text || ':' || conname || ':' || contype::text, '|' ORDER BY conrelid::regclass::text, conname)) FROM pg_constraint WHERE connamespace='service_center'::regnamespace;
SELECT indexname FROM pg_indexes WHERE schemaname='service_center' AND indexname LIKE 'idx\_%' ORDER BY indexname;
```

Результат (выводы для обеих баз идентичны):

```
=== База: service_center_db
      tbl      | rows_count |             data_md5             
---------------+------------+----------------------------------
 clients       |       1020 | f3f1ef24effbd9c0fcd97dae14fcbe10
 devices       |       2030 | 30944ff03a36adcc28a14442a611c9a8
 employees     |          5 | 6d87bac06e94bc0e2a08a947d86bb223
 services      |         10 | a89bff083abb598f5e1f655178e18c2f
 repair_orders |      12051 | 3283d73fa0d3a67f09f25bf9ec39bb83
 order_items   |      24122 | 8aa226e0f1479a50dc2f0502a9311a7f
(6 rows)

            object            | cnt 
------------------------------+-----
 tables                       |   6
 indexes (всего)              |  12
 дополнительные индексы idx_* |   3
 ограничения PRIMARY KEY      |   6
 ограничения FOREIGN KEY      |   5
 ограничения UNIQUE           |   3
 ограничения CHECK            |   9
(7 rows)

                 what                 |               md5                
--------------------------------------+----------------------------------
 индексы (определения), md5           | 12aa4858145f4bd2b1c76f510bb17d52
 ограничения (таблица, имя, тип), md5 | 0aedf1197e5453c18e4cd54578e36105
(2 rows)

               indexname               
---------------------------------------
 idx_repair_orders_accepted_date
 idx_repair_orders_device_id
 idx_repair_orders_status_planned_date
(3 rows)

=== База: service_center_db_restore
      tbl      | rows_count |             data_md5             
---------------+------------+----------------------------------
 clients       |       1020 | f3f1ef24effbd9c0fcd97dae14fcbe10
 devices       |       2030 | 30944ff03a36adcc28a14442a611c9a8
 employees     |          5 | 6d87bac06e94bc0e2a08a947d86bb223
 services      |         10 | a89bff083abb598f5e1f655178e18c2f
 repair_orders |      12051 | 3283d73fa0d3a67f09f25bf9ec39bb83
 order_items   |      24122 | 8aa226e0f1479a50dc2f0502a9311a7f
(6 rows)

            object            | cnt 
------------------------------+-----
 tables                       |   6
 indexes (всего)              |  12
 дополнительные индексы idx_* |   3
 ограничения PRIMARY KEY      |   6
 ограничения FOREIGN KEY      |   5
 ограничения UNIQUE           |   3
 ограничения CHECK            |   9
(7 rows)

                 what                 |               md5                
--------------------------------------+----------------------------------
 индексы (определения), md5           | 12aa4858145f4bd2b1c76f510bb17d52
 ограничения (таблица, имя, тип), md5 | 0aedf1197e5453c18e4cd54578e36105
(2 rows)

               indexname               
---------------------------------------
 idx_repair_orders_accepted_date
 idx_repair_orders_device_id
 idx_repair_orders_status_planned_date
(3 rows)

=== Проверка ограничений в восстановленной базе (ожидаются отказы)
psql:/tmp/a12neg.sql:1: ERROR:  new row for relation "repair_orders" violates check constraint "ck_orders_status"
DETAIL:  Failing row contains (12067, 1, 1, 2026-12-13, null, null, unknown, null).
psql:/tmp/a12neg.sql:2: ERROR:  insert or update on table "repair_orders" violates foreign key constraint "fk_orders_device"
DETAIL:  Key (device_id)=(999999) is not present in table "devices".
```

Определения ограничений CHECK `ck_orders_status` в восстановленной базе записаны PostgreSQL в другой, равнозначной форме (`ANY (ARRAY[...])` с приведением типов), поэтому сверка ограничений выполнена по таблице, имени и типу, а действие ограничения подтверждено отказом при вставке недопустимого статуса в восстановленной базе (см. вывод выше).

## A13. Воспроизводимость и отсутствие секретов

Техническая часть: комплект развёрнут из пустого состояния (база и роли удалены, затем выполнены `sql/01`–`sql/08` без ошибок); итоговые планы, проверки ролей и резервная копия получены на этой базе. Пароли ролей не записаны ни в SQL-файлах, ни в README, ни в evidence, ни в резервной копии (в дамп роли и права не входят). Проверка наличия итогового отчёта в `report/` и его оформления по методичке: отметить после 12.12.2026.
