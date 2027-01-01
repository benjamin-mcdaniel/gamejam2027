import { SITE } from '../config';
import type { FromServer, Pose } from '../core/protocol';

export type Link = { send(w: Pose): void; listen(on: (m: FromServer) => void, lost: () => void): void; close(): void };

/** Connects to a room. Resolves once the server has let us in. */
export function joinRoom(code: string): Promise<Link> {
  const base = import.meta.env.MODE === 'jam' ? `wss://${SITE}` : location.origin.replace(/^http/, 'ws');
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(`${base}/api/room/${code}`);
    const timer = setTimeout(() => { ws.close(); reject(new Error('timeout')); }, 8000);
    let waiting: FromServer[] = [], on: ((m: FromServer) => void) | null = null, lost = () => {}, closing = false, open = false;
    ws.onmessage = e => {
      const m = JSON.parse(e.data) as FromServer;
      if (on) on(m); else waiting.push(m);
      if (m.t !== 'welcome') return;
      open = true; clearTimeout(timer);
      resolve({
        send: w => { if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify({ t: 'move', x: +w.x.toFixed(2), y: +w.y.toFixed(2), z: +w.z.toFixed(2), facing: +w.facing.toFixed(2), mounted: w.mounted })); },
        listen: (f, l) => { on = f; lost = l; waiting.forEach(f); waiting = []; },
        close: () => { closing = true; ws.close(); },
      });
    };
    ws.onclose = e => { clearTimeout(timer); if (!open) reject(new Error(e.code === 4001 ? 'full' : 'closed')); else if (!closing) lost(); };
  });
}
