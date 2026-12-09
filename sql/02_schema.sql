CREATE TYPE Status AS ENUM (
    'принятый',
    'выполняемый',
    'завершённый',
    'отменённый'
);


CREATE TABLE Client(
    id SERIAL PRIMARY KEY,
    Full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL
);

CREATE TABLE Services(
    id SERIAL PRIMARY KEY,
    Name TEXT NOT NULL UNIQUE,
    Description TEXT NOT NULL
);

CREATE TABLE Specialist(
    id SERIAL PRIMARY KEY,
    Full_name VARCHAR(100) NOT NULL,
    Phone VARCHAR(20) NOT NULL
);

CREATE TABLE Catalogs(
    id SERIAL PRIMARY KEY,
    Services_id INTEGER NOT NULL,
    CONSTRAINT fk_Services FOREIGN KEY (Services_id) REFERENCES Services(id)
);

CREATE TABLE Devices(
    id SERIAL PRIMARY KEY,
    Client_id INTEGER NOT NULL,
    Name TEXT NOT NULL,
    CONSTRAINT fk_Client FOREIGN KEY (Client_id) REFERENCES Client(id)
);

CREATE TABLE Orders(
    id SERIAL PRIMARY KEY,
    Specialist_id INTEGER NOT NULL,
    Catalogs_id INTEGER NOT NULL,
    Devices_id INTEGER NOT NULL,
    Date_start DATE NOT NULL,
    Date_finish DATE,
    Status Status NOT NULL,
    CONSTRAINT fk_Specialist FOREIGN KEY (Specialist_id) REFERENCES Specialist(id),
    CONSTRAINT fk_Catalogs FOREIGN KEY (Catalogs_id) REFERENCES Catalogs(id),
    CONSTRAINT fk_Devices FOREIGN KEY (Devices_id) REFERENCES Devices(id)
);