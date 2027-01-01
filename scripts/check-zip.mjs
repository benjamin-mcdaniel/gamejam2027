// The jam's file limits for one itch.io browser ZIP. See docs/jam-rules.md.
import { readdirSync, readFileSync, statSync } from 'node:fs';
const root = 'dist-jam', files = readdirSync(root, { recursive: true }).map(String).filter(f => statSync(`${root}/${f}`).isFile());
const bytes = files.reduce((n, f) => n + statSync(`${root}/${f}`).size, 0), fail = [];
if (!files.includes('index.html')) fail.push('index.html must be at the top');
else if (/(src|href)="\//.test(readFileSync(`${root}/index.html`, 'utf8'))) fail.push('index.html uses absolute paths, which break on itch.io');
if (files.length > 10000) fail.push(`${files.length} files, limit 10,000`);
if (bytes > 512 * 2 ** 20) fail.push('larger than 512 MiB');
if (files.some(f => /\.(zip|rar|7z|tar|gz)$/i.test(f))) fail.push('contains another archive');
if (fail.length) { console.error(fail.join('\n')); process.exit(1); }
console.log(`Jam build is fine: ${files.length} files, ${(bytes / 1024).toFixed(0)} KB`);
