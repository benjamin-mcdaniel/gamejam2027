import type { App } from '../game/app';
import { friends } from './friends';
import { solo } from './solo';

export type Feature = {
  id: string;
  label: string;
  hint: string;
  /** Entry in docs/decisions.md that allows this to exist. A test checks it. */
  backing: string;
  /** Off until the owner has played it and said yes. */
  on: boolean;
  open(app: App): void;
};

/** Every feature joins the game here and nowhere else. Order is menu order. */
export const features: Feature[] = [solo, friends];

/** What the menu shows. `?preview=id` in the address also shows one switched-off feature. */
export const menuItems = (list: Feature[], preview: string | null) => list.filter(f => f.on || f.id === preview);
