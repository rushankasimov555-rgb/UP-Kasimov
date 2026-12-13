SET search_path TO service_center;

INSERT INTO clients (full_name, phone, email, registered_at) VALUES
('Иванов Алексей Петрович',      '+7-900-100-00-01', 'ivanov.ap@example.com',    CURRENT_DATE - 400),
('Петрова Мария Сергеевна',      '+7-900-100-00-02', 'petrova.ms@example.com',   CURRENT_DATE - 380),
('Сидоров Дмитрий Иванович',     '+7-900-100-00-03', NULL,                       CURRENT_DATE - 360),
('Кузнецова Елена Викторовна',   '+7-900-100-00-04', 'kuznetsova.ev@example.com',CURRENT_DATE - 340),
('Смирнов Николай Олегович',     '+7-900-100-00-05', 'smirnov.no@example.com',   CURRENT_DATE - 320),
('Попова Анна Андреевна',        '+7-900-100-00-06', NULL,                       CURRENT_DATE - 300),
('Васильев Игорь Николаевич',    '+7-900-100-00-07', 'vasiliev.in@example.com',  CURRENT_DATE - 280),
('Соколова Ольга Дмитриевна',    '+7-900-100-00-08', 'sokolova.od@example.com',  CURRENT_DATE - 260),
('Михайлов Павел Александрович', '+7-900-100-00-09', NULL,                       CURRENT_DATE - 240),
('Новикова Татьяна Игоревна',    '+7-900-100-00-10', 'novikova.ti@example.com',  CURRENT_DATE - 220),
('Фёдоров Сергей Васильевич',    '+7-900-100-00-11', 'fedorov.sv@example.com',   CURRENT_DATE - 200),
('Морозова Екатерина Павловна',  '+7-900-100-00-12', NULL,                       CURRENT_DATE - 180),
('Волков Андрей Дмитриевич',     '+7-900-100-00-13', 'volkov.ad@example.com',    CURRENT_DATE - 160),
('Алексеева Наталья Юрьевна',    '+7-900-100-00-14', 'alekseeva.ny@example.com', CURRENT_DATE - 140),
('Лебедев Максим Евгеньевич',    '+7-900-100-00-15', NULL,                       CURRENT_DATE - 120),
('Семенова Ирина Борисовна',     '+7-900-100-00-16', 'semenova.ib@example.com',  CURRENT_DATE - 100),
('Егоров Виктор Степанович',     '+7-900-100-00-17', 'egorov.vs@example.com',    CURRENT_DATE - 80),
('Павлова Светлана Романовна',   '+7-900-100-00-18', NULL,                       CURRENT_DATE - 60),
('Козлов Денис Анатольевич',     '+7-900-100-00-19', 'kozlov.da@example.com',    CURRENT_DATE - 40),
('Орлова Юлия Михайловна',       '+7-900-100-00-20', 'orlova.ym@example.com',    CURRENT_DATE - 20);

INSERT INTO employees (full_name, position, phone, hired_at) VALUES
('Белов Артём Константинович',   'Мастер-приёмщик',         '+7-900-200-00-01', CURRENT_DATE - 1500),
('Громов Вадим Сергеевич',       'Инженер по ремонту',      '+7-900-200-00-02', CURRENT_DATE - 1200),
('Дорохова Алина Павловна',      'Инженер по ремонту',      '+7-900-200-00-03', CURRENT_DATE - 900),
('Зайцев Роман Андреевич',       'Старший инженер',         '+7-900-200-00-04', CURRENT_DATE - 600),
('Тихонова Вера Олеговна',       'Мастер-приёмщик',         '+7-900-200-00-05', CURRENT_DATE - 10);

INSERT INTO services (service_name, price) VALUES
('Диагностика устройства',          500.00),
('Замена экрана',                  4500.00),
('Замена аккумулятора',            2200.00),
('Чистка от пыли и загрязнений',   1200.00),
('Замена термопасты',               900.00),
('Переустановка операционной системы', 1500.00),
('Восстановление данных',          3500.00),
('Замена разъёма зарядки',         1800.00),
('Ремонт материнской платы',       6500.00),
('Замена клавиатуры',              2800.00);

-- Устройства: порядок вставки задаёт device_id = 1..30
INSERT INTO devices (client_id, device_type, brand, model, serial_number) VALUES
(1,  'Смартфон',  'Samsung', 'Galaxy S21',          'SN-SM-0001'),
(1,  'Ноутбук',   'Lenovo',  'IdeaPad 3',           'SN-NB-0002'),
(2,  'Смартфон',  'Apple',   'iPhone 12',           'SN-SM-0003'),
(2,  'Планшет',   'Apple',   'iPad Air',            'SN-TB-0004'),
(3,  'Ноутбук',   'ASUS',    'VivoBook 15',         'SN-NB-0005'),
(3,  'Монитор',   'LG',      '27UL500',             'SN-MN-0006'),
(4,  'Смартфон',  'Xiaomi',  'Redmi Note 10',       'SN-SM-0007'),
(4,  'Принтер',   'HP',      'LaserJet M111',       'SN-PR-0008'),
(5,  'Ноутбук',   'HP',      'Pavilion 15',         'SN-NB-0009'),
(5,  'Смартфон',  'Samsung', 'Galaxy A52',          'SN-SM-0010'),
(5,  'Планшет',   'Samsung', 'Galaxy Tab S7',       'SN-TB-0011'),
(6,  'Телевизор', 'Sony',    'Bravia KD-43X75',     'SN-TV-0012'),
(6,  'Смартфон',  'Huawei',  'P30',                 'SN-SM-0013'),
(7,  'Ноутбук',   'Acer',    'Aspire 5',            'SN-NB-0014'),
(7,  'Игровая консоль', 'Sony', 'PlayStation 5',    'SN-GC-0015'),
(8,  'Смартфон',  'Apple',   'iPhone 13',           'SN-SM-0016'),
(8,  'Ноутбук',   'Apple',   'MacBook Air M1',      'SN-NB-0017'),
(9,  'Телевизор', 'Samsung', 'UE50AU7100',          'SN-TV-0018'),
(9,  'Смартфон',  'Xiaomi',  'Poco X3',             'SN-SM-0019'),
(10, 'Ноутбук',   'Dell',    'Inspiron 15',         'SN-NB-0020'),
(10, 'Принтер',   'Canon',   'PIXMA G3411',         'SN-PR-0021'),
(11, 'Смартфон',  'Samsung', 'Galaxy S20',          'SN-SM-0022'),
(12, 'Планшет',   'Lenovo',  'Tab M10',             'SN-TB-0023'),
(13, 'Ноутбук',   'MSI',     'GF63 Thin',           'SN-NB-0024'),
(14, 'Смартфон',  'Apple',   'iPhone 11',           'SN-SM-0025'),
(15, 'Монитор',   'Dell',    'U2419H',              'SN-MN-0026'),
(16, 'Игровая консоль', 'Microsoft', 'Xbox Series S','SN-GC-0027'),
(17, 'Смартфон',  'Honor',   '50',                  'SN-SM-0028'),
(18, 'Ноутбук',   'Huawei',  'MateBook D14',        'SN-NB-0029'),
(19, 'Смартфон',  'Google',  'Pixel 6',             'SN-SM-0030');

-- Заказы: 50 штук, номер n = 1..50 (order_id совпадает с n при чистой базе).
-- Устройства 29 и 30 заказов не имеют, сотрудник 5 заказов не имеет.
-- Статус по остатку n % 10: 1..5 и 0 — завершён, 6..7 — выполняется, 8 — принят, 9 — отменён.
-- Каждый одиннадцатый заказ — без плановой даты (дата неизвестна).
INSERT INTO repair_orders
    (device_id, employee_id, accepted_date, planned_date, completed_date, status, problem_description)
SELECT
    ((n * 5) % 28) + 1,
    (n % 4) + 1,
    CURRENT_DATE - (100 - 2 * n),
    CASE
        WHEN n % 11 = 0 THEN NULL
        WHEN n % 10 IN (6, 7, 8) THEN CURRENT_DATE - (100 - 2 * n) + 14 + (n % 3) * 7
        WHEN n % 10 = 9 THEN CURRENT_DATE - (100 - 2 * n) + 10
        ELSE CURRENT_DATE - (100 - 2 * n) + 7 + (n % 5)
    END,
    CASE
        WHEN n % 10 IN (1, 2, 3, 4, 5, 0)
            THEN LEAST(CURRENT_DATE - (100 - 2 * n) + 3 + (n % 9), CURRENT_DATE)
    END,
    CASE
        WHEN n % 10 IN (1, 2, 3, 4, 5, 0) THEN 'completed'
        WHEN n % 10 IN (6, 7)             THEN 'in_progress'
        WHEN n % 10 = 8                   THEN 'accepted'
        ELSE 'cancelled'
    END,
    (ARRAY[
        'Не включается',
        'Разбит экран',
        'Быстро разряжается аккумулятор',
        'Перегревается и шумит',
        'Не заряжается',
        'Не загружается операционная система',
        'Залитие жидкостью',
        'Не работает клавиатура',
        'Пропало изображение',
        'Ошибка при печати'
    ])[(n % 10) + 1]
FROM generate_series(1, 50) AS g(n);

INSERT INTO order_items (order_id, service_id, quantity, unit_price)
SELECT
    o.n,
    s.service_id,
    1 + ((o.n + j.j) % 3),
    CASE WHEN o.n < 20 THEN ROUND(s.price * 0.9, 2) ELSE s.price END
FROM generate_series(1, 50) AS o(n)
CROSS JOIN generate_series(0, 3) AS j(j)
JOIN services s ON s.service_id = (((o.n * 3 + j.j * 4) % 10) + 1)
WHERE o.n NOT IN (9, 19)
  AND j.j <= (o.n % 4);
