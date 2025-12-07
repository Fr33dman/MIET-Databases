# Лабораторная работа 7: «Индексы, транзакции»

***Вариант*** - 1

---

## Задание 1. Исследование производительности (1 млн строк attendance)

Создал таблицу:
```sql
DROP TABLE IF EXISTS attendance;
CREATE TABLE attendance(
  attendance_id SERIAL PRIMARY KEY,
  generated_code VARCHAR(64),
  person_id integer REFERENCES student_ids(student_id),
  enter_time timestamp,
  exit_time  timestamp
);
```

Заполнил 1 000 000 строк:
```sql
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
```
Время заполнения: 35.354 s. Итоговый объем: 1 000 002 строк (добавлены еще 2 контрольных INSERT ниже).

Контрольный INSERT для замеров:
```sql
INSERT INTO attendance(generated_code, person_id, enter_time, exit_time)
SELECT md5(random()::text), student_id, now(), now() + interval '1 hour'
FROM students ORDER BY random() LIMIT 1;
```

### Замеры до индексов
- INSERT 1 строки: 5 ms
- SELECT * ORDER BY generated_code: <span style="color:#f03c15">1 s 22 ms</span> (execution: 675 ms, fetching: 347 ms)
- SELECT * (без условий): 338 ms (execution: 5 ms, fetching: 333 ms)
- SELECT * WHERE person_id=895920: 345 ms (execution: 17 ms, fetching: 328 ms)

### Добавил индексы
```sql
CREATE INDEX IF NOT EXISTS idx_attendance_generated_code ON attendance(generated_code);
CREATE INDEX IF NOT EXISTS idx_attendance_person_id ON attendance(person_id);
```

### Замеры после индексов
- INSERT 1 строки: 4 ms
- SELECT * ORDER BY generated_code: <span style="color:#008000">344 ms</span> (execution: 10 ms, fetching: 334 ms)
- SELECT * (без условий): 340 ms (execution: 3 ms, fetching: 337 ms)
- SELECT * WHERE person_id=895920: 337 ms (execution: 11 ms, fetching: 326 ms)

### Выводы: 
- скорость вставки не изменилась
- скорость поиска с сортировкой сократилась существенно 
  за счет использования индекса вместо merge sorting
- полный seq scan стал чуть быстрее, видимо из-за кеша.
- точечный поиск по person_id не ускорился, а после тестов мне кажется что еще и замедлился, 
  explain analyze показал, что index применяется - но при этом seq scan давал около 3-4мс, 
  а index scan около 6-9мс - подозреваю, что из-за кеша и низкой селективности. 

### Анализ выполнения запроса (generated_code LIKE '%a')
```sql
EXPLAIN ANALYZE SELECT * FROM attendance
WHERE generated_code LIKE '%a'
ORDER BY generated_code;
```
План: Parallel Seq Scan + Sort, индекс не используется из-за поиска по like 
(btree не поддерживает такой поиск, потому что это дерево) - нужен доп индекс для такого кейса.

---

## Задание 2. Индексы и селективность

Сравнение SELECT без условия и с WHERE person_id до/после индекса  
см. выше: индекс дал ухудшение на селективном запросе, полный вывод остался на уровне seq scan.

---

## Задание 3. Транзакции (Polygraph Sharikov, ИВТ-42, student_id=873305)

Для дисциплин «Операционные системы» и «Базы данных»:

Окно преподавателя:
```sql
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
```

Окно методиста:
```sql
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
```

Ииии... мы ничего не увидели :) потому что у postgres нет грязных чтений,
(особенность архитектуры MVCC, если бы в MySQL дергали - увидели бы грязные чтения).  
Транзакция видит только зафиксировнный снапшот в момент начала своего исполнения, 
пока коммит в первой сессии не вызван - вторая сессия увидит только снапшот 
базы до запуска первой сессии.

---

## Контрольные ответы (коротко)
- Индекс: вспомогательная упорядоченная структура для ускорения поиска; авто-создается на PK/UNIQUE, 
  дополнительно создается вручную под частые фильтры/сортировки.
- EXPLAIN ANALYZE: дает план выполнения запроса и ВЫПОЛНЯЕТ его, помогает понять чтение (seq scan, index scan) 
  и узкие места, а так же реально покажет применился индекс или нет, потому что explain может показать 
  что индекс будто бы выполняется, а по факту планировщик делает seq scan - например при низкой 
  селективности или из-за неоптимизированного индекса планировщик может решить что seq scan будет быстрее.
- Транзакции: атомарность, согласованность, изоляция, долговечность; 
  в PostgreSQL по умолчанию read committed, уровни задаются через `BEGIN ISOLATION LEVEL ...`.

