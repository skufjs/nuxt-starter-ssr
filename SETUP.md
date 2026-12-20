# Инструкция по работе с Nuxt Boilerplate — SSR

Этот boilerplate предназначен для развёртывания Nuxt 3 в режиме **SSR (Server-Side Rendering)** в Docker с архитектурой **Nuxt dev-server (Node.js 24) для разработки + Node/Nitro-сервер за Nginx reverse-proxy для production**.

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

> **Главное отличие от Hybrid:** SSR рендерит на сервере **каждый** маршрут. Если часть страниц должна быть SSG/ISR/SPA — берите `nuxt-starter-hybrid` с `routeRules`.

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
├── docker-compose.prod.local.yml # Прод: локальный запуск (с публикацией порта Nginx)
├── .dockerignore
├── .env.docker                   # Шаблон Docker-переменных для .env
├── .env.production.example       # Пример production-переменных (прокидываются в Node через env_file)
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
npx nuxi@latest init my-nuxt-app
cd my-nuxt-app
```

> Или через временный контейнер:
> ```bash
> docker run --rm -it -v "$(pwd)":/app -w /app node:24-alpine \
>   npx nuxi@latest init .
> ```

### Шаг 2. Копирование файлов boilerplate

Скопируйте папку `docker/`, compose-файлы, `Makefile`, `.dockerignore`, `.env.docker`, `.env.production.example` в корень проекта.

### Шаг 3. Настройка .env

```bash
cp .env.docker .env
```

```dotenv
NUXT_PORT=3000
NGINX_PORT=8060
NUXT_PUBLIC_APP_TITLE="Nuxt Starter SSR"
# NUXT_PUBLIC_API_BASE=http://localhost:8000/api
```

SSR включён по умолчанию — `nuxt.config.ts` править не нужно.

### Шаг 4. (Рекомендуется) HMR в Docker

```typescript
export default defineNuxtConfig({
  vite: { server: { watch: { usePolling: true } } },
})
```

### Шаг 5. Запуск

```bash
make setup
```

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
- `.env.production` прокидывается в Node-контейнер через `env_file` — runtime-config доступен на сервере.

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
| `make rebuild` | Пересобрать dev-образы без кэша |
| `make rebuild-prod` | Пересобрать prod-образы без кэша |
| `make status` | Статус контейнеров |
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
| `make npm-add PACKAGE=@pinia/nuxt` | `npm install <pkg>` |
| `make npm-add-dev PACKAGE=eslint` | `npm install -D <pkg>` |
| `make npm-dev` | Запустить Nuxt dev вручную |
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

Для реального деплоя используется `docker-compose.prod.yml` (без проброса портов — порт публикует внешний reverse proxy / ingress).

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

В отличие от SSG/SPA, при SSR переменные читаются **на сервере в рантайме**, а не «запекаются» в бандл. Поэтому:
- Менять значения можно **без пересборки** — достаточно обновить `.env.production` и перезапустить Node-контейнер.
- Приватные переменные (без префикса `PUBLIC`) остаются только на сервере и **не попадают** в клиентский бандл.
- Публичные (`NUXT_PUBLIC_*`) доступны и на сервере, и на клиенте.

Объявите соответствие в `nuxt.config.ts`:

```typescript
export default defineNuxtConfig({
  runtimeConfig: {
    apiSecret: '',        // ← NUXT_API_SECRET (только сервер)
    public: {
      appTitle: '',       // ← NUXT_PUBLIC_APP_TITLE
      apiBase: '',        // ← NUXT_PUBLIC_API_BASE
    },
  },
})
```

`.env.production` прокидывается в Node-контейнер через `env_file` (см. `docker-compose.prod*.yml`).

---

## SSL/TLS (HTTPS)

По умолчанию boilerplate рассчитан на HTTP. Для production HTTPS обычно завершается на внешнем reverse proxy / ingress или на самом Nginx (`nuxt.conf` — добавьте SSL-серверный блок и смонтируйте сертификаты).

---

## Troubleshooting

### Сайт не открывается (dev)
- Проверьте `make status`, `make logs-node`
- Убедитесь, что порт `NUXT_PORT` (3000) свободен

### HMR не работает
- `vite.server.watch.usePolling = true` в `nuxt.config.ts`
- `CHOKIDAR_USEPOLLING=true` (в `docker-compose.yml`) и проброс `3000:3000`

### Prod: 502 Bad Gateway от Nginx
- Node-контейнер ещё не поднялся/упал — проверьте `make logs-node-prod`
- Убедитесь, что `npm run build` отработал и существует `.output/server/index.mjs`
- Проверьте, что upstream в `nuxt.conf` указывает на сервис `nuxt-node-ssr:3000`

### Изменил переменную, но эффекта нет (prod)
- Обновите `.env.production` и перезапустите: `make down-prod && make up-prod`
- Убедитесь, что переменная объявлена в `runtimeConfig` (`nuxt.config.ts`)

### Новый пакет не виден в контейнере
- Устанавливайте через контейнер: `make npm-add PACKAGE=<pkg>`
- Не запускайте `npm install` на хосте под другой ОС — бинарники не запустятся в Alpine
