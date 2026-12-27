# Инструкция по работе с Nuxt Boilerplate — SSR

Этот boilerplate предназначен для развёртывания Nuxt 4 в режиме **SSR (Server-Side Rendering)** в Docker с архитектурой **Nuxt dev-server (Node.js 24) для разработки + Node/Nitro-сервер за Nginx reverse-proxy для production**.

---

## Содержание

1. [Режим SSR: суть и для каких приложений подходит](#режим-ssr-суть-и-для-каких-приложений-подходит)
2. [Архитектура: Node + Nginx reverse-proxy](#архитектура-node--nginx-reverse-proxy)
3. [Структура проекта](#структура-проекта)
4. [Быстрый старт (Development)](#быстрый-старт-development)
5. [Работа с окружениями](#работа-с-окружениями)
6. [Команды Makefile](#команды-makefile)
7. [Production-деплой](#production-деплой)
8. [Архитектура Docker](#архитектура-docker)
9. [Переменные окружения Nuxt (runtime!)](#переменные-окружения-nuxt-runtime)
10. [SSL/TLS (HTTPS)](#ssltls-https)
11. [Troubleshooting](#troubleshooting)

---

## Режим SSR: суть и для каких приложений подходит

**SSR (Server-Side Rendering)** — HTML генерируется **на сервере при каждом запросе**: Node-сервер (Nitro) выполняет код страницы, формирует готовую разметку и отдаёт её браузеру; затем происходит гидратация.

### ✅ Когда брать SSR
- Контент динамический и важен SEO (e-commerce, новости, соцсети).
- Нужна персонализация/работа с приватными данными на сервере (БД, секреты).
- Нужны свежие данные и быстрый First Contentful Paint.

### ❌ Когда SSR избыточен
- Контент почти статичный — дешевле SSG (`nuxt-starter-ssg`).
- Приложение «за логином» без SEO — проще SPA (`nuxt-starter-spa`).
- Хочется обойтись без Node в проде — SSR не подойдёт (Node обязателен).

> **Главное отличие от Hybrid:** SSR рендерит на сервере **каждый** маршрут. Если часть страниц должна быть SSG/SPA или храниться в кеше — берите `nuxt-starter-hybrid` с `routeRules`.

---

## Архитектура: Node + Nginx reverse-proxy

В отличие от SSG/SPA, прод — это **Node-контейнер**, а не Nginx со статикой:

```text
Browser → Nginx (:80, reverse-proxy) → Node/Nitro (:3000, SSR)
```

- **`nuxt-node-ssr`** — Node-контейнер, запускает `node .output/server/index.mjs`.
- **`nuxt-nginx-ssr`** — Nginx, проксирует запросы на Node (`proxy_pass http://nuxt-node-ssr:3000`), терминирует gzip/TLS/security-заголовки.

Reverse-proxy опционален технически, но рекомендуется как индустриальный стандарт.

---

## Структура проекта

```text
├── docker/
│   ├── node.Dockerfile           # Multi-stage: development (HMR) + frontend-build (build) + production (Nitro)
│   ├── nginx.Dockerfile          # Reverse-proxy образ
│   └── nginx/
│       └── conf.d/
│           └── nuxt.conf         # proxy_pass на nuxt-node-ssr:3000, gzip, security headers
├── docker-compose.yml            # Разработка (Nuxt HMR)
├── docker-compose.prod.yml       # Прод (Node + Nginx, без проброса портов)
├── docker-compose.prod.local.yml # Добавка к prod: открытый порт на своей машине
├── nuxt.config.ts                # Режим и настройки Nuxt
├── app/                          # Страницы
├── server/routes/health.get.ts   # /health: сервер запущен
├── .dockerignore
├── .env.docker                   # Шаблон Docker-переменных для .env
├── .env.production.example       # Пример production-переменных
├── Makefile
└── README.md / SETUP.md
```

---

## Быстрый старт (Development)

### Предварительные требования

- **Docker** ≥ 24.0 и **Docker Compose** ≥ 2.20
- **Git**
- Node.js на хосте **не требуется**.

### Шаг 1. Создание Nuxt-проекта

```bash
npm create nuxt@latest my-nuxt-app -- --template minimal --packageManager npm --no-gitInit --no-modules
cd my-nuxt-app
```

> Если Node.js на хосте нет, создайте проект через временный контейнер, из пустой папки `my-nuxt-app`:
> ```bash
> docker run --rm -it -v "$(pwd)":/app -w /app node:24.24.0-alpine \
>   npm create nuxt@latest . -- --template minimal --packageManager npm --no-gitInit --no-modules --force
> ```

### Шаг 2. Копирование файлов boilerplate

Выполните в папке проекта:

```bash
rsync -a --exclude .git --exclude .idea --exclude .DS_Store --exclude /README.md --exclude /SETUP.md \
  ~/WorkSpace/boilerplates/nuxt/nuxt-starter-ssr/ ./
```

Команда добавит новые файлы и заменит три файла, созданных Nuxt: `nuxt.config.ts`, `app/app.vue` и `.gitignore`. Если в проекте уже есть свой код, папку `app/` не копируйте, а настройки из `nuxt.config.ts` перенесите вручную.

### Шаг 3. Режим SSR

Он уже включён в `nuxt.config.ts`. Подробная настройка — в [README.md](README.md), раздел «Подробная настройка SSR».

Правки и новые файлы Nuxt замечает сам. Опрос файлов (`usePolling` в `nuxt.config.ts`) отключён строкой `CHOKIDAR_USEPOLLING=false` в `docker-compose.yml`: на Mac он не нужен. Если правки не видны (так бывает на Windows), удалите эту строку, и опрос заработает.

### Шаг 4. Настройка .env

```bash
cp .env.docker .env
```

```dotenv
NUXT_PORT=3000
NUXT_PUBLIC_APP_TITLE="Nuxt Starter SSR"
# NUXT_PUBLIC_API_BASE=http://localhost:8000/api
```

### Шаг 5. Запуск

```bash
make setup
```

Эта команда соберёт образ, запустит контейнер, установит зависимости и дождётся, пока сайт ответит.

**Готово!**
- **Nuxt dev-server (HMR):** http://localhost:3000

---

## Работа с окружениями

### Development

```bash
make up
make down
make logs
```

### Production (локальная проверка)

```bash
cp .env.production.example .env.production
make up-prod
make logs-prod
```

Особенности prod-режима:
- Multi-stage сборка: `npm run build` → `.output/`; в финальный образ копируется только `.output`.
- Node-контейнер запускает Nitro-сервер; Nginx проксирует на него.
- Значения из `.env.production` передаёт в Node `docker-compose.prod.yml`.

---

## Команды Makefile

### Управление контейнерами

| Команда | Описание |
|---------|----------|
| `make up` | Запустить проект (dev) |
| `make up-prod` | Запустить проект (prod, локально) |
| `make down` | Остановить dev-контейнеры |
| `make down-prod` | Остановить prod-контейнеры |
| `make restart` | Перезапустить контейнеры |
| `make build` | Собрать образы (dev) |
| `make build-prod` | Собрать образы (prod) |
| `make rebuild` | Пересобрать dev-образы без кэша |
| `make rebuild-prod` | Пересобрать prod-образы без кэша |
| `make status` | Статус контейнеров (dev) |
| `make status-prod` | Статус контейнеров (prod) |
| `make clean` / `make clean-all` | Очистка dev |
| `make dev-reset` | Сброс среды разработки |
| `make clean-prod` / `make clean-all-prod` | Очистка prod |
| `make prod-reset` | Сброс prod-среды |

### Логи и shell

| Команда | Описание |
|---------|----------|
| `make logs` | Все dev-сервисы |
| `make logs-prod` | Все prod-сервисы |
| `make logs-node` | Node (Nuxt HMR, dev) |
| `make logs-node-prod` | Node (Nitro-сервер, prod) |
| `make logs-nginx-prod` | Nginx (reverse-proxy, prod) |
| `make shell-node` | Консоль Node (dev) |
| `make shell-node-prod` | Консоль Node (prod) |
| `make shell-nginx-prod` | Консоль Nginx (prod) |

### Зависимости и сборка

| Команда | Описание |
|---------|----------|
| `make setup` | Полная инициализация проекта |
| `make npm CMD="run lint"` | Любая npm-команда |
| `make npm-install` | `npm install` |
| `make npm-require PACKAGE=@pinia/nuxt` | `npm install <pkg>` |
| `make npm-require-dev PACKAGE=eslint` | `npm install -D <pkg>` |
| `make npm-build` | Сборка SSR (`npm run build`) |
| `make info` | Информация о проекте/портах |
| `make validate` | Проверка HTTP-доступности |

---

## Production-деплой

```bash
cp .env.production.example .env.production
make up-prod
make logs-prod
```

Для сервера используется только `docker-compose.prod.yml`: порты наружу он не открывает.

**Dokploy:**
1. Создайте сервис типа **Compose** и укажите файл `docker-compose.prod.yml`.
2. Перенесите значения из `.env.production` в **Environment**. `NGINX_PORT` не нужен.
3. В **Domains** выберите сервис `nuxt-nginx-ssr` и порт `80`. HTTPS берёт на себя Traefik.

Что важно перед деплоем:
- Заполнить `.env.production` (публичные `NUXT_PUBLIC_*` и приватные серверные переменные).
- Настроить мониторинг и автоперезапуск Node-контейнера (он держит нагрузку).
- Решить вопрос масштабирования: при росте нагрузки можно поднять несколько реплик Node за одним Nginx/балансировщиком.

---

## Архитектура Docker

### Development

```text
        ┌─────────────┐
        │   Browser   │
        └──────┬──────┘
               │ :3000 (HMR)
        ┌──────▼───────────┐
        │  Node 24 + Nuxt  │  ← код смонтирован с хоста (.:/app)
        │   dev-server     │
        └──────────────────┘
```

### Production

```text
        ┌─────────────┐
        │   Browser   │
        └──────┬──────┘
               │ :80 / :8060
        ┌──────▼──────┐
        │    Nginx    │  ← reverse-proxy
        │  (Alpine)   │
        └──────┬──────┘
               │ :3000 (внутр. сеть)
        ┌──────▼───────────┐
        │  Node 24 + Nitro │  ← node .output/server/index.mjs (SSR)
        └──────────────────┘
```

### Ключевая идея

В development — HMR через Nuxt dev-server. В production проект собирается в Nitro-сервер (`.output/`), который запускается Node-контейнером и рендерит HTML на каждый запрос. Nginx стоит перед ним как reverse-proxy.

---

## Переменные окружения Nuxt (runtime!)

Читаются **при запуске**: поправьте `.env.production` и выполните `make up-prod`, образ при этом не меняется. Новую переменную добавьте в три места:

1. `runtimeConfig` в `nuxt.config.ts`: в `public`, если она нужна браузеру, иначе уровнем выше;
2. `.env.docker` и `.env.production.example` (и в свои `.env`, `.env.production`);
3. `environment` в `docker-compose.prod.yml`.

```ts
const config = useRuntimeConfig();
config.apiSecret; // NUXT_API_SECRET: только на сервере
config.public.apiBase; // NUXT_PUBLIC_API_BASE: и в браузере
```

---

## SSL/TLS (HTTPS)

По умолчанию boilerplate рассчитан на HTTP. Для production HTTPS обычно завершается на внешнем reverse proxy / ingress или на самом Nginx (`nuxt.conf` — добавьте SSL-серверный блок и смонтируйте сертификаты).

---

## Troubleshooting

### Сайт не открывается (dev)
- Проверьте `make status`, `make logs-node`
- Убедитесь, что порт `NUXT_PORT` (3000) свободен

### HMR не работает
- Новые файлы не видны: проверьте, что в `docker-compose.yml` стоит `CHOKIDAR_USEPOLLING=false`, и выполните `make up`
- Не видны и правки (так бывает на Windows): удалите строку `CHOKIDAR_USEPOLLING` и выполните `make up`. Заработает опрос файлов, `vite.server.watch.usePolling = true` в `nuxt.config.ts`
- Проверьте проброс порта `3000:3000`

### Prod: 502 Bad Gateway от Nginx
- Node-контейнер упал — проверьте `make logs-node-prod`. После его перезапуска Nginx сам находит новый адрес, это занимает до 10 секунд
- Убедитесь, что `npm run build` отработал и существует `.output/server/index.mjs`
- Проверьте, что upstream в `nuxt.conf` указывает на сервис `nuxt-node-ssr:3000`

### Изменил переменную, но эффекта нет (prod)
- Обновите `.env.production` и перезапустите: `make down-prod && make up-prod`
- Убедитесь, что переменная объявлена в `runtimeConfig` (`nuxt.config.ts`)

### Новый пакет не виден в контейнере
- Устанавливайте через контейнер: `make npm-require PACKAGE=<pkg>`
- Не запускайте `npm install` на хосте под другой ОС — бинарники не запустятся в Alpine
