import { cleanCode } from '../core/code';
/** Used for testing here. scryer.gg runs the same rooms from the scryergg repo. */
export { Room } from './room';

export interface Env {
  ROOMS: DurableObjectNamespace;
  ROOM_LIMIT: RateLimit;
}
const say = (status: number) => new Response(null, { status });

export default {
  async fetch(request, env) {
    const { pathname } = new URL(request.url), who = request.headers.get('cf-connecting-ip') ?? 'local';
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
