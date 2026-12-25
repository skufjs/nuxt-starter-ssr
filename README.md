# Nuxt Boilerplate — SSR (Nuxt 4 + Node/Nitro за Nginx)

**Boilerplate** для проектов на Nuxt 4 в режиме **SSR (Server-Side Rendering, режим по умолчанию)** в Docker.

> **Что такое SSR?** Коротко: страницу создаёт **сервер на каждый запрос**: выполняет код, получает данные и отдаёт готовый HTML. Дальше в браузере работает обычный Vue. В production нужен Node.

## 🎯 Для каких проектов

| Что делаете | Почему | Что брать |
|---|---|---|
| Лендинг, портфолио, документация, блог компании | Содержимое одинаково для всех и меняется редко | `nuxt-starter-ssg` |
| Админка, CRM, дашборд, личный кабинет, внутренний инструмент | Всё за логином, поисковики не нужны | `nuxt-starter-spa` |
| **Интернет-магазин, новости, объявления, соцсеть, поиск билетов** | Данные меняются часто или у каждого свои, а поисковики нужны | **`nuxt-starter-ssr` (этот)** |
| Магазин с блогом и админкой, сервис с лендингом и кабинетом, медиа | В одном проекте есть страницы разных видов | `nuxt-starter-hybrid` |
| Виджет, учебный проект на чистом Vue | Возможности Nuxt не нужны | `vue-starter-vite` |
| Сайт вместе с бэкендом на NestJS | Нужны база, очередь, вход | `nestjs-starter-*-nuxt` |

Не уверены — берите `nuxt-starter-hybrid`: без правил он работает как SSR, а нужный режим включается одной строкой для любого адреса.

| | SPA | SSG | **SSR** | Hybrid |
|---|---|---|---|---|
| Кто создаёт страницу | браузер | сборка | сервер, на каждый запрос | зависит от адреса |
| Поисковики и превью в соцсетях | плохо | отлично | отлично | отлично, кроме `ssr: false` |
| Свои данные у каждого посетителя | да | только в браузере | да | да, без кеша |
| Как обновить содержимое | само, через API | пересобрать сайт | само | само, по сроку кеша |
| Папка `server/` в production | не работает | не работает | работает | работает |
| Что в production | Nginx | Nginx | Node и Nginx | Node и Nginx |

## 🚀 Основные возможности

*   **Nuxt 4** и **Node.js 24 (Alpine)**. Правки кода появляются в браузере сразу (HMR).
*   **Nginx 1.31 (Alpine)** в production: стоит перед Node, сжимает ответы и добавляет заголовки безопасности.
*   **Development** и **Production** разделены: отдельные compose-файлы и образы.
*   **Режим уже настроен** в `nuxt.config.ts`, пример страницы показывает его работу.
*   **Makefile** для всех операций.

## 🛠 Быстрый старт (Development)

1.  Создайте проект:
    ```bash
    npm create nuxt@latest my-nuxt-app -- --template minimal --packageManager npm --no-gitInit --no-modules
    cd my-nuxt-app
    ```
2.  Скопируйте в него файлы boilerplate — шаг 2 в [SETUP.md](SETUP.md).
3.  Запустите:
    ```bash
    cp .env.docker .env
    make setup
    ```

## ⚙️ Подробная настройка SSR

Режим работает по умолчанию, `ssr: true` в `nuxt.config.ts` стоит только для ясности.

### Данные

```ts
const { data: product, error } = await useFetch(`/api/products/${id}`);
if (error.value) {
  throw createError({ statusCode: error.value.statusCode ?? 500, fatal: true });
}
```

- При открытии страницы запрос делает сервер, и данные сразу есть в HTML. При переходе по ссылке — браузер.
- **Не берите `$fetch` для загрузки страницы:** запрос уйдёт дважды, с сервера и из браузера. `$fetch` нужен для действий: нажатие кнопки, отправка формы.
- `createError` передаёт поисковику правильный код ответа. Без него страница несуществующего товара ответит 200.

### Секреты и свои обработчики

Файлы из `server/api/` работают на сервере, поэтому ключ внешнего сервиса в браузер не попадает:

```ts
// server/api/products/[id].get.ts
export default defineEventHandler((event) => {
  const { apiSecret, public: { apiBase } } = useRuntimeConfig(event);
  return $fetch(`${apiBase}/products/${getRouterParam(event, 'id')}`, {
    headers: { authorization: `Bearer ${apiSecret}` },
  });
});
```

### Код только для браузера

`window`, `document` и `localStorage` на сервере нет. Обращайтесь к ним в `onMounted` или оберните компонент в `<ClientOnly>`.

### Общее состояние

Один процесс Node обслуживает всех посетителей. Переменная на уровне файла станет общей, и данные одного человека увидит другой:

```ts
const user = ref(null); // так нельзя: вне setup это одно значение на всех
const useUser = () => useState('user', () => null); // так правильно: своё на каждый запрос
```

### Нагрузка

Каждый заход — работа сервера. Если страница одинакова для всех, храните её в кеше: `routeRules: { '/news': { swr: 60 } }`. Если таких страниц много, берите `nuxt-starter-hybrid`: там это описано подробно.

### Переменные

Читаются **при запуске**: поправьте `.env.production` и выполните `make up-prod`, образ при этом не меняется. Новую переменную добавьте в три места:

1. `runtimeConfig` в `nuxt.config.ts`: в `public`, если она нужна браузеру, иначе уровнем выше;
2. `.env.docker` и `.env.production.example` (и в свои `.env`, `.env.production`);
3. `environment` в `docker-compose.prod.yml`.

```ts
const config = useRuntimeConfig();
config.apiSecret; // NUXT_API_SECRET: только на сервере
config.public.apiBase; // NUXT_PUBLIC_API_BASE: и в браузере
```

## 📂 Структура проекта

*   `nuxt.config.ts` — режим и настройки Nuxt.
*   `app/app.vue`, `app/pages/`, `server/routes/health.get.ts` — страницы и проверка состояния.
*   `docker/node.Dockerfile` — разработка, сборка и production.
*   `docker/nginx.Dockerfile` — Nginx перед Node.
*   `docker/nginx/conf.d/nuxt.conf` — настройки Nginx.
*   `docker-compose.yml` — разработка.
*   `docker-compose.prod.yml` — production на сервере.
*   `docker-compose.prod.local.yml` — добавка для запуска production на своей машине.
*   `Makefile` — главный пульт управления проектом.

Production устроен так:

```text
Browser → Nginx (:80) → Node/Nitro (:3000)
```

## 💻 Основные команды (Makefile)

*   `make up` — Запустить dev-режим (Nuxt HMR на порту `3000`).
*   `make up-prod` — Запустить прод локально (Nginx `8060` → Node `3000`).
*   `make down` / `make down-prod` — Остановить контейнеры.
*   `make npm-build` — Собрать SSR-приложение (`.output/server`).
*   `make logs-node-prod` — Логи сервера Nuxt (prod).
*   `make logs-nginx-prod` — Логи reverse-proxy (prod).
*   `make shell-node` / `make shell-node-prod` — Консоль Node-контейнера.
*   `make info` — Информация о портах и сервисах.

## 🔗 Доступы (Default)

*   **Nuxt dev-server (HMR):** [http://localhost:3000](http://localhost:3000)
*   **Nginx reverse-proxy (prod local):** [http://localhost:8060](http://localhost:8060)

---
*Подробная инструкция по установке и настройке находится в [SETUP.md](SETUP.md).*
