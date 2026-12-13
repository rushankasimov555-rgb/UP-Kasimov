-- 06_benchmark_data.sql
-- Дополнительный нагрузочный набор данных для проверки индексов.
-- Выполнять в базе service_center_db после 05_dml_transactions.sql под ролью-владельцем.
-- Добавляется: 1000 клиентов, 2000 устройств, 12000 заказов (итого более 12000) и их позиции.
-- Данные генерируются через generate_series; все ссылки берутся из существующих записей.
-- Даты приёма заказов распределены на 900 дней от 2024-01-01 (фиксированные даты,
-- результаты замеров не зависят от даты запуска). Нагрузочные заказы назначаются только
-- сотрудникам, у которых уже есть заказы.

SET search_path TO service_center;

-- Нагрузочные клиенты и устройства (по два устройства на клиента)
WITH new_clients AS (
    INSERT INTO clients (full_name, phone, registered_at)
    SELECT 'Нагрузочный клиент ' || g,
           '+7-901-' || lpad(g::text, 7, '0'),
           DATE '2024-01-01'
    FROM generate_series(1, 1000) AS g
    RETURNING client_id
),
numbered AS (
    SELECT client_id, row_number() OVER (ORDER BY client_id) AS rn
    FROM new_clients
)
INSERT INTO devices (client_id, device_type, brand)
SELECT c.client_id,
       (ARRAY['Смартфон', 'Ноутбук', 'Планшет', 'Телевизор', 'Монитор'])[1 + (g % 5)],
       (ARRAY['Samsung', 'Apple', 'Lenovo', 'Xiaomi', 'ASUS', 'HP'])[1 + (g % 6)]
FROM generate_series(1, 2000) AS g
JOIN numbered c ON c.rn = ((g - 1) % 1000) + 1;

-- Нагрузочные заказы: 12000 штук.
-- Статус по остатку i % 20: 0..11 — завершён, 12..15 — выполняется, 16..17 — принят, 18..19 — отменён.
INSERT INTO repair_orders
    (device_id, employee_id, accepted_date, planned_date, completed_date, status, problem_description)
SELECT
    (SELECT array_agg(device_id ORDER BY device_id) FROM devices)
        [1 + ((i * 7919) % (SELECT COUNT(*) FROM devices))],
    (SELECT array_agg(DISTINCT employee_id) FROM repair_orders)
        [1 + (i % 4)],
    DATE '2024-01-01' + ((i * 37) % 900),
    CASE WHEN i % 25 = 0 THEN NULL
         ELSE DATE '2024-01-01' + ((i * 37) % 900) + 7 + (i % 20)
    END,
    CASE WHEN i % 20 <= 11
         THEN DATE '2024-01-01' + ((i * 37) % 900) + 2 + (i % 12)
    END,
    CASE WHEN i % 20 <= 11 THEN 'completed'
         WHEN i % 20 <= 15 THEN 'in_progress'
         WHEN i % 20 <= 17 THEN 'accepted'
         ELSE 'cancelled'
    END,
    'Нагрузочный заказ ' || i
FROM generate_series(1, 12000) AS g(i);

-- Позиции нагрузочных заказов: от 1 до 3 услуг в заказе, услуги в заказе не повторяются.
INSERT INTO order_items (order_id, service_id, quantity, unit_price)
SELECT o.order_id,
       s.service_id,
       1 + ((o.order_id + j.j) % 4),
       s.price
FROM repair_orders o
CROSS JOIN generate_series(0, 2) AS j(j)
JOIN services s ON s.service_id = (SELECT array_agg(service_id ORDER BY service_id) FROM services)
                                   [1 + ((o.order_id + j.j * 3) % (SELECT COUNT(*) FROM services))]
WHERE o.problem_description LIKE 'Нагрузочный заказ %'
  AND j.j <= (o.order_id % 3);

-- Статистика для планировщика перед замерами «до» создания индексов
ANALYZE;
