import { cleanCode, newCode } from '../../core/code';
import type { App } from '../../game/app';
import { button, el } from '../../game/dom';
import type { Feature } from '..';

function screen(app: App) {
  const error = el('p', { className: 'error', role: 'alert' });
  const input = el('input', { id: 'code', maxLength: 7, autocomplete: 'off', spellcheck: false, placeholder: 'K7M2P' });
  const form = el('form', { className: 'join' }, el('label', { htmlFor: 'code' }, 'Room code'), input, el('button', { type: 'submit' }, 'Join'));
  form.onsubmit = e => {
    e.preventDefault();
    const code = cleanCode(input.value);
    if (code) void app.enterRoom(code);
    else { error.textContent = 'Room codes have 5 letters and numbers.'; input.focus(); }
  };
  return app.screen('Play with friends', button('Start a room', 'You get a code to share', () => void app.enterRoom(newCode())), form, error);
}

export const friends: Feature = {
  id: 'friends', label: 'Play with friends', hint: 'Start a room or join one', backing: 'T-01', on: true,
  open: app => app.show(screen(app)),
};
