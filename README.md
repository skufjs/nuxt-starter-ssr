# Nuxt Boilerplate — SSR (Nuxt 3 + Node.js dev-server + Node/Nitro production за Nginx)

Этот репозиторий — **boilerplate** для развёртывания Nuxt 3 в режиме **SSR (Server-Side Rendering, режим по умолчанию)** в Docker. Проект рассчитан на скаффолдер `npx nuxi@latest init`. Сделан по образу и подобию `vue-starter-vite`: та же структура `docker/`, те же имена compose-файлов и единый «язык команд» через `Makefile`.

> **Что такое SSR?** HTML генерируется **на сервере при каждом запросе**. Node-сервер (Nitro) выполняет код страницы, дёргает API и отдаёт готовый HTML → мгновенный контент и идеальное SEO. Затем подгружается JS и происходит гидратация. **В проде нужен живой Node-рантайм.**

## 👨‍👩‍👧‍👦 Семейство Nuxt-стартеров

| Стартер | Режим | Что в проде | Когда брать |
|---|---|---|---|
| **`nuxt-starter-ssr` (этот)** | SSR (по умолчанию) | **Node-контейнер (+ Nginx proxy)** | Динамика + SEO (e-commerce, новости, соцсети) |
| `nuxt-starter-hybrid` | Hybrid (`routeRules`) | Node-контейнер (+ Nginx proxy) | Сложные сайты: часть SSG, часть SSR/SPA |
| `nuxt-starter-ssg` | SSG (`nuxt generate`) | Nginx + статика | Блоги, документация, лендинги, портфолио |
| `nuxt-starter-spa` | SPA (`ssr: false`) | Nginx + статика | Приложения «за логином» без SEO |

**Инфраструктурно SSR и Hybrid — один мир (Node-контейнер).** Главное отличие: в SSR на сервере рендерится **каждый** маршрут, а в Hybrid режим выбирается **для каждого маршрута отдельно** через `routeRules`.

## 🚀 Основные возможности

*   **Современный стек:**
    *   **Node.js 24 (Alpine)** — dev-сервер Nuxt с HMR (dev) и собранный **Nitro-сервер** (prod) на порту `3000`.
    *   **Nginx 1.29 (Alpine)** — **reverse-proxy** перед Node-контейнером (TLS/gzip/security).
*   **Разделение окружений:** **Development** (монтирование кода + HMR) и **Production** (multi-stage сборка Nitro + Node-рантайм за Nginx).
*   **Runtime-config:** переменные читаются на сервере **в рантайме** (через `env_file`), пересборка для смены значений не нужна.
*   **Makefile** — автоматизация всех рутинных операций.

## 🤔 Архитектура прода (Node + Nginx)

В отличие от SSG/SPA, прод-образ — это **не Nginx со статикой**, а **Node-контейнер с Nitro-сервером**:

```text
Browser → Nginx (reverse-proxy, :80) → Node/Nitro (:3000, SSR при каждом запросе)
```

*   **Node-контейнер** (`nuxt-node-ssr`) запускает `node .output/server/index.mjs` — это и есть SSR.
*   **Nginx** (`nuxt-nginx-ssr`) проксирует на него запросы и берёт на себя TLS, gzip, security-заголовки. В простых сценариях Node можно публиковать и напрямую, но reverse-proxy — индустриальный стандарт.

## 📂 Структура проекта

*   `docker/node.Dockerfile` — multi-stage: `development` (HMR) + `frontend-build` (`npm run build`) + `production` (Nitro-сервер).
*   `docker/nginx.Dockerfile` — reverse-proxy образ.
*   `docker/nginx/conf.d/nuxt.conf` — конфиг reverse-proxy (`proxy_pass` на `nuxt-node-ssr:3000`).
*   `docker-compose.yml` — разработка (Nuxt HMR).
*   `docker-compose.prod.yml` — прод (Node + Nginx, без проброса портов).
*   `docker-compose.prod.local.yml` — локальный запуск прода.
*   `Makefile` — пульт управления.

## 🛠 Быстрый старт (Development)

1.  Создайте Nuxt-проект:
    ```bash
    npx nuxi@latest init my-nuxt-app
    cd my-nuxt-app
    ```
2.  Скопируйте в корень содержимое boilerplate (`docker/`, compose-файлы, `Makefile`, `.dockerignore`, `.env.docker`, `.env.production.example`).
3.  Создайте `.env`: `cp .env.docker .env`
4.  Запустите: `make setup`

SSR — это режим Nuxt **по умолчанию**, поэтому никаких правок `nuxt.config.ts` не требуется (`ssr: true`).

## 💻 Основные команды (Makefile)

*   `make up` — Запустить dev-режим (Nuxt HMR на порту `3000`).
*   `make up-prod` — Запустить прод локально (Nginx `8060` → Node `3000`).
*   `make down` / `make down-prod` — Остановить контейнеры.
*   `make npm-build` — Собрать SSR-приложение (`.output/server`).
*   `make logs-node-prod` — Логи Nitro-сервера (prod).
*   `make logs-nginx-prod` — Логи reverse-proxy (prod).
*   `make shell-node` / `make shell-node-prod` — Консоль Node-контейнера.
*   `make info` — Информация о портах и сервисах.

## 🔗 Доступы (Default)

*   **Nuxt dev-server (HMR):** [http://localhost:3000](http://localhost:3000)
*   **Nginx reverse-proxy (prod local):** [http://localhost:8060](http://localhost:8060)

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*
