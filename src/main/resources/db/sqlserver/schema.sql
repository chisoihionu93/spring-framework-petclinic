IF OBJECT_ID('vet_specialties', 'U') IS NOT NULL DROP TABLE vet_specialties;
IF OBJECT_ID('visits', 'U') IS NOT NULL DROP TABLE visits;
IF OBJECT_ID('pets', 'U') IS NOT NULL DROP TABLE pets;
IF OBJECT_ID('vets', 'U') IS NOT NULL DROP TABLE vets;
IF OBJECT_ID('specialties', 'U') IS NOT NULL DROP TABLE specialties;
IF OBJECT_ID('types', 'U') IS NOT NULL DROP TABLE types;
IF OBJECT_ID('owners', 'U') IS NOT NULL DROP TABLE owners;

CREATE TABLE vets (
  id INT IDENTITY(1,1) PRIMARY KEY,
  first_name VARCHAR(30),
  last_name VARCHAR(30)
);
CREATE INDEX vets_last_name ON vets (last_name);

CREATE TABLE specialties (
  id INT IDENTITY(1,1) PRIMARY KEY,
  name VARCHAR(80)
);
CREATE INDEX specialties_name ON specialties (name);

CREATE TABLE vet_specialties (
  vet_id INT NOT NULL,
  specialty_id INT NOT NULL,
  CONSTRAINT fk_vet_specialties_vets FOREIGN KEY (vet_id) REFERENCES vets (id),
  CONSTRAINT fk_vet_specialties_specialties FOREIGN KEY (specialty_id) REFERENCES specialties (id),
  CONSTRAINT uq_vet_specialties UNIQUE (vet_id, specialty_id)
);

CREATE TABLE types (
  id INT IDENTITY(1,1) PRIMARY KEY,
  name VARCHAR(80)
);
CREATE INDEX types_name ON types (name);

CREATE TABLE owners (
  id INT IDENTITY(1,1) PRIMARY KEY,
  first_name VARCHAR(30),
  last_name VARCHAR(30),
  address VARCHAR(255),
  city VARCHAR(80),
  telephone VARCHAR(20)
);
CREATE INDEX owners_last_name ON owners (last_name);

CREATE TABLE pets (
  id INT IDENTITY(1,1) PRIMARY KEY,
  name VARCHAR(30),
  birth_date DATE,
  type_id INT NOT NULL,
  owner_id INT NOT NULL,
  CONSTRAINT fk_pets_owners FOREIGN KEY (owner_id) REFERENCES owners (id),
  CONSTRAINT fk_pets_types FOREIGN KEY (type_id) REFERENCES types (id)
);
CREATE INDEX pets_name ON pets (name);

CREATE TABLE visits (
  id INT IDENTITY(1,1) PRIMARY KEY,
  pet_id INT NOT NULL,
  visit_date DATE,
  description VARCHAR(255),
  CONSTRAINT fk_visits_pets FOREIGN KEY (pet_id) REFERENCES pets (id)
);
CREATE INDEX visits_pet_id ON visits (pet_id);
