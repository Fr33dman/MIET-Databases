# Лабораторная работа 3: «Объединяющие и вложенные запросы SQL»

***Вариант*** - 1

---

## Задание 1. COUNT(DISTINCT degree)

Запрос из условия:

```sql
WITH count_degree AS (SELECT DISTINCT degree FROM professors)
SELECT count(degree)
FROM count_degree;
```

***Результат:***

```
7
```

После замены на `count(*)`:

```sql
WITH count_degree AS (SELECT DISTINCT degree FROM professors)
SELECT count(*)
FROM count_degree; -- 8
```

***Результат:***

```
8
```

**Пояснение:** `count(col)` не считает `NULL`, поэтому выпало одно `NULL`-значение степени; `count(*)` считает все
строки, включая `NULL`, отсюда разница 7 vs 8.

---

## Задание 2. Запросы по варианту (1, 11, 21, 31, 41, 51, 61, 71, 81)

### Q1 - ФИО, должность, оклад, договор преподавателей

```sql
SELECT p.last_name,
       p.first_name,
       p.patronymic,
       p.current_position,
       p.salary,
       e.contract_number
FROM professors p
         LEFT JOIN employments e USING (professor_id)
ORDER BY p.last_name, p.first_name;
```

| № |    last_name | first_name |    patronymic |      current_position |       salary | contract_numer |
|:--|-------------:|-----------:|--------------:|----------------------:|-------------:|---------------:|
| 1 | Александрова | Александра | Александровна |                доцент | "$40,000.00" |         662255 |
| 2 | Александрова |      Елена |     Сергеевна |             ассистент | "$12,000.00" |         420200 |
| 3 |     Аркадина |      Ирина |    Николаевна | старший преподаватель | "$25,000.00" |         645255 |
| 4 |       Астров |     Михаил |       Львович |                доцент | "$75,000.00" |         152693 |
| 5 |     Баранова |   Виктория |          null |                доцент | "$85,000.00" |         234773 |

### Q11 - Группы + подразделения + руководители

```sql
SELECT sg.students_group_number, su.abbreviated_title, su.head_of_the_unit
FROM students_groups sg
         JOIN structural_units su ON su.structural_unit_id = sg.structural_unit_id
ORDER BY sg.students_group_number;
```

***Результаты:***

| №   | students_group_number | abbreviated_title |              head_of_the_unit |
|:----|----------------------:|------------------:|------------------------------:|
| 1   |                 ИБ-11 |            <null> |    Хорев Анатолий Анатольевич |
| 2   |                 ИБ-21 |            <null> |    Хорев Анатолий Анатольевич |
| 3   |                 ИБ-31 |            <null> |    Хорев Анатолий Анатольевич |
| 4   |                 ИБ-41 |            <null> |    Хорев Анатолий Анатольевич |
| 5   |                ИВТ-11 |              МПСУ | Переверзев Алексей Леонидович |                                                                             
| ... |                       |                   |                               |                                                                             
| 26  |                ИТД-41 |                ЦД |      Соколова Татьяна Юрьевна |        
| 27  |                ИТД-42 |                ЦД |      Соколова Татьяна Юрьевна |        

### Q21 - Кол-во отличников по дисциплинам с «Физика» по группам

```sql
SELECT sg.students_group_number, f.field_name, COUNT(*) AS excellent_count
FROM field_comprehensions fc
         JOIN students s ON s.student_id = fc.student_id
         JOIN students_groups sg ON sg.students_group_number = s.students_group_number
         JOIN fields f ON f.field_id = fc.field
WHERE fc.mark = 5
  AND f.field_name ILIKE '%физика%'
GROUP BY sg.students_group_number, f.field_name
ORDER BY students_group_number, field_name;
```

***Результаты:***

| №   | students_group_number |                                                 field_name | excellent_count |
|:----|----------------------:|-----------------------------------------------------------:|----------------:|
| 1   |                 ИБ-11 |                            Физика. Механика. Термодинамика |               5 |
| 2   |                 ИБ-11 |         Физика. Электричество и магнетизм. Волновая оптика |               6 |                               
| 3   |                 ИБ-21 |                   Физика. Квантовая оптика. Атомная физика |               6 |                                                  
| 4   |                 ИБ-21 |                            Физика. Механика. Термодинамика |               5 |                                                  
| 5   |                 ИБ-21 |         Физика. Электричество и магнетизм. Волновая оптика |               6 |                                                  
| ... |                       |                                                            |                 |                                                   
| 36  |                ИТД-42 | Физика. Механика. Термодинамика. Электричество и магнетизм |               2 |                                                          
| 37  |                ИТД-42 |                             Физика. Оптика. Атомная физика |               3 |                                                          

### Q31 - Совпадающие фамилии студентов и преподавателей

```sql
SELECT DISTINCT s.last_name,
                s.first_name AS student_first,
                s.students_group_number,
                p.first_name AS professor_first
FROM students s
         JOIN professors p ON lower(p.last_name) = lower(s.last_name)
ORDER BY s.last_name, s.first_name, p.first_name;
```

***Результаты:***

| №   | last_name | student_first | students_group_number | professor_first |
|:----|----------:|--------------:|----------------------:|----------------:|
| 1   |  Баранова |       Евгения |                 ИБ-41 |        Виктория |
| 2   |   Вавилов |        Михаил |                 ИБ-41 |          Сергей |
| 3   |    Иванов |         Артём |                 ИБ-21 |         Николай |
| 4   |   Иванова |      Виктория |                 ИБ-41 |            Анна |
| 5   |   Иванова |      Виктория |                 ИБ-41 |           Лилия |
| ... |           |               |                       |                 |
| 16  |     Орлов |        Герман |                 ИБ-41 |          Даниил |
| 17  |   Телегин |          Иван |                ИВТ-43 |            Илья |

### Q41 - Руководители подразделений + их дисциплины (если есть)

```sql
SELECT su.head_of_the_unit, su.abbreviated_title, f.field_name
FROM structural_units su
         LEFT JOIN fields f ON f.structural_unit_id = su.structural_unit_id
ORDER BY f.field_name DESC NULLS LAST, su.head_of_the_unit;
```

***Результаты:***

| №   |                  head_of_the_unit | abbreviated_title |                       field_name |
|:----|----------------------------------:|------------------:|---------------------------------:|
| 1   |     Переверзев Алексей Леонидович |              МПСУ |                   Электротехника | 
| 2   |     Переверзев Алексей Леонидович |              МПСУ |                   Электротехника | 
| 3   |     Переверзев Алексей Леонидович |              МПСУ |       Электроника и схемотехника | 
| 4   |     Переверзев Алексей Леонидович |              МПСУ | Электроника и импульсная техника | 
| 5   | Прокофьев Александр Александрович |              ВМ-1 |                 Численные методы | 
| ... |                                   |                   |                                  | 
| 160 |            Сергей Андреевич Лупин |               ИМО |                 Численные методы | 
| 161 |        Сергей Петрович Тимошенков |              НМСТ |                 Численные методы | 

### Q51 - Фамилии всех студентов и преподавателей (дубли оставить)

```sql
SELECT last_name, 'student' AS role
FROM students
UNION ALL
SELECT last_name, 'professor' AS role
FROM professors
ORDER BY last_name, role;
```

***Результаты:***

| №   | last_name |    role |
|:----|----------:|--------:|
| 1   |   Абрамов | student |
| 2   |     Адуев | student |
| 3   |     Адуев | student |
| 4   |    Адуева | student |
| 5   |    Адуева | student |
| ... |           |         |
| 552 | Щербацкий | student |
| 553 |      Юсов | student |

### Q61 - Группы: число студентов и число групп в подразделении

```sql
SELECT sg.students_group_number,
       COUNT(s.student_id) AS students_cnt,
       sg.structural_unit_id,
       ug.groups_cnt
FROM students_groups sg
         LEFT JOIN students s ON s.students_group_number = sg.students_group_number
         LEFT JOIN (SELECT structural_unit_id, COUNT(*) AS groups_cnt
                    FROM students_groups
                    GROUP BY structural_unit_id) ug ON ug.structural_unit_id = sg.structural_unit_id
GROUP BY sg.students_group_number, sg.structural_unit_id, ug.groups_cnt
ORDER BY students_cnt DESC;
```

***Результаты:***

| №   | students_group_number | students_cnt | structural_unit_id | groups_cnt |
|:----|----------------------:|-------------:|-------------------:|-----------:|
| 1   |                ИВТ-42 |           42 |                  1 |         13 |
| 2   |                 ИБ-41 |           40 |                  3 |          4 |
| 3   |                ИВТ-43 |           36 |                  1 |         13 |
| 4   |                ИВТ-41 |           36 |                  1 |         13 |
| 5   |                ИВТ-13 |           31 |                  1 |         13 |
| ... |                       |              |                    |            |
| 552 |                ИТД-31 |            0 |                  4 |         10 |
| 553 |                ИВТ-31 |            0 |                  1 |         13 |

### Q71 - Оценки по «Базы данных» выше средней по дисциплине

```sql
WITH bd AS (SELECT field_id FROM fields WHERE field_name ILIKE '%базы данных%'), avg_bd AS (
SELECT AVG (mark) AS avg_mark
FROM field_comprehensions
WHERE field IN (SELECT field_id FROM bd))
SELECT s.last_name, s.first_name, fc.mark
FROM field_comprehensions fc
         JOIN students s ON s.student_id = fc.student_id
WHERE fc.field IN (SELECT field_id FROM bd)
  AND fc.mark > (SELECT avg_mark FROM avg_bd)
ORDER BY s.last_name, s.first_name;
```

***Результаты:***

| №   | last_name | first_name | mark |
|:----|----------:|-----------:|-----:|
| 1   |   Абрамов |     Платон |    4 |
| 2   |     Адуев |  Александр |    4 |
| 3   |    Адуева |       Анна |    4 |
| 4   |    Адуева |   Лизавета |    4 |
| 5   |  Алексеев |       Иван |    4 |
| ... |           |            |      |
| 107 |    Штольц |     Андрей |    4 |
| 108 |      Юсов |       Аким |    5 |

### Q81 - Студенты старше среднего по своей группе (+ строка со средним)

```sql
WITH group_avg AS (SELECT students_group_number,
                          AVG(EXTRACT(epoch FROM age(current_date, birthday)) / 86400 / 365.25) AS avg_years
                   FROM students
                   GROUP BY students_group_number)
SELECT 'Средний возраст ' || ga.students_group_number AS label,
       NULL                                           AS last_name,
       NULL                                           AS first_name,
       ga.students_group_number,
       ROUND(ga.avg_years, 2)                         AS years
FROM group_avg ga
UNION ALL
SELECT NULL,
       s.last_name,
       s.first_name,
       s.students_group_number,
       ROUND(EXTRACT(epoch FROM age(current_date, s.birthday)) / 86400 / 365.25, 2)
FROM students s
         JOIN group_avg ga USING (students_group_number)
WHERE EXTRACT(epoch FROM age(current_date, s.birthday)) / 86400 / 365.25 > ga.avg_years
ORDER BY label DESC NULLS LAST, students_group_number, last_name, first_name;
```

***Результаты:***

| №   |                  label | last_name | first_name | students_group_number | years |
|:----|-----------------------:|----------:|-----------:|----------------------:|------:|
| 1   | Средний возраст ИТД-42 |           |            |                ИТД-42 | 23.29 |
| 2   | Средний возраст ИТД-41 |           |            |                ИТД-41 | 23.49 |
| 3   | Средний возраст ИТД-23 |           |            |                ИТД-23 | 21.93 |
| 4   | Средний возраст ИТД-22 |           |            |                ИТД-22 | 21.75 |
| 5   | Средний возраст ИТД-21 |           |            |                ИТД-21 |  21.7 |
| ... |                        |           |            |                       |       |
| 235 |                        | Огудалова |     Лариса |                ИТД-42 | 24.12 |
| 236 |                        |   Тафаева |       Юлия |                ИТД-42 | 23.57 |

---

## Задание 3. Три собственных запроса + представления

### V1. Нагрузка преподавателей (>3 дисциплин) - view `v_prof_course_load`

```sql
CREATE
OR REPLACE VIEW v_prof_course_load AS
SELECT p.professor_id,
       p.last_name,
       p.first_name,
       p.patronymic,
       COUNT(f.field_id) AS disciplines
FROM professors p
         LEFT JOIN fields f ON f.professor_id = p.professor_id
GROUP BY p.professor_id, p.last_name, p.first_name, p.patronymic
HAVING COUNT(f.field_id) > 3;

SELECT *
FROM v_prof_course_load;
```

***Результаты:***

| №  | professor_id |  last_name | first_name |   patronymic | disciplines |
|:---|-------------:|-----------:|-----------:|-------------:|------------:|
| 1  |       860003 |   Карамзин |    Николай |   Михайлович |           6 |
| 2  |       890001 |        Шоу |        Арч |              |           7 |
| 3  |       810001 |    Широков |    Василий |     Иванович |           4 |
| 4  |       850001 |   Березина |    Наталия | Владимировна |           9 |
| 5  |       840004 |   Зарецкая |  Валентина |    Денисовна |           5 |
| 6  |       805001 |    Вавилов |     Сергей |     Иванович |           4 |
| 7  |       810005 |     Марков |     Виктор |   Дмитриевич |           7 |
| 8  |       870001 |     Толкин |       Джон |              |           4 | 
| 9  |       850002 |      Орлов |     Даниил |     Павлович |           7 | 
| 10 |       850004 | Плотникова |      Мария |     Марковна |           5 | 
| 11 |       830001 |    Копылов |       Петр |  Геннадиевич |           4 |

### V2. Средний балл по группам - view `v_group_avg_mark`

```sql
CREATE
OR REPLACE VIEW v_group_avg_mark AS
WITH marks AS (
  SELECT s.students_group_number, fc.mark
  FROM field_comprehensions fc
  JOIN students s ON s.student_id = fc.student_id
  WHERE fc.mark IS NOT NULL
)
SELECT students_group_number,
       ROUND(AVG(mark)::numeric, 2) AS avg_mark,
       COUNT(*)                     AS marks_cnt
FROM marks
GROUP BY students_group_number;

SELECT *
FROM v_group_avg_mark;
```

***Результаты:***

| №   | students_group_number | avg_mark | marks_cnt |
|:----|----------------------:|---------:|----------:|
| 1   |                ИТД-42 |     3.61 |      1251 |
| 2   |                ИТД-41 |     3.61 |      1071 |
| 3   |                 ИБ-11 |     3.61 |       352 |
| 4   |                ИВТ-43 |     3.59 |      1820 |
| 5   |                ИВТ-12 |     3.62 |       304 |
| ... |                       |          |           |
| 20  |                ИТД-11 |     3.56 |       342 |
| 21  |               ИВТ-21В |     3.58 |       372 |

### V3. Контакты людей (студенты + преподаватели) - view `v_people_contacts`

```sql
CREATE
OR REPLACE VIEW v_people_contacts AS
SELECT last_name,
       first_name,
       patronymic,
       email,
       'student' AS role
FROM students
UNION ALL
SELECT last_name,
       first_name,
       patronymic,
       NULL::text AS email, 'professor' AS role
FROM professors;

SELECT *
FROM v_people_contacts;
```

***Результаты:***

| №   |    last_name | first_name | patronymic |                      email |      role |
|:----|-------------:|-----------:|-----------:|---------------------------:|----------:|
| 1   | Верховенский |       Петр | Степанович |   VerhovenskijPetr@miet.ru |   student |
| 2   | Верховенский |     Степан | Трофимович | VerhovenskijStepan@miet.ru |   student |
| 3   |   Виргинская |      Арина | Прохоровна |   VirginskajaArina@miet.ru |   student |
| 4   |      Гаганов |    Артемий |   Павлович |     GaganovArtemij@miet.ru |   student |
| 5   |      Гаганов |      Павел |   Павлович |       GaganovPavel@miet.ru |   student |
| ... |              |            |            |                            |           |
| 552 |     Харламов |    Валерий |  Борисович |                            | professor |
| 553 |   Канторович |     Леонид | Витальевич |                            | professor |

---

## Контрольные вопросы (кратко)

- Чем отличается перечисление таблиц через запятую от `INNER JOIN`?  
  Семантически эквивалентно `INNER JOIN ... ON` при вынесенном условии в `WHERE`, но `JOIN` читается явнее и позволяет
  OUTER/CROSS/USING.
- Для чего `LEFT/RIGHT/FULL OUTER JOIN`?  
  Вернуть все строки левой/правой/обеих таблиц, заполняя несовпавшие значения `NULL`.
- Коррелированный vs некоррелированный подзапрос?  
  Некоррелированный независим и выполняется один раз; коррелированный ссылается на внешние поля и выполняется построчно.
- Соединение vs объединение таблиц?  
  JOIN добавляет столбцы по условию, UNION/INTERSECT/EXCEPT складывают/фильтруют строки с одинаковой структурой.
- CTE vs вложенный запрос?  
  CTE читаемее, может использоваться многократно в запросе; вложенный выполняется в месте встраивания.
- Представление vs запрос?  
  VIEW сохраняет запрос под именем, дает повторно использовать как таблицу; фактически это логический слой над базовыми
  данными.

