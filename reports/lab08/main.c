#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <libpq-fe.h>

static void finish_with_error(PGconn *conn) {
    if (conn) {
        fprintf(stderr, "DB error: %s\n", PQerrorMessage(conn));
        PQfinish(conn);
    }
    exit(1);
}

static int looks_like_injection(const char *s) {
    if (!s) return 0;
    return strstr(s, ";") || strstr(s, "--") || strstr(s, "/*") || strstr(s, "*/");
}

static void print_result(PGresult *res) {
    if (!res) return;
    int rows = PQntuples(res);
    int cols = PQnfields(res);
    for (int i = 0; i < cols; i++) {
        printf("%s%s", PQfname(res, i), (i + 1 == cols) ? "\n" : "\t");
    }
    for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
            printf("%s%s", PQgetvalue(res, r, c), (c + 1 == cols) ? "\n" : "\t");
        }
    }
}

static void clear_stdin(void) {
    int ch;
    while ((ch = getchar()) != '\n' && ch != EOF) {}
}

static PGresult* safe_student_mark(PGconn *conn, int st_id, const char *field_name) {
    const char *params[2];
    char idbuf[32];
    snprintf(idbuf, sizeof(idbuf), "%d", st_id);
    params[0] = idbuf;
    params[1] = field_name;
    return PQexecParams(conn,
        "SELECT s.last_name, s.first_name, f.field_name, fc.mark "
        "FROM students s "
        "JOIN field_comprehensions fc ON fc.student_id = s.student_id "
        "JOIN fields f ON f.field_id = fc.field "
        "WHERE s.student_id = $1::int AND f.field_name = $2",
        2, NULL, params, NULL, NULL, 0);
}

static PGresult* avg_mark_by_student(PGconn *conn, int st_id) {
    const char *params[1];
    char idbuf[32];
    snprintf(idbuf, sizeof(idbuf), "%d", st_id);
    params[0] = idbuf;
    return PQexecParams(conn,
        "SELECT ROUND(AVG(mark)::numeric,2) AS avg_mark, COUNT(*) AS cnt "
        "FROM field_comprehensions WHERE student_id = $1::int AND mark IS NOT NULL",
        1, NULL, params, NULL, NULL, 0);
}

static PGresult* list_marks(PGconn *conn, const char *ln, const char *fn, const char *grp) {
    const char *params[3] = { ln, fn, grp };
    return PQexecParams(conn,
        "SELECT s.last_name, s.first_name, s.students_group_number, f.field_name, fc.mark "
        "FROM students s "
        "JOIN field_comprehensions fc ON fc.student_id = s.student_id "
        "JOIN fields f ON f.field_id = fc.field "
        "WHERE s.last_name = $1 AND s.first_name = $2 AND s.students_group_number = $3",
        3, NULL, params, NULL, NULL, 0);
}

static PGresult* set_mark(PGconn *conn, int st_id, const char *field_name, int new_mark) {
    const char *params[3];
    char idbuf[32], markbuf[16];
    snprintf(idbuf, sizeof(idbuf), "%d", st_id);
    snprintf(markbuf, sizeof(markbuf), "%d", new_mark);
    params[0] = idbuf;
    params[1] = field_name;
    params[2] = markbuf;
    return PQexecParams(conn,
        "UPDATE field_comprehensions fc SET mark = $3::int "
        "FROM fields f WHERE fc.field = f.field_id "
        "AND fc.student_id = $1::int AND f.field_name = $2 "
        "RETURNING fc.student_id, f.field_name, fc.mark",
        3, NULL, params, NULL, NULL, 0);
}

static void ensure_ok(PGconn *conn, PGresult *res) {
    ExecStatusType st = PQresultStatus(res);
    if (st != PGRES_TUPLES_OK && st != PGRES_COMMAND_OK) {
        fprintf(stderr, "Query failed: %s\n", PQerrorMessage(conn));
        PQclear(res);
        finish_with_error(conn);
    }
}

int main(void) {
    char host[64] = "localhost";
    char db[64] = "univer";
    char user[64];
    char pass[64];

    printf("DB user: ");
    if (!fgets(user, sizeof(user), stdin)) return 1;
    user[strcspn(user, "\n")] = 0;
    printf("Password: ");
    if (!fgets(pass, sizeof(pass), stdin)) return 1;
    pass[strcspn(pass, "\n")] = 0;

    char conninfo[256];
    snprintf(conninfo, sizeof(conninfo),
             "host=%s dbname=%s user=%s password=%s", host, db, user, pass);

    PGconn *conn = PQconnectdb(conninfo);
    if (PQstatus(conn) != CONNECTION_OK) {
        fprintf(stderr, "Connection failed: %s\n", PQerrorMessage(conn));
        PQfinish(conn);
        return 1;
    }

    for (;;) {
        printf("\nМеню:\n");
        printf("1) Посмотреть оценки студента (ФИО+группа)\n");
        printf("2) Обновить оценку (admin)\n");
        printf("3) Средний балл по student_id\n");
        printf("4) Безопасный вывод оценки по student_id и дисциплине\n");
        printf("0) Выход\n");
        printf("Выбор: ");
        int choice = -1;
        if (scanf("%d", &choice) != 1) break;
        clear_stdin();
        if (choice == 0) break;

        if (choice == 1) {
            char ln[64], fn[64], grp[16];
            printf("Фамилия: "); fgets(ln, sizeof(ln), stdin); ln[strcspn(ln, "\n")] = 0;
            printf("Имя: "); fgets(fn, sizeof(fn), stdin); fn[strcspn(fn, "\n")] = 0;
            printf("Группа: "); fgets(grp, sizeof(grp), stdin); grp[strcspn(grp, "\n")] = 0;
            if (looks_like_injection(ln) || looks_like_injection(fn) || looks_like_injection(grp)) {
                printf("Ввод похож на инъекцию, запрос отклонен.\n");
                continue;
            }
            PGresult *res = list_marks(conn, ln, fn, grp);
            ensure_ok(conn, res);
            print_result(res);
            PQclear(res);
        } else if (choice == 2) {
            int sid, mark;
            char field[128];
            printf("student_id: "); scanf("%d", &sid); clear_stdin();
            printf("Дисциплина: "); fgets(field, sizeof(field), stdin); field[strcspn(field, "\n")] = 0;
            printf("Новая оценка: "); scanf("%d", &mark); clear_stdin();
            if (looks_like_injection(field)) {
                printf("Ввод похож на инъекцию, запрос отклонен.\n");
                continue;
            }
            PGresult *res = set_mark(conn, sid, field, mark);
            ensure_ok(conn, res);
            print_result(res);
            PQclear(res);
        } else if (choice == 3) {
            int sid;
            printf("student_id: "); scanf("%d", &sid); clear_stdin();
            PGresult *res = avg_mark_by_student(conn, sid);
            ensure_ok(conn, res);
            print_result(res);
            PQclear(res);
        } else if (choice == 4) {
            int sid;
            char field[128];
            printf("student_id: "); scanf("%d", &sid); clear_stdin();
            printf("Дисциплина: "); fgets(field, sizeof(field), stdin); field[strcspn(field, "\n")] = 0;
            if (looks_like_injection(field)) {
                printf("Ввод похож на инъекцию, запрос отклонен.\n");
                continue;
            }
            PGresult *res = safe_student_mark(conn, sid, field);
            ensure_ok(conn, res);
            print_result(res);
            PQclear(res);
        } else {
            printf("Неизвестный пункт.\n");
        }
    }

    PQfinish(conn);
    return 0;
}

