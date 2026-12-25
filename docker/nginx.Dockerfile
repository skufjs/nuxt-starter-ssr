# ==============================================================================
# Образ Nginx — Alpine (Nuxt 4, режим SSR, reverse-proxy)
# ==============================================================================
# Назначение:
# - Production: Nginx работает как reverse-proxy ПЕРЕД Node-контейнером с
#   Nitro-сервером (см. node.Dockerfile, stage production). Сам Nginx статику
#   не отдаёт — он лишь проксирует запросы на nuxt-node-ssr:3000.
#
# Зачем Nginx перед Node:
# - TLS-терминация, gzip, rate limiting, кеширование, security-заголовки.
# - В простых сценариях Node-контейнер можно публиковать и напрямую,
#   но reverse-proxy — индустриальный стандарт для SSR.
#
# Context: корень проекта (.)
# ==============================================================================

FROM nginx:1.31.11-alpine AS production

# Удаляем дефолтный конфиг и подставляем reverse-proxy конфиг Nuxt SSR
RUN rm -f /etc/nginx/conf.d/default.conf
COPY docker/nginx/conf.d/nuxt.conf /etc/nginx/conf.d/default.conf

CMD ["nginx", "-g", "daemon off;"]
