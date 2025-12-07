# Лабораторная работа 2: «Оператор SELECT языка SQL»

***Вариант*** - 1

---

## Задание 1. Исследование типов данных (сумма 100 000 × 999.99)

Запускал три DO-блока с типами `real`, `numeric`, `money`.

```sql
DO
$$
DECLARE
summ real := 0.0;
BEGIN
FOR i IN 1..100000 LOOP
        summ := summ + 999.99;
END LOOP;
    RAISE
NOTICE 'Summ real = %', summ;
    RAISE
NOTICE 'Diff real = %', 99999000.00 - summ;
END
$$;
```

```sql
DO
$$
DECLARE
summ numeric := 0.0;
BEGIN
FOR i IN 1..100000 LOOP
        summ := summ + 999.99;
END LOOP;
    RAISE
NOTICE 'Summ numeric = %', summ;
    RAISE
NOTICE 'Diff numeric = %', 99999000.00 - summ;
END
$$;
```

```sql
DO
$$
DECLARE
summ money := '0.00';
BEGIN
FOR i IN 1..100000 LOOP
        summ := summ + '999.99'::money;
END LOOP;
    RAISE
NOTICE 'Summ money = %', summ;
    RAISE
NOTICE 'Diff money = %', '99999000.00'::money - summ;
END
$$;
```

***Результаты:***

- `real`: `Summ real = 9.999999e+07`, `Diff real = -992` (потеря точности из‑за двоичной плавающей арифметики).
- `numeric`: `Summ numeric = 99999000.00`, `Diff numeric = 0.00`.
- `money`: `Summ money = $99,999,000.00`, `Diff money = $0.00`.

**Вывод:** тип `real` накапливает ошибку при 100 000 операций; для денег использовать `numeric`/`money`.

---

## Задание 2. Запросы по варианту

### Q1. Студенты группы ИВТ-41 по возрасту

```sql
SELECT student_id,
       last_name,
       first_name,
       patronymic,
       birthday,
       age(current_date, birthday) AS age
FROM students
WHERE students_group_number = 'ИВТ-41'
ORDER BY birthday;
```

***Результаты:***

| №   | student_id | last_name   | first_name | patronymic   | birthday   | age         |
|:----|:-----------|:------------|:-----------|:-------------|:-----------|:------------|
| 1   | 890768     | Корзухин    | Парамон    | Ильич        | 2001-02-18 | 24y 9m 16d  |
| 2   | 899834     | Мышлаевский | Виктор     | Викторович   | 2001-05-07 | 24y 6m 30d  |
| 3   | 824514     | Хлудов      | Роман      | Валерьянович | 2001-07-03 | 24y 5m 3d   |
| ... |            |             |            |              |            |             |
| 18  | 895803     | Тальберг    | Сергей     | Иванович     | 2002-12-20 | 22y 11m 17d |

(18 строк)

### Q11. Список всех дисциплин по возрастанию `field_id`

```sql
SELECT field_id, field_name
FROM fields
ORDER BY field_id;
```

154 строк (см. вывод в таблице выше, сохранен в базе).

### Q21. Число оценок 2/3/4/5

```sql
SELECT mark, COUNT(*) AS cnt
FROM field_comprehensions
GROUP BY mark
ORDER BY mark;
```

***Результаты:***

| № | mark |  cnt |
|:--|:-----|-----:|
| 1 | 2    | 3375 |
| 2 | 3    | 3242 |
| 3 | 4    | 6496 |
| 4 | 5    | 3214 |
| 5 | NULL | 8672 |

### Q31. Дисциплины с количеством «долгов» (mark=2) > 50

```sql
SELECT field AS field_id, COUNT(*) AS debtors
FROM field_comprehensions
WHERE mark = 2
GROUP BY field
HAVING COUNT(*) > 50
ORDER BY debtors DESC;
```

***Результаты:***

| № |                             field_id | debtors |
|:--|-------------------------------------:|--------:|
| 1 | eb26c140-22a5-48e3-88fe-43caf2438c36 |      67 |
| 2 | 6dffbeb6-a8d1-47d6-8126-a68b819ef86b |      61 |
| 3 | f81d63d6-ccd0-4cf0-a13a-340c44b852af |      60 |
| 4 | 9b93d5b7-41ec-48be-93e4-a2a0e1af987a |      58 |
| 5 | 409ea86c-9026-4050-81b2-0669a82049ea |      58 |
| 6 | 6d301bcd-103d-47d9-947e-1dacea51c534 |      56 |
| 7 | ae6733d9-2b4d-42cd-a3fc-40f3f9f49d58 |      55 |
| 8 | 3aa1d2dd-f375-407b-ba6e-a66b3f330898 |      55 |
| 9 | d9212f67-d55c-49ad-81c0-1dd59fc955a6 |      54 |

### Q41. Весь 3‑й курс ИБ (группы `ИБ-3*`) по возрасту

```sql
SELECT student_id,
       last_name,
       first_name,
       patronymic,
       birthday,
       age(current_date, birthday) AS age,
       students_group_number
FROM students
WHERE students_group_number LIKE 'ИБ-3%'
ORDER BY birthday;
```

***Результаты:***

### Q51. Студенты, родившиеся зимой (12, 1, 2)

```sql
SELECT student_id, last_name, first_name, patronymic, birthday
FROM students
WHERE EXTRACT(MONTH FROM birthday) IN (12, 1, 2)
ORDER BY birthday;
```

***Результаты:***

| №   | student_id |    last_name | first_name | patronymic |   birthday |
|:----|-----------:|-------------:|-----------:|-----------:|-----------:|
| 1   |     830516 |    Белогубов |     Анисим | Панфилович | 1999-12-11 |
| 2   |     887243 |       Арнери |     Гаспар |            | 2000-02-22 |
| 3   |     831171 | Бальзаминова |      Павла |   Петровна | 2001-01-14 |
| 4   |     890768 |     Корзухин |    Парамон |      Ильич | 2001-02-18 |
| 5   |     828882 |     Кабанова |    Варвара |            | 2001-12-11 |
| ... |            |              |            |            |            |
| 121 |     864935 |       Шиншин |       Пётр | Николаевич | 2005-12-17 |
| 122 |     879826 |    Лебядкина |      Марья | Тимофеевна | 2005-12-18 |

122 строки (см. полный список в выводе psql).

### Q61. Фамилии на «К…», но без окончания «ар», с количеством повторений >1

```sql
SELECT last_name, COUNT(*) AS cnt
FROM students
WHERE last_name ILIKE 'К%'
  AND RIGHT(last_name, 2) <> 'ар'
GROUP BY last_name
HAVING COUNT (*) > 1
ORDER BY cnt DESC, last_name;
```

***Результаты:***

| №  |  last_name | cnt |
|:---|-----------:|----:|
| 1  |   Кирсанов |   5 |
| 2  |  Карамазов |   4 |
| 3  |   Кабанова |   3 |
| 4  |    Курагин |   3 |
| 5  |   Карагина |   2 |
| 6  | Карамазова |   2 |
| 7  |    Каренин |   2 |
| 8  |   Кузнецов |   2 |
| 9  |    Кузьмин |   2 |
| 10 |   Курагина |   2 |

### Q71. Группы, где студентов, рожденных ранее 01.01.2004, больше 20

```sql
SELECT students_group_number, COUNT(*) AS cnt
FROM students
WHERE birthday < '2004-01-01'
GROUP BY students_group_number
HAVING COUNT(*) > 20
ORDER BY cnt DESC, students_group_number;
```

***Результаты:***

| № | students_group_number | cnt |
|:--|----------------------:|----:|
| 1 |                ИВТ-32 |  26 |
| 2 |                 ИБ-31 |  22 |

---

## Задание 3. 7 собственных запросов

**S1. Топ‑5 студентов по средней оценке (при равенстве - по числу оценок)**

```sql
WITH avg_marks AS (SELECT student_id, ROUND(AVG(mark)::numeric, 2) AS avg_mark, COUNT(*) AS cnt
                   FROM field_comprehensions
                   GROUP BY student_id)
SELECT s.student_id, s.last_name, s.first_name, s.patronymic, a.avg_mark, a.cnt
FROM avg_marks a
         JOIN students s USING (student_id)
ORDER BY a.avg_mark DESC, a.cnt DESC, s.student_id LIMIT 5;
```

***Результаты:***

| № | student_id | last_name | first_name | patronymic | avg_mark | cnt |
|:--|-----------:|----------:|-----------:|-----------:|---------:|----:|
| 1 |     828170 |  Савельев |     Максим |    Юрьевич |     4.31 |  54 |
| 2 |     830114 |   Гаганов |      Павел |   Павлович |     4.19 |  55 |
| 3 |     816993 |    Лембке |       Юлия | Михайловна |     4.13 |  55 |
| 4 |     834421 |  Иртеньев |    Николай |   Петрович |     4.11 |  45 |
| 5 |     825852 |     Лобов |  Александр |       null |     4.06 |  55 |

**S2. Число студентов по форме обучения**

```sql
SELECT sg.enrolment_status, COUNT(*) AS students_count
FROM students s
         JOIN students_groups sg USING (students_group_number)
GROUP BY sg.enrolment_status
ORDER BY students_count DESC;
```

***Результаты:***

| № | enrolment_status | students_count |
|:--|-----------------:|---------------:|
| 1 |            Очная |            471 |
| 2 |          Заочная |             12 |

**S3. Средний ZET дисциплин по семестрам**

```sql
SELECT semester,
       ROUND(AVG(zet)::numeric, 2) AS avg_zet,
       COUNT(*)                    AS disciplines
FROM fields
GROUP BY semester
ORDER BY semester;
```

***Результаты:***

| № | semester | avg_zet | disciplines |
|:--|---------:|--------:|------------:|
| 1 |        1 |    3.31 |          29 |
| 2 |        2 |    3.75 |          20 |
| 3 |        3 |    3.86 |          21 |
| 4 |        4 |    3.68 |          19 |
| 5 |        5 |    3.80 |          20 |
| 6 |        6 |    3.76 |          21 |
| 7 |        7 |    3.94 |          17 |
| 8 |        8 |    2.71 |           7 |

**S4. Топ‑5 подразделений по суммарной нагрузке (wage_rate)**

```sql
SELECT structural_unit_id, ROUND(SUM(wage_rate)::numeric, 2) AS total_wage_rate, COUNT(*) AS contracts
FROM employments
GROUP BY structural_unit_id
ORDER BY total_wage_rate DESC LIMIT 5;
```

***Результаты:***

| № | structural_unit_id | total_wage_rate | contracts |
|:--|-------------------:|----------------:|----------:|
| 1 |                  1 |           11.25 |        19 |
| 2 |                  4 |            4.25 |        10 |
| 3 |                  3 |            3.65 |         8 |
| 4 |                  2 |            2.95 |         6 |
| 5 |                  5 |            2.80 |         5 |

**S5. Топ‑5 окладов преподавателей**

```sql
SELECT professor_id, last_name, first_name, patronymic, current_position, salary
FROM professors
ORDER BY salary DESC NULLS LAST LIMIT 5;
```

***Результаты:***

| № | professor_id |     last_name | first_name |    patronymic | current_position |      salary |
|:--|-------------:|--------------:|-----------:|--------------:|-----------------:|------------:|
| 1 |       830006 | Коноплянников |       Иван |     Сергеевич |           доцент | $210,000.00 |
| 2 |       830002 |      Лазарева |      Мария |    Викторовна |           доцент | $210,000.00 |
| 3 |       810002 |       Семенов |     Андрей |     Сергеевич |        профессор | $210,000.00 |
| 4 |       820002 |     Михайлова |  Анастасия |     Сергеевна |        профессор | $210,000.00 |
| 5 |       840002 |      Новикова |     Оксана | Александровна |        профессор | $210,000.00 |

(ах если бы это было правдой..)

**S6. Группы с пропущенными отчествами (нет таких)**

```sql
SELECT students_group_number, COUNT(*) AS no_patronymic
FROM students
WHERE patronymic IS NULL
GROUP BY students_group_number
ORDER BY no_patronymic DESC, students_group_number LIMIT 5;
```

***Результаты:*** 0 строк (во всех записях отчество заполнено).

**S7. Топ доменов студенческих e-mail**

```sql
SELECT split_part(email, '@', 2) AS domain, COUNT(*) AS cnt
FROM students
WHERE email IS NOT NULL
GROUP BY domain
ORDER BY cnt DESC, domain
    LIMIT 5;
```

***Результаты:***

| № |  domain | cnt |
|:--|--------:|----:|
| 1 | miet.ru | 483 |

---

## Контрольные вопросы (кратко)

- Как задать условие фильтрации?  
  Через `WHERE` (строчная фильтрация до группировки) и `HAVING` (после `GROUP BY`).

- Сколькими способами искать по шаблону?  
  `LIKE`/`NOT LIKE` с `%` и `_`; регулярные выражения `~`, `~*`, `!~`, `!~*`; опционально `SIMILAR TO`.

- Для чего нужны оконные функции?  
  Добавлять агрегаты/нумерацию по окнам без схлопывания строк (анализ по partition/order).

- Чем тип `real` отличается от `numeric`?  
  `real` - 32-битный float с погрешностью; `numeric` - произвольная точность, точные деньги/арифметика.

- Для чего предназначены `uuid`?  
  Глобально уникальные идентификаторы, независимые от БД/сервера, удобны при репликации и слияниях.

