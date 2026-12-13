-- 01_create_database.sql
-- Создание базы данных сервисного центра.
-- Выполнять в подключении к служебной базе (например, postgres), вне транзакции
-- (CREATE DATABASE нельзя выполнять внутри транзакции).
-- Требуется право CREATEDB (или суперпользователь).
-- Пример: psql -d postgres -f sql/01_create_database.sql

CREATE DATABASE service_center_db;
