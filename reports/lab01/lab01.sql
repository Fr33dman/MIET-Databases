/*
Лабораторная работа № 1
Выполнил студент группы ИВТ-41В
Кобзарь Григорий Владимирович
*/

-- 1
-- Создание базы данных

-- Проверяем какие таблицы создались
SELECT tablename
FROM pg_tables
WHERE schemaname = 'public';

-- Проверяем схему интересующих нас таблиц
SELECT
    column_name,
    data_type,
    is_nullable,
    column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'students'
ORDER BY ordinal_position;

-- Почитаем одну из них чтобы
-- понять что данные в ней есть
SELECT * FROM students LIMIT 10;

-- Подсчет строк в каждой таблице
SELECT relname AS table_name,
       n_live_tup AS approx_rows
FROM pg_stat_user_tables
ORDER BY table_name;

-- Определение главных/подчиненных таблиц по связям внешних ключей
SELECT conrelid::regclass AS child_table,
    a.attname           AS child_column,
       confrelid::regclass AS parent_table,
    af.attname          AS parent_column
FROM pg_constraint c
         JOIN pg_attribute a  ON a.attrelid = c.conrelid  AND a.attnum = ANY (c.conkey)
         JOIN pg_attribute af ON af.attrelid = c.confrelid AND af.attnum = ANY (c.confkey)
WHERE c.contype = 'f'
ORDER BY parent_table, child_table;

-- 2
-- Администрирование СУБД

-- Смотрим размер таблицы students
SELECT pg_size_pretty(pg_total_relation_size('students')) AS size_total;

-- Создаем нового пользователя
CREATE ROLE "g.kobzar_junior" WITH
    LOGIN
    PASSWORD '654321';

-- Дропаем базу от нового пользователя
DROP database univer;

-- 3
-- Изменение содержимого БД

-- Добавляем Незвановой очество Александровна
UPDATE students
SET patronymic = 'Александровна'
WHERE first_name = 'Анна' AND
    last_name  = 'Незванова';
