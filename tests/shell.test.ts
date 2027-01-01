import { describe, expect, test } from 'vitest';
import { cleanCode, newCode } from '../src/core/code';
import { MAX_PLAYERS, parseMove } from '../src/core/protocol';
import { checkEmail } from '../src/core/email';
import { DEFAULTS, readSettings } from '../src/core/settings';
import { features, menuItems } from '../src/features';
import { readFileSync } from 'node:fs';

describe('room codes', () => {
  test('new codes are always valid', () => { for (let i = 0; i < 300; i++) { const c = newCode(); expect(cleanCode(c)).toBe(c); } });
  test('typed codes are forgiving', () => expect(cleanCode(' k7m-2p ')).toBe('K7M2P'));
  test.each(['', 'ABC', 'ABCDEF', 'AB<DE', 'O0I1L'])('rejects %j', c => expect(cleanCode(c)).toBeNull());
});

describe('messages from players', () => {
  test('a normal move passes', () => expect(parseMove('{"t":"move","x":1,"z":2,"facing":0.5}')).toEqual({ x: 1, z: 2, facing: 0.5 }));
  test.each(['', 'nope', '[]', 'null', '{"t":"move"}', '{"t":"move","x":"1","z":2,"facing":0}', '{"t":"move","x":1e999,"z":0,"facing":0}', '{"t":"move","x":500,"z":0,"facing":0}', 'x'.repeat(5000)])(
    'junk is dropped: %#', m => expect(parseMove(m)).toBeNull());
  test('rooms have a limit', () => expect(MAX_PLAYERS).toBeLessThanOrEqual(8));
});

describe('sign-up email', () => {
  test('tidies a real address', () => expect(checkEmail('  Ann.Lee+game@Example.COM ')).toBe('ann.lee+game@example.com'));
  test.each([undefined, 5, '', 'ann', 'ann@', '@x.com', 'a b@x.com', 'ann@x', 'a@b@c.com', 'a'.repeat(250) + '@x.com'])('rejects %j', e => expect(checkEmail(e)).toBeNull());
});

describe('settings', () => {
  test('nothing saved gives the defaults', () => expect(readSettings(null)).toEqual(DEFAULTS));
  test('damaged or unknown values fall back', () => expect(readSettings('{"quality":"ultra","view":"behind"')).toEqual(DEFAULTS));
  test('good values are kept, bad ones are not', () => expect(readSettings('{"quality":"ultra","view":"behind"}')).toEqual({ ...DEFAULTS, view: 'behind' }));
});

describe('feature list', () => {
  test('ids are unique', () => expect(new Set(features.map(f => f.id)).size).toBe(features.length));
  test('a switched-off feature never reaches the menu unless asked for by link', () => {
    const off = { id: 'x', label: 'X', hint: '', backing: 'D-01', on: false, open() {} };
    expect(menuItems([off], null)).toEqual([]);
    expect(menuItems([off], 'x')).toEqual([off]);
  });
  test('every feature points to something the owner approved', () => {
    const register = readFileSync('docs/decisions.md', 'utf8');
    const approved = register.slice(register.indexOf('## Approved'), register.indexOf('## Stated'));
    const tooling = register.slice(register.indexOf('## Tooling choices'), register.indexOf('## Rejected'));
    for (const f of features) expect((approved + tooling).includes(`| ${f.backing} `), `${f.id} cites ${f.backing}`).toBe(true);
  });
});
