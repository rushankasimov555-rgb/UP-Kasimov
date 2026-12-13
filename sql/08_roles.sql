-- 08_roles.sql
-- Роли и права доступа. Выполнять в базе service_center_db под ролью-владельцем
-- (нужны право CREATEROLE и владение объектами) после 07_indexes.sql.
-- Пароли в скрипте НЕ задаются: назначьте их локально после выполнения скрипта
-- командой \password sc_operator и \password sc_observer в psql (см. README).
-- Имена ролей уникальны для общего сервера; при конфликте имён замените префикс sc_.

-- Прикладные роли: без суперпользователя, без CREATEDB, CREATEROLE, REPLICATION и BYPASSRLS,
-- не владеют объектами и не входят ни в какие другие роли (повышенные права не наследуются).
CREATE ROLE sc_operator LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
CREATE ROLE sc_observer LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;

-- Права PUBLIC в пределах собственной базы и схем
REVOKE ALL ON DATABASE service_center_db FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON SCHEMA service_center FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA service_center FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA service_center FROM PUBLIC;

-- Подключение и доступ к схеме
GRANT CONNECT ON DATABASE service_center_db TO sc_operator, sc_observer;
GRANT USAGE ON SCHEMA service_center TO sc_operator, sc_observer;

-- Наблюдатель: только чтение всех рабочих таблиц
GRANT SELECT ON ALL TABLES IN SCHEMA service_center TO sc_observer;

-- Оператор: чтение всех таблиц, добавление и изменение заказов и их позиций.
-- DELETE, DDL, изменение справочников (clients, devices, employees, services) не предоставляются.
GRANT SELECT ON ALL TABLES IN SCHEMA service_center TO sc_operator;
GRANT INSERT, UPDATE ON service_center.repair_orders, service_center.order_items TO sc_operator;
-- Последовательность, необходимая для вставки заказов
GRANT USAGE ON SEQUENCE service_center.repair_orders_order_id_seq TO sc_operator;
