-- 05_dml_transactions.sql
-- Операции изменения данных и транзакции D01–D04.
-- Выполнять в базе service_center_db после 03_seed.sql под ролью-владельцем.
-- Основной набор данных не изменяется: все операции выполняются над отдельными
-- тестовыми записями, помеченными в поле problem_description ('[ТЕСТ D01]', '[ТЕСТ D03]').

SET search_path TO service_center;

-- D01. Создание заказа с позициями услуг в одной транзакции (COMMIT).
BEGIN;

WITH new_order AS (
    INSERT INTO repair_orders (device_id, employee_id, accepted_date, planned_date, status, problem_description)
    VALUES (1, 1, CURRENT_DATE, CURRENT_DATE + 5, 'accepted', '[ТЕСТ D01]')
    RETURNING order_id
)
INSERT INTO order_items (order_id, service_id, quantity, unit_price)
SELECT n.order_id, s.service_id, v.quantity, s.price
FROM new_order n
JOIN (VALUES ('Диагностика устройства', 1),
             ('Замена экрана',          1),
             ('Чистка от пыли и загрязнений', 2)) AS v(service_name, quantity)
     ON TRUE
JOIN services s ON s.service_name = v.service_name;

COMMIT;

-- Проверка D01: заказ и его позиции сохранены.
SELECT o.order_id, o.status, o.problem_description, i.service_id, i.quantity, i.unit_price
FROM repair_orders o
JOIN order_items i ON i.order_id = o.order_id
WHERE o.problem_description = '[ТЕСТ D01]'
ORDER BY i.service_id;

-- D02. Изменение статуса заказа и связанных с завершением полей:
--      заказ выполняется, затем завершается с фактической датой завершения.
BEGIN;

UPDATE repair_orders
SET status = 'in_progress'
WHERE problem_description = '[ТЕСТ D01]';

UPDATE repair_orders
SET status = 'completed',
    completed_date = CURRENT_DATE
WHERE problem_description = '[ТЕСТ D01]';

COMMIT;

-- Проверка D02.
SELECT order_id, status, accepted_date, planned_date, completed_date
FROM repair_orders
WHERE problem_description = '[ТЕСТ D01]';

-- D03. Удаление специально добавленной тестовой записи с соблюдением ссылочной целостности:
--      сначала создаётся тестовый заказ с позицией, затем удаляются его позиции (дочерние записи),
--      после чего — сам заказ. Справочники и основные заказы не затрагиваются.
BEGIN;

WITH new_order AS (
    INSERT INTO repair_orders (device_id, employee_id, problem_description)
    VALUES (2, 2, '[ТЕСТ D03]')
    RETURNING order_id
)
INSERT INTO order_items (order_id, service_id, quantity, unit_price)
SELECT n.order_id, s.service_id, 1, s.price
FROM new_order n
JOIN services s ON s.service_name = 'Диагностика устройства';

COMMIT;

-- До удаления: тестовый заказ D03 и его позиции существуют.
SELECT (SELECT COUNT(*) FROM repair_orders WHERE problem_description = '[ТЕСТ D03]') AS test_orders,
       (SELECT COUNT(*) FROM order_items i JOIN repair_orders o ON o.order_id = i.order_id
         WHERE o.problem_description = '[ТЕСТ D03]') AS test_items;

BEGIN;

DELETE FROM order_items
WHERE order_id IN (SELECT order_id FROM repair_orders WHERE problem_description = '[ТЕСТ D03]');

DELETE FROM repair_orders
WHERE problem_description = '[ТЕСТ D03]';

COMMIT;

-- После удаления: тестовых записей D03 нет.
SELECT (SELECT COUNT(*) FROM repair_orders WHERE problem_description = '[ТЕСТ D03]') AS test_orders,
       (SELECT COUNT(*) FROM order_items i JOIN repair_orders o ON o.order_id = i.order_id
         WHERE o.problem_description = '[ТЕСТ D03]') AS test_items;

-- D04. Изменение в транзакции с ROLLBACK: тестовый заказ D01 временно отменяется,
--      затем изменение откатывается, исходные данные сохраняются.
SELECT order_id, status, completed_date AS before_change
FROM repair_orders WHERE problem_description = '[ТЕСТ D01]';

BEGIN;

UPDATE repair_orders
SET status = 'cancelled',
    completed_date = NULL
WHERE problem_description = '[ТЕСТ D01]';

SELECT order_id, status, completed_date AS inside_transaction
FROM repair_orders WHERE problem_description = '[ТЕСТ D01]';

ROLLBACK;

SELECT order_id, status, completed_date AS after_rollback
FROM repair_orders WHERE problem_description = '[ТЕСТ D01]';
