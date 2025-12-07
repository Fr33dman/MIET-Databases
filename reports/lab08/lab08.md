# Лабораторная работа 8: «Программа на C для работы с БД»

***Вариант*** - 1

---

## Задание 1. Защита от SQL инъекций

Небезопасный вызов (пример из методички, через sprintf) приводил к подстановке `1' OR 1=1; ...`.

Безопасный вариант: параметризованный запрос через `PQexecParams` и простая эвристика предупреждения.
```c
PGresult* safe_student_mark(PGconn *conn, int st_id, const char* field_name) {
    const char *params[2] = { (const char*)&st_id, field_name };
    int lengths[2] = { sizeof(int), 0 };
    int formats[2] = { 1, 0 }; // id в бинарном формате, имя строки в текстовом
    PGresult *res = PQexecParams(
        conn,
        "SELECT s.last_name, s.first_name, f.field_name, fc.mark "
        "FROM students s "
        "JOIN field_comprehensions fc ON fc.student_id = s.student_id "
        "JOIN fields f ON f.field_id = fc.field "
        "WHERE s.student_id = $1::int AND f.field_name = $2",
        2, NULL, params, lengths, formats, 0);
    return res;
}
```
Простейшее предупреждение о попытке инъекции (эвристика по символам `; -- /* */`):
```c
int looks_like_injection(const char* s) {
    return strstr(s, ";") || strstr(s, "--") || strstr(s, "/*") || strstr(s, "*/");
}
```
При срабатывании выводим в консоль предупреждение и не выполняем запрос.

---

## Задание 2. Реализация запроса из прошлых работ в C + защита

Пример: получить среднюю оценку студента (из ЛР6) через функцию на C с PQexecParams.
```c
PGresult* avg_mark_by_student(PGconn *conn, int st_id) {
    const char *params[1] = { (const char*)&st_id };
    int lengths[1] = { sizeof(int) };
    int formats[1] = { 1 };
    return PQexecParams(conn,
      "SELECT ROUND(AVG(mark)::numeric,2) AS avg_mark, COUNT(*) AS cnt "
      "FROM field_comprehensions WHERE student_id = $1::int AND mark IS NOT NULL",
      1, NULL, params, lengths, formats, 0);
}
```
Вывод результата делаем как в примере `print_query`, проверяя `PQresultStatus`.

### Предупреждение об инъекции
Вставляем `looks_like_injection(...)` перед вызовами функций, при срабатывании выводим текст и не дергаем базу.

### Использование представления
Тот же запрос можно выполнять через view, чтобы спрятать логику на стороне БД:
```sql
CREATE OR REPLACE VIEW v_student_avg AS
SELECT student_id, ROUND(AVG(mark)::numeric,2) AS avg_mark, COUNT(*) AS cnt
FROM field_comprehensions WHERE mark IS NOT NULL
GROUP BY student_id;
```
Код в C меняется на вызов `SELECT avg_mark, cnt FROM v_student_avg WHERE student_id = $1`. Плюсы: меньше SQL в клиенте, можно менять логику в БД без перекомпиляции. Минус: еще один объект для поддержки, возможна лишняя абстракция.

---

## Задание 3. Аутентификация и CRUD

Создать роли (пример, замените инициалами; использую gk для краткости):
```sql
CREATE ROLE "gk_admin"  WITH LOGIN PASSWORD 'adminpass'  SUPERUSER CREATEDB CREATEROLE;
CREATE ROLE "gk_junior" WITH LOGIN PASSWORD 'juniorpass';
GRANT SELECT ON ALL TABLES IN SCHEMA public TO "gk_junior";
```

В программе: добавить ввод логина/пароля и формировать строку подключения `PGconn *conn = PQconnectdb(conninfo_from_input);` Проверять `PQstatus`.

### Права
- admin: полные права, можно CRUD оценок.
- junior: только SELECT.

### CRUD оценок (admin)
Используем только параметризованные запросы:
```c
// update mark
PGresult* set_mark(PGconn *conn, int st_id, const char* field_name, int new_mark) {
  const char* params[3] = { (const char*)&st_id, field_name, (const char*)&new_mark };
  int lens[3] = { sizeof(int), 0, sizeof(int) };
  int fmts[3] = { 1, 0, 1 };
  return PQexecParams(conn,
    "UPDATE field_comprehensions fc SET mark = $3::int "
    "FROM fields f WHERE fc.field = f.field_id "
    "AND fc.student_id = $1::int AND f.field_name = $2 "
    "RETURNING fc.student_id, f.field_name, fc.mark",
    3, NULL, params, lens, fmts, 0);
}
```
Для insert/delete строим аналогично на параметрах.

### Просмотр оценок (user)
```c
PGresult* list_marks(PGconn *conn, const char* last_name, const char* first_name, const char* group) {
  const char* params[3] = { last_name, first_name, group };
  return PQexecParams(conn,
    "SELECT s.last_name, s.first_name, s.students_group_number, f.field_name, fc.mark "
    "FROM students s "
    "JOIN field_comprehensions fc ON fc.student_id = s.student_id "
    "JOIN fields f ON f.field_id = fc.field "
    "WHERE s.last_name = $1 AND s.first_name = $2 AND s.students_group_number = $3",
    3, NULL, params, NULL, NULL, 0);
}
```
Попытка SQL инъекции через ввод попадет в параметр, а не в текст SQL, поэтому не выполнится.

---

## Контрольные ответы
- Как установить соединение в C? `PQconnectdb` или `PQconnectdbParams`, проверять `PQstatus`, ошибки через `PQerrorMessage`, закрывать `PQfinish`.
- Что такое SQL инъекция? Подстановка вредоносного SQL в текст запроса через ввод пользователя.
- Методы защиты: параметризованные запросы (`PQexecParams`), экранирование кавычек, проверка допустимых символов, минимизация ввода (выбор из списка), права на уровне ролей.
- Для чего PQclear и PQfinish: освобождают PGresult и закрывают соединение/память PGconn.
- Преимущества параметров: избегают склейки SQL строк, защищают от инъекций, снимают возню с кавычками и форматами типов.

