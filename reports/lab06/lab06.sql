/*
Лабораторная работа № 6
Выполнил студент группы ИВТ-41В
Кобзарь Григорий Владимирович
*/

-- 1
-- Скрипт: количество оценок 5/4/3/2
\timing on
DO $$
DECLARE c2 int; c3 int; c4 int; c5 int;
BEGIN
SELECT COUNT(*) FILTER (WHERE mark=2),
    COUNT(*) FILTER (WHERE mark=3),
    COUNT(*) FILTER (WHERE mark=4),
    COUNT(*) FILTER (WHERE mark=5)
INTO c2, c3, c4, c5
FROM field_comprehensions;
RAISE NOTICE 'Оценки: 5=% 4=% 3=% 2=%', c5, c4, c3, c2;
END$$;
\timing off

-- 2
-- Скрипт: шифр Цезаря для названий дисциплин
CREATE OR REPLACE FUNCTION caesar_shift(txt text, k int DEFAULT 3)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE
alph_upper constant text := 'АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ';
  alph_lower constant text := 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя';
  res text := ''; ch text; pos int;
BEGIN
FOR i IN 1..char_length(txt) LOOP
    ch := substr(txt, i, 1);
    pos := strpos(alph_upper, ch);
    IF pos > 0 THEN
      res := res || substr(alph_upper, ((pos-1 + k) % length(alph_upper)) + 1, 1);
ELSE
      pos := strpos(alph_lower, ch);
      IF pos > 0 THEN
        res := res || substr(alph_lower, ((pos-1 + k) % length(alph_lower)) + 1, 1);
ELSE
        res := res || ch;
END IF;
END IF;
END LOOP;
RETURN res;
END;
$$;

SELECT caesar_shift(field_name, 3) AS encrypted
FROM fields ORDER BY field_name LIMIT 10;

-- 3
-- Процедура перемещения студента в другую группу
CREATE OR REPLACE PROCEDURE move_student(p_student_id integer, p_new_group varchar)
    LANGUAGE SQL AS $$
UPDATE students
SET students_group_number = p_new_group
WHERE student_id = p_student_id;
$$;

DO $$
DECLARE sid int;
DECLARE sgn varchar;
BEGIN
    SELECT student_id INTO sid FROM students LIMIT 1;
    SELECT students_group_number INTO sgn FROM students WHERE student_id = sid;
    RAISE NOTICE 'Student id: %', sid;
    RAISE NOTICE 'Group before: %', sgn;
    CALL move_student(sid, 'ИВТ-11');
    SELECT students_group_number INTO sgn FROM students WHERE student_id = sid;
    RAISE NOTICE 'Group after: %', sgn;
END$$;

-- 4
-- Функция: количество студентов в группе
CREATE OR REPLACE FUNCTION count_students_in_group(p_group varchar)
    RETURNS integer LANGUAGE SQL AS $$
SELECT COUNT(*) FROM students WHERE students_group_number = p_group;
$$;

SELECT count_students_in_group('ИВТ-11');

-- 5
-- Функция: ближайшая по звучанию фамилия
CREATE EXTENSION IF NOT EXISTS fuzzystrmatch;

CREATE OR REPLACE FUNCTION closest_last_name(p_input text)
    RETURNS text LANGUAGE SQL AS $$
SELECT last_name
FROM (
         SELECT last_name,
                levenshtein(lower(last_name), lower(p_input)) AS dist,
                difference(last_name, p_input) AS diff
         FROM (
                  SELECT DISTINCT last_name FROM students
                  UNION
                  SELECT DISTINCT last_name FROM professors
              ) names
     ) t
ORDER BY dist, diff DESC, last_name
LIMIT 1;
$$;

select closest_last_name('ПИВОнов');

-- 6
-- Триггер: запрет понижения оценок
CREATE OR REPLACE FUNCTION trg_no_grade_decrease()
    RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND NEW.mark < OLD.mark THEN
        RAISE EXCEPTION 'Нельзя понижать оценку: old=%, new=%', OLD.mark, NEW.mark;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS no_grade_decrease ON field_comprehensions;
CREATE TRIGGER no_grade_decrease
    BEFORE UPDATE OF mark ON field_comprehensions
    FOR EACH ROW EXECUTE FUNCTION trg_no_grade_decrease();

-- 7
-- Триггер: рост зарплаты при увеличении стажа (+10% за год)
CREATE OR REPLACE FUNCTION trg_raise_salary_on_experience()
    RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE delta int; current_salary numeric;
BEGIN
    delta := COALESCE(NEW.experience,0) - COALESCE(OLD.experience,0);
    IF delta > 0 THEN
        current_salary := (NEW.salary)::numeric;
        current_salary := current_salary * power(1.1, delta);
        NEW.salary := current_salary::money;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS raise_salary_on_experience ON professors;
CREATE TRIGGER raise_salary_on_experience
    BEFORE UPDATE OF experience ON professors
    FOR EACH ROW EXECUTE FUNCTION trg_raise_salary_on_experience();
