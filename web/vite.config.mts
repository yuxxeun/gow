/// <reference types="vitest" />
/// <reference types="vite/client" />

import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';
import createReactPlugin from '@vitejs/plugin-react';
import createReScriptPlugin from '@jihchi/vite-plugin-rescript';
import tailwindcss from '@tailwindcss/vite';

// https://vitejs.dev/config/
export default defineConfig({
  plugins: [
    createReactPlugin(),
    createReScriptPlugin({ loader: { output: '.', suffix: '.bs.js' } }),
    tailwindcss(),
  ],
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
    },
  },
  server: {
    proxy: {
      '/api': { target: 'http://localhost:8000', changeOrigin: true },
      '/s/': { target: 'http://localhost:8000', changeOrigin: true },
    },
  },
  test: {
    include: ['tests/**/*_test*.js'],
    globals: true,
    environment: 'jsdom',
    setupFiles: './tests/setup.ts',
  },
});
