/*
Лабораторная работа № 2
Выполнил студент группы ИВТ-41В
Кобзарь Григорий Владимирович
*/

-- 1
-- Исследование типов данных (сумма 100 000 × 999.99)

-- Используем real тип
DO $$
DECLARE
summ real := 0.0;
BEGIN
FOR i IN 1..100000 LOOP
        summ := summ + 999.99;
END LOOP;
    RAISE NOTICE 'Summ real = %', summ;
    RAISE NOTICE 'Diff real = %', 99999000.00 - summ;
END
$$;

-- Используем numeric тип
DO $$
DECLARE
summ numeric := 0.0;
BEGIN
FOR i IN 1..100000 LOOP
        summ := summ + 999.99;
END LOOP;
    RAISE NOTICE 'Summ numeric = %', summ;
    RAISE NOTICE 'Diff numeric = %', 99999000.00 - summ;
END
$$;

-- Используем money тип
DO $$
DECLARE
summ money := '0.00';
BEGIN
FOR i IN 1..100000 LOOP
        summ := summ + '999.99'::money;
END LOOP;
    RAISE NOTICE 'Summ money = %', summ;
    RAISE NOTICE 'Diff money = %', '99999000.00'::money - summ;
END
$$;

-- 2
-- Запросы по варианту

-- Студенты группы ИВТ-41 по возрасту
SELECT student_id, last_name, first_name, patronymic, birthday,
       age(current_date, birthday) AS age
FROM students
WHERE students_group_number = 'ИВТ-41'
ORDER BY birthday;

-- Список всех дисциплин по возрастанию field_id
SELECT field_id, field_name
FROM fields
ORDER BY field_id;

-- Число оценок 2/3/4/5
SELECT mark, COUNT(*) AS cnt
FROM field_comprehensions
GROUP BY mark
ORDER BY mark;

-- Дисциплины с количеством «долгов» (mark=2) > 50
SELECT field AS field_id, COUNT(*) AS debtors
FROM field_comprehensions
WHERE mark = 2
GROUP BY field
HAVING COUNT(*) > 50
ORDER BY debtors DESC;

-- Весь 3‑й курс ИБ (группы ИБ-3*) по возрасту
SELECT student_id, last_name, first_name, patronymic, birthday,
       age(current_date, birthday) AS age, students_group_number
FROM students
WHERE students_group_number LIKE 'ИБ-3%'
ORDER BY birthday;

-- Студенты, родившиеся зимой (12, 1, 2)
SELECT student_id, last_name, first_name, patronymic, birthday
FROM students
WHERE EXTRACT(MONTH FROM birthday) IN (12,1,2)
ORDER BY birthday;

-- Фамилии на «К…», но без окончания «ар», с количеством повторений >1
SELECT last_name, COUNT(*) AS cnt
FROM students
WHERE last_name ILIKE 'К%'
  AND RIGHT(last_name, 2) <> 'ар'
GROUP BY last_name
HAVING COUNT(*) > 1
ORDER BY cnt DESC, last_name;

-- Группы, где студентов, рожденных ранее 01.01.2004, больше 20
SELECT students_group_number, COUNT(*) AS cnt
FROM students
WHERE birthday < '2004-01-01'
GROUP BY students_group_number
HAVING COUNT(*) > 20
ORDER BY cnt DESC, students_group_number;

-- 3
-- 7 собственных запросов

-- Топ‑5 студентов по средней оценке (при равенстве - по числу оценок)
WITH avg_marks AS (
  SELECT student_id, ROUND(AVG(mark)::numeric,2) AS avg_mark, COUNT(*) AS cnt
  FROM field_comprehensions
  GROUP BY student_id
)
SELECT s.student_id, s.last_name, s.first_name, s.patronymic, a.avg_mark, a.cnt
FROM avg_marks a
         JOIN students s USING (student_id)
ORDER BY a.avg_mark DESC, a.cnt DESC, s.student_id
    LIMIT 5;

-- Число студентов по форме обучения
SELECT sg.enrolment_status, COUNT(*) AS students_count
FROM students s
         JOIN students_groups sg USING (students_group_number)
GROUP BY sg.enrolment_status
ORDER BY students_count DESC;

-- Средний ZET дисциплин по семестрам
SELECT semester,
       ROUND(AVG(zet)::numeric,2) AS avg_zet,
       COUNT(*) AS disciplines
FROM fields
GROUP BY semester
ORDER BY semester;

-- Топ‑5 подразделений по суммарной нагрузке (wage_rate)
SELECT structural_unit_id, ROUND(SUM(wage_rate)::numeric,2) AS total_wage_rate, COUNT(*) AS contracts
FROM employments
GROUP BY structural_unit_id
ORDER BY total_wage_rate DESC
    LIMIT 5;

-- Топ‑5 окладов преподавателей
SELECT professor_id, last_name, first_name, patronymic, current_position, salary
FROM professors
ORDER BY salary DESC NULLS LAST
    LIMIT 5;

-- Группы с пропущенными отчествами (нет таких)
SELECT students_group_number, COUNT(*) AS no_patronymic
FROM students
WHERE patronymic IS NULL
GROUP BY students_group_number
ORDER BY no_patronymic DESC, students_group_number
    LIMIT 5;

-- Топ доменов студенческих e-mail
SELECT split_part(email, '@', 2) AS domain, COUNT(*) AS cnt
FROM students
WHERE email IS NOT NULL
GROUP BY domain
ORDER BY cnt DESC, domain
    LIMIT 5;
