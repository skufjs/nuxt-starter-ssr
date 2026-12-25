// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2026-12-01',
  devtools: { enabled: true },

  // Режим SSR включён по умолчанию: страницу на каждый запрос создаёт сервер
  ssr: true,

  runtimeConfig: {
    // Только для сервера, в браузер не попадает: NUXT_API_SECRET
    apiSecret: '',
    // Видны в браузере: секреты сюда не кладите
    public: {
      appTitle: '', // NUXT_PUBLIC_APP_TITLE
      apiBase: '', // NUXT_PUBLIC_API_BASE
    },
  },

  vite: {
    server: {
      // Docker на Mac не всегда передаёт событие об изменении файла, поэтому опрос
      watch: { usePolling: true, interval: 500 },
    },
  },
});
