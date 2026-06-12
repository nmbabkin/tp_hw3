# ДЗ 3

Проект из двух сущностей, каждая живет в своем контейнере, а данные лежат на хосте. Генератор делает CSV, аналитик строит по нему HTML-отчет. Все управление идет через `run.sh`.

Тема данных: товары на складе. Колонки `stock`, `rating`, `discount`, `category`, где `category` это ABC-классификация товара.

## Структура

```
.
├── run.sh                 главный скрипт со всеми командами
├── generator/
│   ├── Dockerfile
│   └── generate.py        
├── reporter/
│   ├── Dockerfile
│   ├── report.js          
│   └── package.json       
├── server/
│   └── default.conf       конфиг nginx, корень отдает report.html
└── data/                  сюда контейнеры пишут результаты 
```

## Как устроено монтирование

Контейнеры ничего не хранят у себя. Папка хоста `data/` пробрасывается флагом `-v "$(pwd)/data:/data"` внутрь как `/data`. Генератор пишет туда `data.csv`, аналитик читает `/data/data.csv` и кладет рядом `report.html`. После остановки контейнера файлы остаются на хосте.

## Команды

Сборка и запуск генератора:

```bash
./run.sh build_generator
./run.sh run_generator        # создаст data/data.csv
./run.sh create_local_data    # создаст local_data/data.csv без Docker
```

Сборка и запуск аналитика:

```bash
./run.sh build_reporter
./run.sh run_reporter         # создаст data/report.html
```

Вспомогательные:

```bash
./run.sh structure            # дерево файлов проекта
./run.sh clear_data           # удалить csv и html из data/
./run.sh inside_generator     # показать data глазами контейнера генератора
./run.sh inside_reporter      # показать data глазами контейнера аналитика
```

Полный прогон с нуля:

```bash
chmod +x run.sh
./run.sh build_generator
./run.sh build_reporter
./run.sh run_generator
./run.sh run_reporter
```

## Веб-сервер

```bash
./run.sh report_server
```

Команда поднимает третий контейнер на образе `nginx:alpine`. Папка `data/` монтируется в корень nginx только на чтение, конфиг `server/default.conf` делает `report.html` индексной страницей. Порт 80 контейнера публикуется на порт 8080 хоста.

Цепочка проброса состоит из трех уровней:

1. nginx слушает порт 80 внутри контейнера.
2. Флаг `-p 8080:80` публикует его на порт 8080 хоста Codespaces. Хост Codespaces это удаленная виртуальная машина.
3. Codespaces сам проксирует порт 8080 с этой виртуальной машины на локальный браузер.

## Порядок воспроизведения для проверки

```bash
git clone <ссылка на этот репозиторий>
cd <папка репозитория>
chmod +x run.sh

./run.sh build_generator
./run.sh build_reporter
./run.sh run_generator
./run.sh run_reporter
./run.sh report_server
```

## Источники



Docker:

- Монтирование папки хоста в контейнер, флаг `-v host:container` и режим только на чтение `:ro`: https://docs.docker.com/engine/storage/bind-mounts/
- Флаги `docker run`: `--rm`, `-p`, `--name`, `--entrypoint`: https://docs.docker.com/reference/cli/docker/container/run/

nginx:

- Директива `index`, выбор индексной страницы по корневому адресу: https://nginx.org/en/docs/http/ngx_http_index_module.html
- Директива `autoindex`, листинг каталога: https://nginx.org/en/docs/http/ngx_http_autoindex_module.html


Bash:

- Строгий режим `set -e`, `set -u`, `set -o pipefail`: https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html
- Переменная `BASH_SOURCE` для пути к самому скрипту: https://www.gnu.org/software/bash/manual/html_node/Bash-Variables.html
- Подстановка значения по умолчанию `${PORT:-8080}`: https://www.gnu.org/software/bash/manual/html_node/Shell-Parameter-Expansion.html

find:

- Отсечение каталогов при обходе через `-prune`: https://man7.org/linux/man-pages/man1/find.1.html