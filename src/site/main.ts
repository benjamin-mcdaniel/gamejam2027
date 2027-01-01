import '@fontsource/grenze/latin-600.css';
import '@fontsource/alegreya-sans/latin-400.css';
import '@fontsource/alegreya-sans/latin-700.css';
import './site.css';
import { startBackdrop } from '../game/backdrop';

const backdrop = startBackdrop(document.getElementById('backdrop') as HTMLCanvasElement);
backdrop.still(matchMedia('(prefers-reduced-motion: reduce)').matches);
backdrop.run(true);

const form = document.getElementById('signup') as HTMLFormElement, result = document.getElementById('result')!;
form.onsubmit = async e => {
  e.preventDefault();
  const button = form.querySelector('button')!;
  button.disabled = true;
  let message = 'That did not go through. Please try again in a minute.';
  try {
    const r = await fetch('/api/signup', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(Object.fromEntries(new FormData(form))) });
    if (r.ok) { form.reset(); message = 'You are on the list. We will write when there is something to play.'; }
    else if (r.status === 400) message = 'That does not look like an email address.';
  } catch { /* offline: keep the general message */ }
  result.textContent = message;
  button.disabled = false;
};
