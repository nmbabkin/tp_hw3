#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

GEN_IMAGE="hw3-generator"
REP_IMAGE="hw3-reporter"
DATA_DIR="$ROOT/data"
PORT="${PORT:-8080}"

ensure_data() {
    mkdir -p "$DATA_DIR"
}

cmd="${1:-help}"

case "$cmd" in

    build_generator)
        docker build -t "$GEN_IMAGE" ./generator
        ;;

    run_generator)
        ensure_data
        docker run --rm -v "$DATA_DIR:/data" "$GEN_IMAGE"
        echo "Готово: $DATA_DIR/data.csv"
        ;;

    create_local_data)
        # Локальная отладка без Docker: гоняем generate.py прямо на хосте
        mkdir -p "$ROOT/local_data"
        python3 ./generator/generate.py "$ROOT/local_data"
        echo "Готово: $ROOT/local_data/data.csv"
        ;;

    build_reporter)
        docker build -t "$REP_IMAGE" ./reporter
        ;;

    run_reporter)
        ensure_data
        docker run --rm -v "$DATA_DIR:/data" "$REP_IMAGE"
        echo "Готово: $DATA_DIR/report.html"
        ;;

    structure)
        if command -v tree >/dev/null 2>&1; then
            tree -a -I '.git|node_modules'
        else
            find . -path ./.git -prune -o -path '*/node_modules' -prune -o -print \
                | sed -e "s|^\./||" -e 's|[^/]*/|  |g'
        fi
        ;;

    clear_data)
        ensure_data
        rm -f "$DATA_DIR"/*.csv "$DATA_DIR"/*.html
        echo "Папка data очищена"
        ;;

    inside_generator)
        ensure_data
        docker run --rm -v "$DATA_DIR:/data" "$GEN_IMAGE" ls -la /data
        ;;

    inside_reporter)
        ensure_data
        docker run --rm -v "$DATA_DIR:/data" --entrypoint ls "$REP_IMAGE" -la /data
        ;;

    # ---------- Задание 4. Веб-сервер ----------
    report_server)
        ensure_data
        echo "Сервер поднимается на порту $PORT. Открой report.html через вкладку Ports."
        echo "Остановить: Ctrl+C"
        docker run --rm --name hw3-report-server \
            -p "$PORT:80" \
            -v "$DATA_DIR:/usr/share/nginx/html:ro" \
            -v "$ROOT/server/default.conf:/etc/nginx/conf.d/default.conf:ro" \
            nginx:alpine
        ;;

    help|*)
        cat <<'EOF'


Использование: ./run.sh <команда>

Генератор:
  build_generator     собрать образ генератора
  run_generator       сгенерировать data/data.csv через контейнер
  create_local_data   собрать local_data/data.csv на хосте без Docker

Аналитик:
  build_reporter      собрать образ аналитика
  run_reporter        сгенерировать data/report.html через контейнер

Вспомогательные:
  structure           показать структуру проекта
  clear_data          удалить csv и html из data/
  inside_generator    показать содержимое data контейнера генератора
  inside_reporter     показать содержимое data контейнера аналитика

Веб-сервер:
  report_server       поднять nginx, который раздает report.html
EOF
        ;;
esac
