-- 07_indexes.sql
-- Дополнительные индексы I01–I03 (не считая индексов первичных ключей и UNIQUE-ограничений).
-- Выполнять в базе service_center_db после 06_benchmark_data.sql под ролью-владельцем.
-- Планы «до» (evidence/plans_before.txt) сохраняются до выполнения этого скрипта.

SET search_path TO service_center;

-- I01. Внешний ключ repair_orders.device_id.
--      Назначение: выборка заказов конкретного устройства и соединение devices -> repair_orders
--      (запросы Q03, Q04 и запрос P1 из README). Автоматически для внешних ключей PostgreSQL
--      индексы не создаёт.
CREATE INDEX idx_repair_orders_device_id ON repair_orders (device_id);

-- I02. Поле даты repair_orders.accepted_date.
--      Назначение: отбор заказов за период с сортировкой по дате приёма (запрос Q01, Q10).
CREATE INDEX idx_repair_orders_accepted_date ON repair_orders (accepted_date);

-- I03. Составной индекс repair_orders (status, planned_date).
--      Назначение: фильтрация по статусу и диапазону плановой даты с сортировкой по плановой дате
--      (запрос Q08 и запрос P2 из README).
CREATE INDEX idx_repair_orders_status_planned_date ON repair_orders (status, planned_date);

-- Обновление статистики после создания индексов
ANALYZE;
