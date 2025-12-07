/*
Лабораторная работа № 4
Выполнил студент группы ИВТ-41В
Кобзарь Григорий Владимирович
*/

-- 1
-- Убрать ограничение «только один преподаватель на дисциплину»
DROP VIEW IF EXISTS v_prof_course_load;

BEGIN;

CREATE TABLE IF NOT EXISTS field_professors
(
    field
    UUID
    NOT
    NULL
    REFERENCES
    fields
(
    field_id
) ON DELETE CASCADE,
    professor_id INTEGER NOT NULL REFERENCES professors
(
    professor_id
)
  ON DELETE CASCADE,
    PRIMARY KEY
(
    field,
    professor_id
)
    );

INSERT INTO field_professors(field, professor_id)
SELECT field_id, professor_id
FROM fields ON CONFLICT DO NOTHING;
ALTER TABLE fields DROP CONSTRAINT IF EXISTS fields_professor_id_fkey;
ALTER TABLE fields DROP COLUMN IF EXISTS professor_id;

COMMIT;

CREATE
OR REPLACE VIEW v_prof_course_load AS
SELECT p.professor_id,
       p.last_name,
       p.first_name,
       p.patronymic,
       COUNT(fp.field) AS disciplines
FROM professors p
         LEFT JOIN field_professors fp ON fp.professor_id = p.professor_id
GROUP BY p.professor_id, p.last_name, p.first_name, p.patronymic
HAVING COUNT(fp.field) > 3;

SELECT * FROM v_prof_course_load;

-- 2
-- Добавить цвет студенческого билета
ALTER TABLE student_ids
    ADD COLUMN IF NOT EXISTS id_color VARCHAR (10) NOT NULL DEFAULT 'blue'
    CHECK (id_color IN ('blue','white','green'));

-- 3
--  Студенческий офис
CREATE TABLE IF NOT EXISTS student_offices
(
    office_id
    SERIAL
    PRIMARY
    KEY,
    title
    TEXT
    NOT
    NULL,
    location
    TEXT,
    phone
    VARCHAR
(
    20
)
    );

CREATE TABLE IF NOT EXISTS office_services
(
    service_id
    SERIAL
    PRIMARY
    KEY,
    office_id
    INTEGER
    NOT
    NULL
    REFERENCES
    student_offices
(
    office_id
) ON DELETE CASCADE,
    service_name TEXT NOT NULL,
    description TEXT
    );

CREATE TABLE IF NOT EXISTS office_appointments
(
    appointment_id
    SERIAL
    PRIMARY
    KEY,
    office_id
    INTEGER
    NOT
    NULL
    REFERENCES
    student_offices
(
    office_id
) ON DELETE CASCADE,
    service_id INTEGER REFERENCES office_services
(
    service_id
)
  ON DELETE SET NULL,
    student_id INTEGER NOT NULL REFERENCES students
(
    student_id
)
  ON DELETE CASCADE,
    requested_at TIMESTAMP NOT NULL DEFAULT now
(
),
    status VARCHAR
(
    20
) NOT NULL DEFAULT 'pending'
    CHECK
(
    status
    IN
(
    'pending',
    'scheduled',
    'done',
    'cancelled'
)),
    preferred_date DATE,
    notes TEXT
    );