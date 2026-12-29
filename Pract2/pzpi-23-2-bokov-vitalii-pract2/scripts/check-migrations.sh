#!/usr/bin/env bash
# CI: зупиняє конвеєр, якщо міграція містить операцію, що блокує таблицю або ламає попередню версію коду.
# Свідомий виняток (фаза Contract) позначають у файлі коментарем: migration-check: allow
set -euo pipefail
dir=${1:-database/migrations}
status=0

deny() { # deny <шаблон> <пояснення> <файл>; метод down() не перевіряється, бо в Production не запускається
  if sed '/function down/q' "$3" | grep -nEi -e "$1"; then echo "  ^ $3: $2"; status=1; fi
}

for f in "$dir"/*.php; do
  case $(basename "$f") in 0001_01_01_*) continue ;; esac   # стартові міграції Laravel
  grep -q 'migration-check: allow' "$f" && continue
  deny 'dropColumn|renameColumn|DROP COLUMN|RENAME (COLUMN|TO)|Schema::(rename|drop)' 'несумісно з попередньою версією коду' "$f"
  deny '->change\(\)|ALTER COLUMN .* TYPE' 'може переписати таблицю під блокуванням' "$f"
  deny 'SET NOT NULL' 'повне сканування під блокуванням; спершу CHECK ... NOT VALID і VALIDATE' "$f"
  if ! grep -q 'Schema::create' "$f"; then
    deny '->(index|unique)\(' 'індекс на наявній таблиці без CONCURRENTLY' "$f"
  fi
  deny 'CREATE (UNIQUE )?INDEX +(IF|[a-z_"]+ ON)' 'індекс без CONCURRENTLY' "$f"
  if grep -qi 'CONCURRENTLY' "$f" && ! grep -q 'withinTransaction = false' "$f"; then
    echo "$f: CONCURRENTLY потребує \$withinTransaction = false"; status=1
  fi
done
[ "$status" = 0 ] && echo "Міграції безпечні для розгортання без простою"
exit "$status"
