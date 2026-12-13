-- 04_queries.sql
-- Запросы выборки Q01–Q10. Выполнять в базе service_center_db после 03_seed.sql
-- (на основном наборе данных, до загрузки нагрузочных данных 06_benchmark_data.sql).
-- Периоды заданы относительно CURRENT_DATE, так как даты основного набора заданы так же.

SET search_path TO service_center;

-- Q01. Активные (принятые и выполняемые) заказы за последние 60 дней, отсортированные по дате приёма.
SELECT order_id, device_id, employee_id, accepted_date, planned_date, status
FROM repair_orders
WHERE status IN ('accepted', 'in_progress')
  AND accepted_date BETWEEN CURRENT_DATE - 60 AND CURRENT_DATE
ORDER BY accepted_date, order_id;

-- Q02. Поиск клиента по части имени (Петр) и устройства по части наименования (galaxy).
SELECT 'client' AS entity, client_id AS id, full_name AS name
FROM clients
WHERE full_name ILIKE '%петр%'
UNION ALL
SELECT 'device', device_id, brand || ' ' || model
FROM devices
WHERE brand || ' ' || model ILIKE '%galaxy%'
ORDER BY entity, id;

-- Q03. Заказы с данными клиента, устройства и ответственного сотрудника (соединение четырёх таблиц).
SELECT o.order_id, o.accepted_date, o.status,
       c.full_name AS client, c.phone AS client_phone,
       d.device_type, d.brand, d.model,
       e.full_name AS employee
FROM repair_orders o
JOIN devices   d ON d.device_id   = o.device_id
JOIN clients   c ON c.client_id   = d.client_id
JOIN employees e ON e.employee_id = o.employee_id
ORDER BY o.order_id;

-- Q04. Все клиенты, включая не имеющих заказов, с количеством заказов.
SELECT c.client_id, c.full_name, COUNT(o.order_id) AS orders_count
FROM clients c
LEFT JOIN devices d       ON d.client_id = c.client_id
LEFT JOIN repair_orders o ON o.device_id = d.device_id
GROUP BY c.client_id, c.full_name
ORDER BY orders_count DESC, c.client_id;

-- Q05. Стоимость каждого заказа с учётом количества и цены позиций (заказ без позиций — 0).
SELECT o.order_id, o.status,
       COALESCE(SUM(i.quantity * i.unit_price), 0) AS total_cost
FROM repair_orders o
LEFT JOIN order_items i ON i.order_id = o.order_id
GROUP BY o.order_id, o.status
ORDER BY o.order_id;

-- Q06. Сотрудники, обработавшие не менее 3 завершённых заказов.
SELECT e.employee_id, e.full_name, COUNT(*) AS completed_orders
FROM employees e
JOIN repair_orders o ON o.employee_id = e.employee_id
WHERE o.status = 'completed'
GROUP BY e.employee_id, e.full_name
HAVING COUNT(*) >= 3
ORDER BY completed_orders DESC, e.employee_id;

-- Q07. Заказы, стоимость которых превышает среднюю стоимость заказов с позициями.
WITH order_totals AS (
    SELECT order_id, SUM(quantity * unit_price) AS total_cost
    FROM order_items
    GROUP BY order_id
)
SELECT t.order_id, t.total_cost
FROM order_totals t
WHERE t.total_cost > (SELECT AVG(total_cost) FROM order_totals)
ORDER BY t.total_cost DESC, t.order_id;

-- Q08. Просроченные незавершённые заказы (плановая дата прошла, заказ принят или выполняется).
SELECT order_id, device_id, employee_id, planned_date, status,
       CURRENT_DATE - planned_date AS days_overdue
FROM repair_orders
WHERE status IN ('accepted', 'in_progress')
  AND planned_date < CURRENT_DATE
ORDER BY planned_date, order_id;

-- Q09. Пять наиболее востребованных услуг (по суммарному количеству в позициях заказов).
SELECT s.service_id, s.service_name,
       COUNT(DISTINCT i.order_id) AS orders_count,
       SUM(i.quantity)            AS total_quantity
FROM services s
JOIN order_items i ON i.service_id = s.service_id
GROUP BY s.service_id, s.service_name
ORDER BY total_quantity DESC, s.service_id
LIMIT 5;

-- Q10. Сводка по заказам, принятым в предыдущем календарном месяце:
--      количество по статусам и стоимость завершённых заказов.
WITH period AS (
    SELECT date_trunc('month', CURRENT_DATE - INTERVAL '1 month')::date AS month_start
),
order_totals AS (
    SELECT o.order_id, o.status, COALESCE(SUM(i.quantity * i.unit_price), 0) AS total_cost
    FROM repair_orders o
    LEFT JOIN order_items i ON i.order_id = o.order_id
    CROSS JOIN period p
    WHERE o.accepted_date >= p.month_start
      AND o.accepted_date <  p.month_start + INTERVAL '1 month'
    GROUP BY o.order_id, o.status
)
SELECT (SELECT month_start FROM period)                          AS month_start,
       COUNT(*)                                                  AS orders_total,
       COUNT(*) FILTER (WHERE status = 'accepted')               AS accepted,
       COUNT(*) FILTER (WHERE status = 'in_progress')            AS in_progress,
       COUNT(*) FILTER (WHERE status = 'completed')              AS completed,
       COUNT(*) FILTER (WHERE status = 'cancelled')              AS cancelled,
       COALESCE(SUM(total_cost) FILTER (WHERE status = 'completed'), 0) AS completed_cost
FROM order_totals;
