export const CHOICES = {
  quality: ['low', 'medium', 'high'],
  text: ['normal', 'large'],
  motion: ['full', 'reduced'],
  follow: ['on', 'off'],
} as const;
/** Mouse speed. 1 turns you about a third of a degree for each pixel. */
export const MOUSE = { min: 0.2, max: 3, step: 0.1 };
export type Settings = { [K in keyof typeof CHOICES]: (typeof CHOICES)[K][number] } & { mouse: number };
export const DEFAULTS: Settings = { quality: 'medium', text: 'normal', motion: 'full', follow: 'on', mouse: 1 };

/** Reads saved settings. Missing, damaged or outdated values fall back to the defaults. */
export function readSettings(saved: string | null): Settings {
  const out: Record<string, string | number> = { ...DEFAULTS };
  try {
    const s = JSON.parse(saved ?? '{}');
    if (Number.isFinite(s?.mouse)) out.mouse = Math.min(MOUSE.max, Math.max(MOUSE.min, s.mouse));
    for (const [k, allowed] of Object.entries(CHOICES)) if ((allowed as readonly string[]).includes(s?.[k])) out[k] = s[k];
  } catch { /* defaults */ }
  return out as Settings;
}
