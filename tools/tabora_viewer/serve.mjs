import { createReadStream } from 'node:fs';
import { stat } from 'node:fs/promises';
import { createServer } from 'node:http';
import { pipeline } from 'node:stream/promises';
import { fileURLToPath } from 'node:url';

const port = Number(process.env.TABORA_VIEWER_PORT ?? 17428);
const sourceMap = process.argv[2] ?? 'F:/prog-godot-cache/rac2_tabora/tabora_level.glb';
const editedMap = localFile('./tabora_level.glb');

function localFile(relativePath) {
  return fileURLToPath(new URL(relativePath, import.meta.url));
}

const files = new Map([
  ['/', ['./index.html', 'text/html; charset=utf-8']],
  ['/viewer.mjs', ['./viewer.mjs', 'text/javascript; charset=utf-8']],
  ['/swamp-tunnel.mjs', ['./swamp-tunnel.mjs', 'text/javascript; charset=utf-8']],
  ['/swamp-layout.mjs', ['./swamp-layout.mjs', 'text/javascript; charset=utf-8']],
  ['/swamp-growth.mjs', ['./swamp-growth.mjs', 'text/javascript; charset=utf-8']],
  ['/swamp-world.mjs', ['./swamp-world.mjs', 'text/javascript; charset=utf-8']],
  ...[
    '/vendor/build/three.module.js',
    '/vendor/examples/jsm/loaders/GLTFLoader.js',
    '/vendor/examples/jsm/controls/OrbitControls.js',
    '/vendor/examples/jsm/utils/BufferGeometryUtils.js',
  ].map(path => [path, [`.${path}`, 'text/javascript; charset=utf-8']]),
]);

async function sendFile(request, response, path, type, fileInfo) {
  const info = fileInfo ?? await stat(path);
  response.writeHead(200, {
    'Content-Type': type,
    'Content-Length': info.size,
    'Cache-Control': 'no-store',
    'Last-Modified': info.mtime.toUTCString(),
    'X-Content-Type-Options': 'nosniff',
  });
  if (request.method === 'HEAD') response.end();
  else await pipeline(createReadStream(path), response);
}

createServer(async (request, response) => {
  try {
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      response.writeHead(405, { Allow: 'GET, HEAD' }).end();
      return;
    }
    const path = request.url.split('?')[0];
    if (path === '/tabora_level.glb') {
      const edited = await stat(editedMap).catch(error => {
        if (error.code !== 'ENOENT') throw error;
        return null;
      });
      await sendFile(request, response, edited ? editedMap : sourceMap, 'model/gltf-binary', edited);
      return;
    }
    const file = files.get(path);
    if (!file) {
      response.writeHead(404).end();
      return;
    }
    await sendFile(request, response, localFile(file[0]), file[1]);
  } catch (error) {
    if (!response.headersSent && !response.destroyed) {
      const missing = error.code === 'ENOENT';
      response.writeHead(missing ? 404 : 500).end(missing ? 'File not found' : 'Could not read file');
    }
  }
}).listen(port, '127.0.0.1', () => {
  console.log(`Tabora viewer is available at http://127.0.0.1:${port}/`);
});
