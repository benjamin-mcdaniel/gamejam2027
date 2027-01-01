import { DurableObject } from 'cloudflare:workers';
import { MAX_PLAYERS, parseMove, type FromServer, type Player } from '../core/protocol';
import type { Env } from '.';

/** One shared room. It sleeps between messages, so an idle room costs nothing. */
export class Room extends DurableObject<Env> {
  async fetch() {
    const { 0: client, 1: server } = new WebSocketPair();
    const players = this.players();
    if (players.length >= MAX_PLAYERS) {
      server.accept(); server.close(4001, 'full');
      return new Response(null, { status: 101, webSocket: client });
    }
    const used = new Set(players.map(p => p.id));
    let id = 0; while (used.has(id)) id++;
    const angle = (id / MAX_PLAYERS) * Math.PI * 2, me: Player = { id, x: Math.sin(angle) * 1.8, y: 0, z: Math.cos(angle) * 1.8, facing: 0, mounted: false };
    this.ctx.acceptWebSocket(server);
    server.serializeAttachment(me);
    server.send(JSON.stringify({ t: 'welcome', you: id, players: [...players, me] } satisfies FromServer));
    this.tell({ t: 'move', player: me }, server);
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(ws: WebSocket, message: string | ArrayBuffer) {
    const move = typeof message === 'string' ? parseMove(message) : null, me = ws.deserializeAttachment() as Player | null;
    if (!move || !me) return;
    const player = { ...move, id: me.id };
    ws.serializeAttachment(player);
    this.tell({ t: 'move', player }, ws);
  }
  webSocketClose(ws: WebSocket) { this.gone(ws); }
  webSocketError(ws: WebSocket) { this.gone(ws); }

  private gone(ws: WebSocket) {
    const me = ws.deserializeAttachment() as Player | null;
    if (!me) return;
    ws.serializeAttachment(null);
    this.tell({ t: 'left', id: me.id }, ws);
  }
  private players() { return this.ctx.getWebSockets().filter(w => w.readyState === WebSocket.OPEN).map(w => w.deserializeAttachment() as Player | null).filter(p => p !== null); }
  private tell(m: FromServer, except: WebSocket) {
    const text = JSON.stringify(m);
    for (const w of this.ctx.getWebSockets()) if (w !== except) try { w.send(text); } catch { /* already closing */ }
  }
}
