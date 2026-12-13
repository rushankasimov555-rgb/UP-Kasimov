-- 02_schema.sql
-- Схема, таблицы, ключи и ограничения базы service_center_db.
-- Выполнять в подключении к базе service_center_db под ролью-владельцем.
-- Пример: psql -d service_center_db -f sql/02_schema.sql

CREATE SCHEMA service_center;

-- Клиенты
CREATE TABLE service_center.clients (
    client_id     integer      GENERATED ALWAYS AS IDENTITY,
    full_name     varchar(150) NOT NULL,
    phone         varchar(20)  NOT NULL,
    registered_at date         NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT pk_clients           PRIMARY KEY (client_id),
    CONSTRAINT uq_clients_phone     UNIQUE (phone),
    CONSTRAINT ck_clients_full_name CHECK (length(btrim(full_name)) > 0)
);

-- Сотрудники
CREATE TABLE service_center.employees (
    employee_id integer      GENERATED ALWAYS AS IDENTITY,
    full_name   varchar(150) NOT NULL,
    position    varchar(80)  NOT NULL,
    phone       varchar(20)  NOT NULL,
    hired_at    date         NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT pk_employees           PRIMARY KEY (employee_id),
    CONSTRAINT uq_employees_phone     UNIQUE (phone),
    CONSTRAINT ck_employees_full_name CHECK (length(btrim(full_name)) > 0)
);

-- Каталог услуг
CREATE TABLE service_center.services (
    service_id   integer       GENERATED ALWAYS AS IDENTITY,
    service_name varchar(120)  NOT NULL,
    price        numeric(10,2) NOT NULL,
    CONSTRAINT pk_services      PRIMARY KEY (service_id),
    CONSTRAINT uq_services_name UNIQUE (service_name),
    CONSTRAINT ck_services_price CHECK (price >= 0)
);

-- Устройства клиентов (у клиента может быть несколько устройств)
CREATE TABLE service_center.devices (
    device_id     integer     GENERATED ALWAYS AS IDENTITY,
    client_id     integer     NOT NULL,
    device_type   varchar(50) NOT NULL,
    brand         varchar(50) NOT NULL,
    CONSTRAINT pk_devices        PRIMARY KEY (device_id),
    CONSTRAINT fk_devices_client FOREIGN KEY (client_id)
        REFERENCES service_center.clients (client_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- Заказы на ремонт (у устройства может быть несколько заказов)
CREATE TABLE service_center.repair_orders (
    order_id            integer      GENERATED ALWAYS AS IDENTITY,
    device_id           integer      NOT NULL,
    employee_id         integer      NOT NULL,
    accepted_date       date         NOT NULL DEFAULT CURRENT_DATE,
    planned_date        date,
    completed_date      date,
    status              varchar(20)  NOT NULL DEFAULT 'accepted',
    problem_description varchar(500),
    CONSTRAINT pk_repair_orders PRIMARY KEY (order_id),
    CONSTRAINT fk_orders_device FOREIGN KEY (device_id)
        REFERENCES service_center.devices (device_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_orders_employee FOREIGN KEY (employee_id)
        REFERENCES service_center.employees (employee_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    -- принят / выполняется / завершён / отменён
    CONSTRAINT ck_orders_status CHECK (status IN ('accepted', 'in_progress', 'completed', 'cancelled')),
    CONSTRAINT ck_orders_planned_date   CHECK (planned_date   IS NULL OR planned_date   >= accepted_date),
    CONSTRAINT ck_orders_completed_date CHECK (completed_date IS NULL OR completed_date >= accepted_date),
    -- фактическая дата завершения есть только у завершённого заказа
    CONSTRAINT ck_orders_completed_consistency CHECK ((status = 'completed') = (completed_date IS NOT NULL))
);

-- Позиции заказов: связь многие-ко-многим между заказами и услугами
CREATE TABLE service_center.order_items (
    order_id   integer       NOT NULL,
    service_id integer       NOT NULL,
    quantity   integer       NOT NULL DEFAULT 1,
    unit_price numeric(10,2) NOT NULL,  -- стоимость услуги на момент оформления заказа
    CONSTRAINT pk_order_items PRIMARY KEY (order_id, service_id),
    CONSTRAINT fk_items_order FOREIGN KEY (order_id)
        REFERENCES service_center.repair_orders (order_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_items_service FOREIGN KEY (service_id)
        REFERENCES service_center.services (service_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_items_quantity   CHECK (quantity > 0),
    CONSTRAINT ck_items_unit_price CHECK (unit_price >= 0)
);
