/*
Лабораторная работа № 7
Выполнил студент группы ИВТ-41В
Кобзарь Григорий Владимирович
*/

-- 1
-- Исследование производительности (1 млн строк attendance)

DROP TABLE IF EXISTS attendance;
CREATE TABLE attendance(
   attendance_id SERIAL PRIMARY KEY,
   generated_code VARCHAR(64),
   person_id integer REFERENCES student_ids(student_id),
   enter_time timestamp,
   exit_time  timestamp
);

\timing on
DO $$
DECLARE enter_time timestamp; exit_time timestamp; person_id integer; enter_id varchar(64);
BEGIN
FOR i IN 1..1000000 LOOP
    enter_time := to_timestamp(random() * (extract(epoch from '2023-12-31'::date) - extract(epoch from '2023-01-01'::date)) + extract(epoch from '2023-01-01'::date));
    exit_time  := enter_time + (floor(random() * 36000 + 1)*'1 second'::interval);
SELECT student_id INTO person_id FROM students ORDER BY random() LIMIT 1;
enter_id := md5(random()::text);
INSERT INTO attendance(generated_code, person_id, enter_time, exit_time)
VALUES(enter_id, person_id, enter_time, exit_time);
END LOOP;
END$$;
\timing off

CREATE INDEX IF NOT EXISTS idx_attendance_generated_code ON attendance(generated_code);
CREATE INDEX IF NOT EXISTS idx_attendance_person_id ON attendance(person_id);


EXPLAIN ANALYZE SELECT * FROM attendance
WHERE generated_code LIKE '%a'
ORDER BY generated_code;

-- 3
-- Транзакции (Polygraph Sharikov, ИВТ-42, student_id=873305)

-- В окне 1
BEGIN;
UPDATE field_comprehensions
SET mark = 5
WHERE student_id = 873305
  AND field IN (SELECT field_id FROM fields WHERE field_name = 'Операционные системы');

INSERT INTO field_comprehensions(student_id, field, mark)
SELECT 873305, field_id, 5
FROM fields WHERE field_name = 'Базы данных';
-- Проверка внутри транзакции
SELECT field, mark FROM field_comprehensions WHERE student_id=873305;
-- COMMIT или ROLLBACK
COMMIT;
END;

-- Итеративно выполняем в окне 2 пока дергаем запросы в окне 1
BEGIN ISOLATION LEVEL READ UNCOMMITTED;
SELECT field, mark FROM field_comprehensions WHERE student_id=873305 AND mark = 5;
END;

BEGIN ISOLATION LEVEL REPEATABLE READ ;
SELECT field, mark FROM field_comprehensions WHERE student_id=873305 AND mark = 5;
END;

BEGIN ISOLATION LEVEL READ COMMITTED ;
SELECT field, mark FROM field_comprehensions WHERE student_id=873305 AND mark = 5;
END;

BEGIN ISOLATION LEVEL SERIALIZABLE ;
SELECT field, mark FROM field_comprehensions WHERE student_id=873305 AND mark = 5;
END;
