// Run with "node tools/check_payload.mjs [path/to/docs]" after packaging.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {gunzipSync} from 'node:zlib';

const dir = process.argv[2] || fileURLToPath(new URL('../docs/', import.meta.url));
const read = name => fs.readFileSync(path.join(dir, name));
const size = name => fs.statSync(path.join(dir, name)).size;
const manifest = JSON.parse(read('config.js').toString().match(/=({.*});/)[1]);
const engine = gunzipSync(read('engine.bin'));
assert.equal(engine.toString('ascii', 1, 4), 'asm');
assert.equal(engine.length, manifest.fileSizes['index.wasm']);
assert.equal(read('index.pck').toString('ascii', 0, 4), 'GDPC');
assert.equal(size('index.pck'), manifest.fileSizes['index.pck']);
const base = ['index.html','main.css','index.js','config.js','walk.js','lake.jpg',
    'index.audio.worklet.js','index.audio.position.worklet.js','engine.bin','index.pck'];
const panorama = [0,1,2].flatMap(i => ['front','right','back','left','up','down']
    .map(face => 'view'+i+'_'+face+'.jpg'));
for (const name of ['lake.jpg', ...panorama]) {
    const jpg = read(name);
    assert.equal(jpg.readUInt16BE(0), 0xffd8);
    assert.equal(jpg.readUInt16BE(jpg.length-2), 0xffd9);
}
const sum = names => names.reduce((total, name) => total+size(name), 0);
console.table({
    'index.pck': size('index.pck'),
    'engine.bin': size('engine.bin'),
    'lake.jpg': size('lake.jpg'),
    '3D files including engine, cover, both worklets and page': sum(base),
    '360 viewer (18 extra faces and album.js)': sum([...panorama, 'album.js']),
    'docs total including license': sum(fs.readdirSync(dir).filter(f=>fs.statSync(path.join(dir,f)).isFile()))
});
