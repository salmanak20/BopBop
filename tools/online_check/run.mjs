// Builds a throwaway Flutter web project around this repository and runs
// online/tool/online_check.dart in headless Chrome against the running Firebase emulators.
//   node tools/online_check/run.mjs            end-to-end check
//   node tools/online_check/run.mjs --serve    serve the real app on :8123
// The app itself targets Android. The web build exists only for this check.
import { execFileSync, spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(here, '../..');
const serveApp = process.argv.includes('--serve');
const project = join(repo, 'build', serveApp ? 'online_app' : 'online_check');
const flutter = (args) => execFileSync('flutter', args, { cwd: project, stdio: 'inherit', shell: true });

if (!process.argv.includes('--no-build')) {
  if (!existsSync(join(project, 'web'))) {
    mkdirSync(project, { recursive: true });
    flutter(['create', '--platforms=web', '--project-name=online_check', '--no-pub', '.']);
  }
  writeFileSync(join(project, 'pubspec.yaml'), `name: online_check
publish_to: none
environment:
  sdk: ">=3.10.0 <4.0.0"
dependencies:
  flutter: { sdk: flutter }
  bopbop: { path: ${JSON.stringify(repo.replaceAll('\\', '/'))} }
  bopbop_online: { path: ${JSON.stringify(join(repo, 'online').replaceAll('\\', '/'))} }
  cloud_firestore: any
  firebase_core: any
  shared_preferences: any
flutter:
  uses-material-design: true
`);
  cpSync(join(repo, 'online/pubspec.lock'), join(project, 'pubspec.lock')); // Same SDK versions as the app.
  if (serveApp) writeFileSync(join(project, 'lib/main.dart'), "export 'package:bopbop_online/main.dart';\n");
  else cpSync(join(repo, 'online/tool/online_check.dart'), join(project, 'lib/main.dart'));
  flutter(['build', 'web', '--profile', '--no-tree-shake-icons', '--dart-define=BOPBOP_BACKEND=emulator', '--dart-define=BOPBOP_EMULATOR_HOST=127.0.0.1']);
}

const root = join(project, 'build/web');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png' };
const port = serveApp ? 8123 : 8124;
const server = createServer((request, response) => {
  const path = decodeURIComponent(new URL(request.url, 'http://x').pathname);
  const file = resolve(root, `.${path === '/' ? '/index.html' : path}`);
  if (!file.startsWith(root) || !existsSync(file)) { response.writeHead(404).end(); return; }
  response.writeHead(200, { 'Content-Type': types[extname(file)] ?? 'application/octet-stream', 'Cache-Control': 'no-store' }).end(readFileSync(file));
}).listen(port, '127.0.0.1');
const url = `http://127.0.0.1:${port}/`;

if (serveApp) console.log(`BopBop (emulator backend): ${url}`);
else process.exitCode = await runChecks();

/** Runs the page, then reloads it so only stored state survives, as in a restart. */
async function runChecks() {
  const chrome = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
  const profile = mkdtempSync(join(tmpdir(), 'bopbop-chrome-'));
  const child = spawn(chrome, ['--headless=new', '--disable-gpu', '--no-first-run', '--enable-logging=stderr', `--user-data-dir=${profile}`, '--remote-debugging-port=0', url]);
  let reloads = 0; let failed = 1; let buffer = ''; let devtools;
  const timer = setTimeout(() => { console.log(`Timed out\n${buffer.slice(-2000)}`); child.kill(); }, 110000);
  child.stderr.on('data', async (chunk) => {
    buffer += chunk;
    const lines = buffer.split('\n'); buffer = lines.pop();
    for (const line of lines) {
      devtools ??= /DevTools listening on ws:\/\/([^/]+)/.exec(line)?.[1];
      const text = /CHECK [A-Z]+[^"]*/.exec(line)?.[0].trim();
      if (!text) { if (/Uncaught|Unhandled/.test(line)) console.log(line.slice(0, 400)); continue; }
      if (text.startsWith('CHECK RELOAD') && reloads++ === 0) {
        failed = Number(text.slice('CHECK RELOAD'.length));
        const [page] = (await (await fetch(`http://${devtools}/json`)).json()).filter((t) => t.type === 'page');
        const socket = new WebSocket(page.webSocketDebuggerUrl);
        socket.onopen = () => socket.send(JSON.stringify({ id: 1, method: 'Page.reload' }));
      } else if (text.startsWith('CHECK DONE')) { failed += Number(text.slice('CHECK DONE'.length)); reloads = Infinity; child.kill(); } else console.log(text);
    }
  });
  await new Promise((done) => child.on('close', done));
  clearTimeout(timer);
  server.close();
  rmSync(profile, { recursive: true, force: true, maxRetries: 10, retryDelay: 300 });
  const ok = failed === 0 && reloads === Infinity;
  console.log(ok ? 'All Flutter SDK emulator checks passed' : `FAILED (${failed} failing checks${reloads === Infinity ? '' : ', did not finish'})`);
  return ok ? 0 : 1;
}
