// No 0, 1, I, L or O, so a code can be read aloud.
const LETTERS = '23456789ABCDEFGHJKMNPQRSTUVWXYZ', LENGTH = 5;

export function newCode(): string {
  return Array.from(crypto.getRandomValues(new Uint32Array(LENGTH)), n => LETTERS[n % LETTERS.length]).join('');
}

/** Tidies a typed room code. Returns null if it cannot be one. */
export function cleanCode(text: string): string | null {
  const c = text.toUpperCase().replace(/[\s-]/g, '');
  return c.length === LENGTH && [...c].every(l => LETTERS.includes(l)) ? c : null;
}
