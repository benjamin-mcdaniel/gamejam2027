export const CHOICES = {
  view: ['tilted', 'behind', 'map'],
  quality: ['low', 'medium', 'high'],
  text: ['normal', 'large'],
  motion: ['full', 'reduced'],
} as const;
export type Settings = { [K in keyof typeof CHOICES]: (typeof CHOICES)[K][number] };
export const DEFAULTS: Settings = { view: 'tilted', quality: 'medium', text: 'normal', motion: 'full' };

/** Reads saved settings. Missing, damaged or outdated values fall back to the defaults. */
export function readSettings(saved: string | null): Settings {
  const out: Record<string, string> = { ...DEFAULTS };
  try {
    const s = JSON.parse(saved ?? '{}');
    for (const [k, allowed] of Object.entries(CHOICES)) if ((allowed as readonly string[]).includes(s?.[k])) out[k] = s[k];
  } catch { /* defaults */ }
  return out as Settings;
}
