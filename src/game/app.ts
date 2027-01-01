import { GAME_NAME, SITE } from '../config';
import { cleanCode } from '../core/code';
import { seedFrom } from '../core/rng';
import { CHOICES, MOUSE, readSettings, type Settings } from '../core/settings';
import { features, menuItems } from '../features';
import { startBackdrop } from './backdrop';
import { button, el } from './dom';
import { joinRoom, type Link } from './net';

const KEY = 'game-settings';
const load = () => { try { return localStorage.getItem(KEY); } catch { return null; } };

export class App {
  settings: Settings = readSettings(load());
  private ui = document.getElementById('ui')!;
  private backdrop = startBackdrop(document.getElementById('backdrop') as HTMLCanvasElement);
  private leave: (() => void) | null = null;

  start() {
    if (!load() && matchMedia('(prefers-reduced-motion: reduce)').matches) this.settings = { ...this.settings, motion: 'reduced' };
    this.apply();
    document.addEventListener('keydown', e => this.key(e));
    this.home();
    const code = cleanCode(location.hash.replace('#join-', ''));
    if (code && location.hash.startsWith('#join-')) void this.enterRoom(code);
  }

  show(screen: HTMLElement) {
    this.ui.replaceChildren(screen);
    screen.querySelector<HTMLElement>('button, input')?.focus({ preventScroll: true });
  }

  /** A menu page with a title and a way back. Features use this for their own pages. */
  screen(title: string, ...children: HTMLElement[]) {
    return el('section', { className: 'panel' }, el('h2', {}, title), ...children, button('Back', '', () => this.home()));
  }

  home() {
    this.leave?.(); this.leave = null;
    this.backdrop.run(true);
    const items = menuItems(features, new URLSearchParams(location.search).get('preview'));
    this.show(el('section', { className: 'panel home' }, el('h1', {}, GAME_NAME),
      ...items.map(f => button(f.label, f.hint, () => f.open(this))),
      button('Settings', '', () => this.settingsPage()), button('Credits', '', () => this.credits())));
  }

  private settingsPage() {
    const names: Record<string, string> = { quality: 'Graphics', text: 'Text size', motion: 'Motion', follow: 'Lock camera behind you when you move' };
    const rows = (Object.keys(CHOICES) as (keyof typeof CHOICES)[]).map(k => el('fieldset', {}, el('legend', {}, names[k]),
      ...CHOICES[k].map(v => el('label', {}, el('input', { type: 'radio', name: k, checked: this.settings[k] === v, onchange: () => this.set(k, v) }), v[0].toUpperCase() + v.slice(1)))));
    const value = el('output', {}, this.settings.mouse.toFixed(1)), slider = el('input', { type: 'range', id: 'mouse', min: String(MOUSE.min), max: String(MOUSE.max), step: String(MOUSE.step) });
    slider.value = String(this.settings.mouse);
    slider.oninput = () => { value.textContent = Number(slider.value).toFixed(1); this.set('mouse', Number(slider.value)); };
    const mouse = el('div', { className: 'slide' }, el('label', { htmlFor: 'mouse' }, 'Mouse speed'), slider, value);
    this.show(this.screen('Settings', mouse, ...rows));
  }

  set(key: keyof Settings, value: string | number) {
    this.settings = { ...this.settings, [key]: value } as Settings;
    try { localStorage.setItem(KEY, JSON.stringify(this.settings)); } catch { /* not saved, still applied */ }
    this.apply();
  }

  private apply() {
    document.documentElement.dataset.text = this.settings.text;
    this.backdrop.still(this.settings.motion === 'reduced');
  }

  private credits() {
    this.show(this.screen('Credits',
      el('p', {}, 'Made by one developer with Claude, an AI by Anthropic, which wrote the code and drew the visuals.'),
      el('p', {}, 'Built with three.js. Typefaces: Grenze by Omnibus-Type and Alegreya Sans by Juan Pablo del Peral.')));
  }

  /** Opens the test room. With a code, others who use the same code are there too. */
  async enterRoom(code?: string) {
    const status = el('p', { role: 'status' }, 'Opening…');
    this.show(el('section', { className: 'panel' }, status));
    let link: Link | null = null;
    try {
      const [{ startWorld }, joined] = await Promise.all([import('./world'), code ? joinRoom(code) : null]);
      link = joined;
      const players = el('span', { id: 'players', role: 'status' }, '');
      status.textContent = ''; status.className = 'status'; status.removeAttribute('role');
      const hud = el('div', { className: 'hud' }, el('button', { type: 'button', onclick: () => this.home() }, 'Menu'), status);
      if (code) {
        const share = el('button', { type: 'button' }, `Room ${code}: copy link`);
        share.onclick = async () => {
          const url = `https://${SITE}/play/#join-${code}`;
          try { await navigator.clipboard.writeText(url); share.textContent = 'Link copied'; } catch { share.textContent = url; }
        };
        hud.append(share, players);
      }
      const help = el('p', { className: 'help' }, 'W S run, A D strafe, Space jump, F levitate, R run on. Hold right mouse to steer, left mouse to look around, wheel to zoom. H is a test hit.');
      this.backdrop.run(false);
      this.ui.replaceChildren(hud, help);
      const world = startWorld(document.getElementById('world') as HTMLCanvasElement, {
        seed: seedFrom(code ?? 'solo'), settings: () => this.settings, link,
        onPlayers: n => { players.textContent = n === 1 ? 'Only you so far' : `${n} players here`; },
        onStatus: text => { if (status.textContent !== text) status.textContent = text; },
        onLost: () => { this.home(); this.show(this.screen('Connection lost', el('p', {}, 'The room closed or your connection dropped. You can join again with the same code.'))); },
      });
      this.leave = () => { link?.close(); world.stop(); };
    } catch (e) {
      link?.close();
      console.error(e);
      this.home();
      this.show(this.screen('Could not open the room', el('p', {}, e instanceof Error && e.message === 'full' ? 'That room is full.' : 'Check your connection and try again.')));
    }
  }

  private key(e: KeyboardEvent) {
    if (e.key === 'Escape') return this.home();
    if (this.leave) return;
    if (e.key !== 'ArrowDown' && e.key !== 'ArrowUp') return;
    if ((e.target as HTMLElement).matches('input[type=radio], input[type=range]')) return;
    const all = [...this.ui.querySelectorAll<HTMLElement>('button, input')], i = all.indexOf(document.activeElement as HTMLElement);
    all[(i + (e.key === 'ArrowDown' ? 1 : -1) + all.length) % all.length]?.focus();
    e.preventDefault();
  }
}
