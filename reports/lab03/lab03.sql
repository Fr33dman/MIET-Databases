/*
Лабораторная работа № 3
Выполнил студент группы ИВТ-41В
Кобзарь Григорий Владимирович
*/

-- 1
-- COUNT(DISTINCT degree)

-- Считаем через count(degree) (null значение не посчитает - поэтому 7)
WITH count_degree AS (SELECT DISTINCT degree FROM professors)
SELECT count(degree) FROM count_degree;

-- Считаем через count(*) (посчитает все строки в выдаче - поэтому 8)
WITH count_degree AS (SELECT DISTINCT degree FROM professors)
SELECT count(*) FROM count_degree;

-- 2
-- Запросы по варианту

-- ФИО, должность, оклад, договор преподавателей
SELECT p.last_name, p.first_name, p.patronymic,
       p.current_position, p.salary, e.contract_number
FROM professors p
         LEFT JOIN employments e USING (professor_id)
ORDER BY p.last_name, p.first_name;

-- Группы + подразделения + руководители
SELECT sg.students_group_number, su.abbreviated_title, su.head_of_the_unit
FROM students_groups sg
JOIN structural_units su ON su.structural_unit_id = sg.structural_unit_id
ORDER BY sg.students_group_number;

-- Кол-во отличников по дисциплинам с «Физика» по группам
SELECT sg.students_group_number, f.field_name, COUNT(*) AS excellent_count
FROM field_comprehensions fc
         JOIN students s ON s.student_id = fc.student_id
         JOIN students_groups sg ON sg.students_group_number = s.students_group_number
         JOIN fields f ON f.field_id = fc.field
WHERE fc.mark = 5
  AND f.field_name ILIKE '%физика%'
GROUP BY sg.students_group_number, f.field_name
ORDER BY students_group_number, field_name;

-- Совпадающие фамилии студентов и преподавателей
SELECT DISTINCT s.last_name, s.first_name AS student_first,
                s.students_group_number, p.first_name AS professor_first
FROM students s
         JOIN professors p ON lower(p.last_name) = lower(s.last_name)
ORDER BY s.last_name, s.first_name, p.first_name;

-- Руководители подразделений + их дисциплины (если есть)
SELECT su.head_of_the_unit, su.abbreviated_title, f.field_name
FROM structural_units su
         LEFT JOIN fields f ON f.structural_unit_id = su.structural_unit_id
ORDER BY f.field_name DESC NULLS LAST, su.head_of_the_unit;

-- Фамилии всех студентов и преподавателей (дубли оставить)
SELECT last_name, 'student' AS role FROM students
UNION ALL
SELECT last_name, 'professor' AS role FROM professors
ORDER BY last_name, role;

-- Группы: число студентов и число групп в подразделении
SELECT sg.students_group_number,
       COUNT(s.student_id) AS students_cnt,
       sg.structural_unit_id,
       ug.groups_cnt
FROM students_groups sg
         LEFT JOIN students s ON s.students_group_number = sg.students_group_number
         LEFT JOIN (
    SELECT structural_unit_id, COUNT(*) AS groups_cnt
    FROM students_groups GROUP BY structural_unit_id
) ug ON ug.structural_unit_id = sg.structural_unit_id
GROUP BY sg.students_group_number, sg.structural_unit_id, ug.groups_cnt
ORDER BY students_cnt DESC;

-- Оценки по «Базы данных» выше средней по дисциплине
WITH bd AS (SELECT field_id FROM fields WHERE field_name ILIKE '%базы данных%'),
     avg_bd AS (SELECT AVG(mark) AS avg_mark FROM field_comprehensions WHERE field IN (SELECT field_id FROM bd))
SELECT s.last_name, s.first_name, fc.mark
FROM field_comprehensions fc
         JOIN students s ON s.student_id = fc.student_id
WHERE fc.field IN (SELECT field_id FROM bd)
  AND fc.mark > (SELECT avg_mark FROM avg_bd)
ORDER BY s.last_name, s.first_name;

-- Студенты старше среднего по своей группе (+ строка со средним)
WITH group_avg AS (
    SELECT students_group_number,
           AVG(EXTRACT(epoch FROM age(current_date, birthday))/86400/365.25) AS avg_years
    FROM students GROUP BY students_group_number
)
SELECT 'Средний возраст '||ga.students_group_number AS label, NULL AS last_name,
       NULL AS first_name, ga.students_group_number, ROUND(ga.avg_years,2) AS years
FROM group_avg ga
UNION ALL
SELECT NULL, s.last_name, s.first_name, s.students_group_number,
       ROUND(EXTRACT(epoch FROM age(current_date, s.birthday))/86400/365.25,2)
FROM students s JOIN group_avg ga USING (students_group_number)
WHERE EXTRACT(epoch FROM age(current_date, s.birthday))/86400/365.25 > ga.avg_years
ORDER BY label DESC NULLS LAST, students_group_number, last_name, first_name;

-- 3
-- Три собственных запроса + представления

-- Нагрузка преподавателей (>3 дисциплин) - view `v_prof_course_load`
CREATE OR REPLACE VIEW v_prof_course_load AS
SELECT p.professor_id, p.last_name, p.first_name, p.patronymic,
       COUNT(f.field_id) AS disciplines
FROM professors p
         LEFT JOIN fields f ON f.professor_id = p.professor_id
GROUP BY p.professor_id, p.last_name, p.first_name, p.patronymic
HAVING COUNT(f.field_id) > 3;

SELECT * FROM v_prof_course_load;

-- Средний балл по группам - view `v_group_avg_mark`
CREATE OR REPLACE VIEW v_group_avg_mark AS
WITH marks AS (
    SELECT s.students_group_number, fc.mark
    FROM field_comprehensions fc
             JOIN students s ON s.student_id = fc.student_id
    WHERE fc.mark IS NOT NULL
)
SELECT students_group_number,
       ROUND(AVG(mark)::numeric,2) AS avg_mark,
       COUNT(*) AS marks_cnt
FROM marks
GROUP BY students_group_number;

SELECT * FROM v_group_avg_mark;

-- Контакты людей (студенты + преподаватели) - view `v_people_contacts`
CREATE OR REPLACE VIEW v_people_contacts AS
SELECT last_name,
       first_name,
       patronymic,
       email,
       'student' AS role FROM students
UNION ALL
SELECT last_name,
       first_name,
       patronymic,
       NULL::text AS email,
       'professor' AS role FROM professors;

SELECT * FROM v_people_contacts;


