import { resolve } from 'node:path';
import { defineConfig } from 'vite';
import { GAME_NAME } from './src/config.ts';

const name = { name: 'game-name', transformIndexHtml: (html: string) => html.replaceAll('%GAME_NAME%', GAME_NAME) };

// Normal build: scryer.gg with the game at /play/. Jam build: the game alone, ready to zip for itch.io.
export default defineConfig(({ mode }) => mode === 'jam'
  ? { root: 'play', base: './', publicDir: false, plugins: [name], build: { outDir: '../dist-jam', emptyOutDir: true } }
  : { plugins: [name], build: { rollupOptions: { input: [resolve('index.html'), resolve('play/index.html')] } } });
