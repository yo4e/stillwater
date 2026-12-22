// Rebuild only Godot-generated files. The custom HTML, styles, viewer and
// panorama images in docs/ are maintained in place and must be kept intact.
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {gzipSync, gunzipSync} from 'node:zlib';

const root = fileURLToPath(new URL('.', import.meta.url));
const src = path.resolve(process.argv[2] || path.join(root, 'build'));
const out = path.join(root, 'docs');
if (fs.realpathSync(src) === fs.realpathSync(out)) {
  throw Error('Export into build/ first. Never export directly into docs/.');
}

const shell = ['index.html', 'main.css', 'walk.js', 'album.js', 'lake.jpg', '.nojekyll'];
for (let i = 0; i < 3; i++) {
  for (const side of ['front', 'right', 'back', 'left', 'up', 'down']) {
    shell.push(`view${i}_${side}.jpg`);
  }
}
for (const name of shell) fs.accessSync(path.join(out, name), fs.constants.R_OK);

const read = name => fs.readFileSync(path.join(src, name));
const page = read('index.html').toString();
const match = page.match(/const\s+GODOT_CONFIG\s*=\s*(\{[\s\S]*?\})\s*;/);
if (!match) throw Error('Expected the original Godot HTML shell in build/.');
if (/GODOT_THREADS_ENABLED\s*=\s*true/.test(page)) throw Error('Use a single-threaded Web export.');
const cfg = JSON.parse(match[1]);
const wasm = read('index.wasm');
const pck = read('index.pck');
if (wasm.readUInt32LE(0) !== 0x6d736100) throw Error('Invalid WebAssembly module.');
if (pck.toString('ascii', 0, 4) !== 'GDPC') throw Error('Invalid Godot pack.');
const binary = gzipSync(wasm, {level: 9});
if (!gunzipSync(binary).equals(wasm)) throw Error('Gzip validation failed.');
Object.assign(cfg, {
  executable: 'index', mainPack: 'index.pck',
  fileSizes: {'index.wasm': wasm.length, 'index.pck': pck.length},
  canvasResizePolicy: 2, serviceWorker: '', ensureCrossOriginIsolationHeaders: false
});
const files = {
  'index.js': read('index.js'),
  'index.pck': pck,
  'engine.bin': binary,
  'config.js': 'window.StillwaterConfig=' + JSON.stringify(cfg) + ';',
  'godot-license.txt': fs.readFileSync(path.join(root, 'godot-license.txt')),
  'index.audio.worklet.js': read('index.audio.worklet.js'),
  'index.audio.position.worklet.js': read('index.audio.position.worklet.js')
};
// Validate all build inputs before replacing any live files.
for (const [name, buf] of Object.entries(files)) {
  const target = path.join(out, name);
  if (fs.existsSync(target) && fs.readFileSync(target).equals(Buffer.from(buf))) continue;
  fs.writeFileSync(target + '.new', buf);
  fs.renameSync(target + '.new', target);
  console.log('Updated', name, Buffer.byteLength(buf));
}
