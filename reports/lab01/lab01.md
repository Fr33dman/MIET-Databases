# Лабораторная работа 1: «Знакомство с PostgreSQL»

***Вариант*** - 1

### Цели:

- создать/изучить учебную БД Students в PostgreSQL
- выполнить администрирование и точечное изменение данных
- ответить на контрольные вопросы.

**Примечание:**

```
Работу с базой осуществлял из DataGrip (через jdbc драйвер), 
потому что мне так удобней. 
Могу все то же самое повторить и через psql cli, и через PGAdmin, 
и через DBeaver, но в лабах буду гонять запросы в консоли 
из под DataGrip, потому что тогда я могу удобно выполнять и 
оформлять лабораторную одновременно в одном окне.
База поднята в контейнере.
```

## Задание 1. Создание базы данных

**Требование:** создать БД `students`, восстановить из бэкапа, изучить схему/данные, определить число строк в таблицах,
выделить главные/подчиненные таблицы.

**Команды и пояснения:**

- Вход с помощью строки подключения
  > jdbc:postgresql://admin:***@localhost:5432/univer
- Создал схему базы и залил туда данные
  скриптами `create_database.sql` и `insert_students.sql`
- Посмотрел через ui что схемы создались и данные залились, а вообще это можно сделать так:
  ```sql
  -- проверяем какие таблицы создались
  SELECT tablename
  FROM pg_tables
  WHERE schemaname = 'public';
  ```
  ```sql
  -- проверяем схему интересующих нас таблиц
  SELECT
    column_name,
    data_type,
    is_nullable,
    column_default
  FROM information_schema.columns
  WHERE table_schema = 'public'
  AND table_name = 'students'
  ORDER BY ordinal_position;
  ```
  ```sql
  -- почитаем одну из них чтобы 
  -- понять что данные в ней есть
  SELECT * FROM students LIMIT 10;
  ```

- Подсчет строк в каждой таблице:
  ```sql
  SELECT relname AS table_name,
         n_live_tup AS approx_rows
  FROM pg_stat_user_tables
  ORDER BY table_name;
  ```
  ***Результат:***

  | table_name           | approx_rows |
    |:---------------------|------------:|
  | employments          |          70 |
  | field_comprehensions |       24999 |
  | fields               |         154 |
  | professors           |          70 |
  | structural_units     |          20 |
  | student_ids          |         483 |
  | students             |         483 |
  | students_groups      |          27 |

  При необходимости точный подсчет: `SELECT COUNT(*) FROM имя_таблицы;`
- Определение главных/подчиненных таблиц по связям внешних ключей:
  ```sql
  SELECT conrelid::regclass AS child_table,
         a.attname           AS child_column,
         confrelid::regclass AS parent_table,
         af.attname          AS parent_column
  FROM pg_constraint c
  JOIN pg_attribute a  ON a.attrelid = c.conrelid  AND a.attnum = ANY (c.conkey)
  JOIN pg_attribute af ON af.attrelid = c.confrelid AND af.attnum = ANY (c.confkey)
  WHERE c.contype = 'f'
  ORDER BY parent_table, child_table;
  ```
  ***Результат:***

  | students_groups      |    structural_unit_id | structural_units |    structural_unit_id |
    |:---------------------|----------------------:|-----------------:|----------------------:|
  | fields               |    structural_unit_id | structural_units |    structural_unit_id |
  | employments          |    structural_unit_id | structural_units |    structural_unit_id |
  | students             | students_group_number |  students_groups | students_group_number |
  | student_ids          |            student_id |         students |            student_id |
  | field_comprehensions |            student_id |         students |            student_id |
  | fields               |          professor_id |       professors |          professor_id |
  | employments          |          professor_id |       professors |          professor_id |
  | field_comprehensions |                 field |           fields |              field_id |

Таблицы, на которые ссылаются (стоят в столбце `parent_table`), - главные; таблицы в `child_table` - подчиненные.

## Задание 2. Администрирование СУБД

**Требование:** подключиться к БД из командной строки, узнать размер таблицы `student`, создать новую роль «<инициалы>
junior» с паролем `654321`, попробовать удалить БД от ее имени и зафиксировать результат.

**Шаги:**

- Подключение к БД:
  ```bash
  docker exec -ti univer_postgres sh -c "psql -U admin -d univer"
  ```
- Размер таблицы `students`:
  ```sql
  SELECT pg_size_pretty(pg_total_relation_size('students')) AS size_total;
  ```
  ***Результат:***
  ```sql
   size_total
  ------------
  176 kB
  (1 row)
  ```
- Создание роли с логином:
  ```sql
  CREATE ROLE "g.kobzar_junior" WITH
    LOGIN
    PASSWORD '654321';
  ```
- Подключение от имени новой роли и попытка удалить БД:
  ```bash
  docker exec -ti univer_postgres sh -c "psql -U g.kobzar_junior -d univer"
  ```
  ```sql
  DROP database univer;
  ```
  ***Ожидаемый результат:*** отказ из‑за отсутствия прав (роль не суперпользователь и не владелец БД).

  ***Результат:***
  ```
  univer=> drop database univer;
  ERROR:  must be owner of database univer
  ```

## Задание 3. Изменение содержимого БД

**Требование:** у студентки Анны Незвановой добавить отчество «Александровна».

**Решение:**

```sql
UPDATE students
SET patronymic = 'Александровна'
WHERE first_name = 'Анна'
  AND last_name = 'Незванова';
```

- Проверка результата:  
  `SELECT first_name, last_name, patronymic FROM students WHERE last_name='Незванова';`

- После изменения - новая резервная копия:
  ```bash
  docker exec -ti univer_postgres sh -c "pg_dump -U admin univer > /tmp/dump1.sql"
  docker cp univer_postgres:/tmp/dump1.sql ./dump1.sql
  tail -n 10 dump1.sql
  ```

  *** Результат: ***
  ```
  ALTER TABLE ONLY public.students_groups
    ADD CONSTRAINT students_groups_structural_unit_id_fkey FOREIGN KEY (structural_unit_id) REFERENCES public.structural_units(structural_unit_id) ON DELETE CASCADE;


  --
  -- PostgreSQL database dump complete
  --
  
  \unrestrict uvBgr7YPUajDJ3yovOuCtHc4pQhHZf3uiPLIgcYn3zFLsOmuUQzT1gbMOpIdhbl
  ```
  Значит дамп сохранился верно :)

## Контрольные вопросы

- Что такое база данных?  
  Упорядоченная совокупность связанных данных, описывающих предметную область и пригодных для многократного совместного
  использования.

- Что такое СУБД?  
  Программный комплекс для создания, хранения и управления данными БД, обеспечивающий надежность, целостность и
  многопользовательский доступ.

- Чем потенциальный ключ отличается от первичного? Когда используются внешний и суррогатный ключи?  
  Потенциальный ключ - любой уникальный минимальный набор атрибутов; первичный - выбранный из потенциальных для
  однозначной идентификации. Внешний ключ связывает подчиненную таблицу с главной. Суррогатный ключ - искусственный
  уникальный идентификатор, применяемый когда естественный ключ неудобен или отсутствует.

- Опишите работу метода аутентификации ident. В чем различие между аутентификацией и авторизацией?  
  `ident` сопоставляет подключившегося системного пользователя ОС с ролью Postgres без ввода пароля, доверяя ОС.
  Аутентификация подтверждает личность (кто ты), авторизация выдает права (что можно).

- Для чего предназначено создание ролей в СУБД?  
  Для разделения доступа, группировки пользователей и назначения привилегий на объекты БД (
  чтение/запись/администрирование).

