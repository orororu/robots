// Writes assets/textures.json: the table from texture names to image files.
//
// For now every texture is its own page (one image file, the whole image).
// The atlas packer will write the same format with many frames per page,
// so code that draws textures doesn't change when we start packing.
//
//   node assets/tools/textures.mjs
import { readFileSync, writeFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const dir = join(root, 'textures');

function webpSize(file) {
  const b = readFileSync(file);
  if (b.toString('ascii', 0, 4) !== 'RIFF' || b.toString('ascii', 8, 12) !== 'WEBP') throw new Error(`${file}: not a WebP`);
  const kind = b.toString('ascii', 12, 16);
  if (kind === 'VP8 ') return [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff];
  if (kind === 'VP8L') {
    const [b0, b1, b2, b3] = [b[21], b[22], b[23], b[24]];
    return [1 + (((b1 & 0x3f) << 8) | b0), 1 + (((b3 & 0xf) << 10) | (b2 << 2) | ((b1 & 0xc0) >> 6))];
  }
  if (kind === 'VP8X') return [1 + b.readUIntLE(24, 3), 1 + b.readUIntLE(27, 3)];
  throw new Error(`${file}: unknown WebP chunk ${kind}`);
}

function walk(d) {
  return readdirSync(d).sort().flatMap(n => {
    const p = join(d, n);
    return statSync(p).isDirectory() ? walk(p) : n.endsWith('.webp') ? [p] : [];
  });
}

const pages = [], frames = {};
for (const file of walk(dir)) {
  const size = webpSize(file);
  const name = relative(dir, file).replace(/\\/g, '/').replace(/\.webp$/, '');
  frames[name] = { page: pages.length, rect: [0, 0, ...size], offset: [0, 0], size };
  pages.push({ file: relative(root, file).replace(/\\/g, '/'), size });
}
const out = { schema: 'robots/textures@1', pages, frames };
const json = JSON.stringify(out, null, 2).replace(/\[\s+([-\d.,\s]+?)\s+\]/g, (_, a) => '[' + a.split(/,\s*/).join(', ') + ']');
writeFileSync(join(root, 'textures.json'), json + '\n');
console.log(`${Object.keys(frames).length} textures, ${pages.length} pages`);
