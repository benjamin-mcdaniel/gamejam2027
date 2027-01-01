type Props = Record<string, unknown>;
export function el<K extends keyof HTMLElementTagNameMap>(tag: K, props: Props = {}, ...children: (Node | string)[]): HTMLElementTagNameMap[K] {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(props)) k in e ? ((e as unknown as Props)[k] = v) : e.setAttribute(k, String(v));
  e.append(...children);
  return e;
}
export const button = (label: string, hint: string, onclick: () => void) =>
  el('button', { type: 'button', className: 'item', onclick }, el('strong', {}, label), hint ? el('small', {}, hint) : '');
