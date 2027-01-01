import { cleanCode } from '../core/code';
import { checkEmail } from '../core/email';
export { Room } from './room';

export interface Env {
  DB: D1Database;
  ROOMS: DurableObjectNamespace;
  SIGNUP_LIMIT: RateLimit;
  ROOM_LIMIT: RateLimit;
}
const say = (status: number) => new Response(null, { status });

async function signup(request: Request, env: Env, who: string) {
  if (request.method !== 'POST') return say(405);
  if (!(await env.SIGNUP_LIMIT.limit({ key: who })).success) return say(429);
  const text = await request.text();
  if (text.length > 1000) return say(400);
  let body: Record<string, unknown>;
  try { body = JSON.parse(text) ?? {}; } catch { return say(400); }
  // Only bots fill in the hidden box. They get the same answer as everyone else.
  if (body.website) return say(204);
  const email = checkEmail(body.email);
  if (!email) return say(400);
  await env.DB.prepare('INSERT INTO signups (email, agreed_to, agreed_at) VALUES (?, ?, ?) ON CONFLICT (email) DO NOTHING')
    .bind(email, 'game news only', new Date().toISOString()).run();
  return say(204);
}

export default {
  async fetch(request, env) {
    const { pathname } = new URL(request.url), who = request.headers.get('cf-connecting-ip') ?? 'local';
    if (pathname === '/api/signup') return signup(request, env, who);
    const room = pathname.match(/^\/api\/room\/([^/]+)$/);
    if (room) {
      const code = cleanCode(room[1]);
      if (!code) return say(404);
      if (request.headers.get('upgrade') !== 'websocket') return say(426);
      if (!(await env.ROOM_LIMIT.limit({ key: who })).success) return say(429);
      return env.ROOMS.get(env.ROOMS.idFromName(code)).fetch(request);
    }
    return say(404);
  },
} satisfies ExportedHandler<Env>;
