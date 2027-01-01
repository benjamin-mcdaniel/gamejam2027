import { resolve } from 'node:path';
import { defineConfig } from 'vite';
import { GAME_NAME } from './src/config.ts';

const name = { name: 'game-name', transformIndexHtml: (html: string) => html.replaceAll('%GAME_NAME%', GAME_NAME) };

// Normal build: the game at /play/, for tests. Jam build: the game alone, for itch.io and scryer.gg.
export default defineConfig(({ mode }) => mode === 'jam'
  ? { root: 'play', base: './', publicDir: '../public', plugins: [name], build: { outDir: '../dist-jam', emptyOutDir: true } }
  : { plugins: [name], build: { rollupOptions: { input: resolve('play/index.html') } } });
