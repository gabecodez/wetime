import {spawn} from 'node:child_process';
import {createServer} from 'node:http';
import {mkdir, mkdtemp, readFile, rm, writeFile} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import {dirname, extname, join, resolve, sep} from 'node:path';
import {setTimeout as sleep} from 'node:timers/promises';
import {fileURLToPath} from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const build = resolve(root, 'build/web');
const output = join(root, 'play-store');
const chrome = process.env.CHROME_PATH || (process.platform === 'win32'
  ? 'C:/Program Files (x86)/Google/Chrome/Application/chrome.exe'
  : 'google-chrome');
const contentTypes = {
  '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json',
  '.png': 'image/png', '.wasm': 'application/wasm', '.ttf': 'font/ttf',
};

await readFile(join(build, 'index.html'));
await mkdir(output, {recursive: true});
const server = createServer(async (req, res) => {
  try {
    const pathname = new URL(req.url, 'http://localhost').pathname;
    const file = resolve(build, '.' + (pathname === '/' ? '/index.html' : pathname));
    if (!file.startsWith(build + sep)) {
      res.writeHead(403).end();
      return;
    }
    const bytes = await readFile(file);
    res.writeHead(200, {'Content-Type': contentTypes[extname(file)] || 'application/octet-stream'});
    res.end(bytes);
  } catch {
    res.writeHead(404).end();
  }
});
await new Promise((ready) => server.listen(0, '127.0.0.1', ready));
const tempBase = resolve(tmpdir());
const profile = await mkdtemp(join(tempBase, 'wetime-capture-'));
const browser = spawn(chrome, [
  '--headless=new', '--disable-background-networking', '--no-first-run',
  '--remote-debugging-port=0', `--user-data-dir=${profile}`, 'about:blank',
], {windowsHide: true, stdio: 'ignore'});
let socket;
let spawnError;
browser.on('error', (error) => { spawnError = error; });

async function debugPort() {
  for (let i = 0; i < 60; i++) {
    if (spawnError) throw spawnError;
    try {
      return (await readFile(join(profile, 'DevToolsActivePort'), 'utf8')).split('\n')[0];
    } catch (error) {
      if (error.code !== 'ENOENT') throw error;
    }
    await sleep(250);
  }
  throw new Error('Chrome DevTools did not start');
}

try {
  const pages = await (await fetch(`http://127.0.0.1:${await debugPort()}/json/list`)).json();
  socket = new WebSocket(pages.find((page) => page.type === 'page').webSocketDebuggerUrl);
  await new Promise((done, fail) => {
    socket.addEventListener('open', done, {once: true});
    socket.addEventListener('error', fail, {once: true});
  });
  const pending = new Map();
  let sequence = 0;
  socket.addEventListener('message', ({data}) => {
    const message = JSON.parse(data);
    const reply = pending.get(message.id);
    if (!reply) return;
    pending.delete(message.id);
    if (message.error) reply.reject(new Error(message.error.message));
    else reply.resolve(message.result);
  });
  function send(method, params = {}) {
    return new Promise((resolve, reject) => {
      const id = ++sequence;
      pending.set(id, {resolve, reject});
      socket.send(JSON.stringify({id, method, params}));
    });
  }
  async function press(x, y) {
    await send('Input.dispatchMouseEvent', {type: 'mousePressed', x, y, button: 'left', clickCount: 1});
    await send('Input.dispatchMouseEvent', {type: 'mouseReleased', x, y, button: 'left', clickCount: 1});
    await sleep(550);
  }
  async function capture(filename) {
    const {data} = await send('Page.captureScreenshot', {format: 'png', fromSurface: true});
    await writeFile(join(output, filename + '.png'), Buffer.from(data, 'base64'));
    console.log(filename);
  }

  await send('Emulation.setDeviceMetricsOverride', {
    width: 396, height: 704, deviceScaleFactor: 3, mobile: true,
  });
  await send('Emulation.setTouchEmulationEnabled', {enabled: true});
  await send('Page.navigate', {url: `http://127.0.0.1:${server.address().port}/`});
  await sleep(9000);
  await capture('phone-01-today');
  await press(170, 330);
  await sleep(2000); // Let the activity emoji font load before capturing the picker.
  await press(209, 476);
  await capture('phone-02-share');
  await press(300, 660);
  await send('Input.dispatchMouseEvent', {type: 'mouseMoved', x: 190, y: 490});
  await sleep(4500);
  await capture('phone-03-active');
  await press(295, 668);
  await send('Input.dispatchMouseEvent', {type: 'mouseMoved', x: 190, y: 490});
  await capture('phone-04-friends');
} finally {
  socket?.close();
  browser.kill();
  server.close();
  if (dirname(profile) === tempBase) {
    await rm(profile, {recursive: true, force: true, maxRetries: 3, retryDelay: 150}).catch(() => {});
  }
}
