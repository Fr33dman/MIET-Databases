# Лабораторная работа 5: «Операторы модификации базы данных»

***Вариант*** - 1

---

## Задание 1. Перевести всех студентов 3-го курса на 4-й (смена номера группы)

Логика: группы `*-3*` переводятся в соответствующие `*-4*` (только существующие целевые группы).

```sql
BEGIN;
UPDATE students
SET students_group_number = CASE students_group_number
                                WHEN 'ИБ-31' THEN 'ИБ-41'
                                WHEN 'ИВТ-31' THEN 'ИВТ-41'
                                WHEN 'ИВТ-32' THEN 'ИВТ-42'
                                WHEN 'ИВТ-33' THEN 'ИВТ-43'
                                WHEN 'ИТД-31' THEN 'ИТД-41'
                                WHEN 'ИТД-32' THEN 'ИТД-42'
                                ELSE students_group_number
    END
WHERE students_group_number LIKE '%-3_';
COMMIT;
```

***Результат:*** обновлено 113 записей.

---

## Задание 2. Заполнить цвет студенческого билета (id_color)

Правило: четные (кроме оканчивающихся на 0) → blue; нечетные → white; оканчивающиеся на 0 → green.

```sql
UPDATE student_ids si
SET id_color = CASE
                   WHEN (si.student_id % 10) = 0 THEN 'green'
                   WHEN (si.student_id % 2) = 0 THEN 'blue'
                   ELSE 'white'
    END;
```

***Результат:*** обновлено 483 строки.

---

## Задание 3. Наполнить добавленные в ЛР4 таблицы

Созданы и заполнены таблицы (>=10 записей каждая):

- `student_offices` - 10 офисов
- `office_services` - 10 услуг
- `office_appointments` - 10 заявок (студенты сопоставлены первым 10 студентам, статусы разнообразны)

Фрагмент вставки:

```sql
INSERT INTO student_offices (title, location, phone)
VALUES ('Студент. офис 1', 'Главный корпус, 1 этаж каб. 10', '+7-495-000-0000'),
       -- … всего 10
       ('Студент. офис 10', 'Центр поддержки, каб. 1234', '+7-495-000-0009');

INSERT INTO office_services (office_id, service_name, description)
VALUES (1, 'Справка об обучении', 'Официальная справка о статусе студента, периоде обучения и успеваемости'),
       -- … всего 10
       (10, 'Приглашение для визы', 'Оформление официальных приглашений для иностранных студентов и исследователей');

-- заявки, сопоставление с первыми студентами и услугами
WITH st AS (SELECT student_id, ROW_NUMBER() OVER (ORDER BY student_id) AS rn
            FROM students LIMIT
    20
    )
   , svc AS (
SELECT service_id, office_id, ROW_NUMBER() OVER (ORDER BY service_id) AS rn
FROM office_services
    )
INSERT
INTO office_appointments (office_id, service_id, student_id, status, preferred_date, notes)
SELECT svc.office_id,
       svc.service_id,
       st.student_id,
       CASE
           WHEN svc.rn % 4 = 0 THEN 'scheduled'
           WHEN svc.rn % 4 = 1 THEN 'pending'
           WHEN svc.rn % 4 = 2 THEN 'done'
           ELSE 'cancelled' END,
       current_date + (svc.rn || ' days')::interval, 'parappapam'
FROM svc
         JOIN st ON st.rn = svc.rn LIMIT 10;
```

Итоговые количества: offices=10, services=10, appointments=10.

---

## Контрольные вопросы (кратко)

- Какие ключевые слова внутри INSERT?  
  `DEFAULT VALUES`, `VALUES (...)`, подзапрос `INSERT ... SELECT`, `OVERRIDING`, `ON CONFLICT` (для upsert).
- Как обновить сразу несколько значений?  
  В `SET` перечислить несколько столбцов; либо пакетно через `UPDATE ... FROM`/CTE/подзапрос.
- Можно ли использовать объединения в INSERT?  
  Да: `INSERT INTO ... SELECT ... UNION ALL SELECT ...` (результат объединения вставляется).
- Можно ли менять порядок атрибутов при вводе?  
  Да, если перечислить целевые столбцы в списке после имени таблицы.
- Разница DELETE и TRUNCATE?  
  `DELETE` удаляет выбранные строки, учитывает триггеры/rollback построчно; `TRUNCATE` мгновенно очищает всю таблицу,
  сбрасывает счетчики, можно каскадно, но нельзя с WHERE.

