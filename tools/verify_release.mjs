// Inspects a built Play Store bundle, not the source it came from.
//   node tools/verify_release.mjs [path/to/app-release.aab] [--allow-unsigned] [--certificate SHA-256] [--report file.md]
// Exits with 0 only when every check passes. --allow-unsigned accepts a missing
// signature, for trying a build without the owner's key. The debug key always fails.
// --certificate also requires that this key signed it: the fingerprint keytool shows.
// --report also writes the result to a Markdown file.
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { inflateRawSync } from 'node:zlib';

const repo = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const reportAt = args.indexOf('--report');
const report = reportAt < 0 ? null : args.splice(reportAt, 2)[1];
if (reportAt >= 0 && !report) throw new Error('--report needs a file name.');
const certificateAt = args.indexOf('--certificate');
const expected = certificateAt < 0 ? null : args.splice(certificateAt, 2)[1]?.toUpperCase();
if (certificateAt >= 0 && !/^([0-9A-F]{2}:){31}[0-9A-F]{2}$/.test(expected ?? '')) throw new Error('--certificate needs a SHA-256 fingerprint such as AB:CD:...');
const allowUnsigned = args.includes('--allow-unsigned');
const path = resolve(args.find((arg) => !arg.startsWith('--')) ?? join(repo, 'build/app/outputs/bundle/release/app-release.aab'));

let failed = false;
const lines = [];
const say = (text) => { console.log(text); lines.push(text); };
const check = (ok, text) => { say(`${ok ? 'PASS' : 'FAIL'}  ${text}`); if (!ok) failed = true; };

// A file that cannot be inspected at all stops here, with a reason instead of a crash.
const stop = (reason) => { console.error(`FAIL  ${reason}\n\nNOT ready.`); process.exit(1); };

// Files in the bundle, from the ZIP central directory.
if (!existsSync(path) || !statSync(path).isFile()) stop(`there is no bundle at ${path}`);
const zip = readFileSync(path);
const files = new Map();
const end = zip.lastIndexOf(Buffer.from('PK\x05\x06'));
if (end < 0) stop('not a bundle: the file is not a ZIP archive, or is cut off');
let at = zip.readUInt32LE(end + 16);
let entries = 0;
while (zip.readUInt32LE(at) === 0x02014b50) {
  const [method, size, nameLength] = [zip.readUInt16LE(at + 10), zip.readUInt32LE(at + 20), zip.readUInt16LE(at + 28)];
  const local = zip.readUInt32LE(at + 42);
  const start = local + 30 + zip.readUInt16LE(local + 26) + zip.readUInt16LE(local + 28);
  const raw = zip.subarray(start, start + size);
  files.set(zip.toString('utf8', at + 46, at + 46 + nameLength), () => (method ? inflateRawSync(raw) : raw));
  at += 46 + nameLength + zip.readUInt16LE(at + 30) + zip.readUInt16LE(at + 32);
  entries++;
}
// Nothing before the first file, between the list and its end, or after it, and no name twice.
const whole = zip.readUInt32LE(0) === 0x04034b50 && at === end && end + 22 === zip.length && entries === files.size;
if (!files.has('BundleConfig.pb') || !files.has('base/manifest/AndroidManifest.xml')) {
  stop(files.has('AndroidManifest.xml') ? 'this is an APK. Google Play needs the Android App Bundle (.aab).' : 'not an Android App Bundle');
}

// The manifest, stored as an aapt.pb.XmlNode protocol buffer.
function fields(buffer) {
  const found = [];
  let i = 0;
  const varint = () => { let value = 0n, shift = 0n, byte; do { byte = buffer[i++]; value |= BigInt(byte & 127) << shift; shift += 7n; } while (byte & 128); return Number(value); };
  while (i < buffer.length) {
    const key = varint();
    const type = key & 7;
    if (type === 0) found.push([key >> 3, varint()]);
    else if (type === 2) { const length = varint(); found.push([key >> 3, buffer.subarray(i, i += length)]); }
    else i += type === 1 ? 8 : 4;
  }
  return found;
}
const elements = [];
(function walk(node) {
  for (const [id, element] of fields(node)) {
    if (id !== 1) continue;
    const parts = fields(element);
    elements.push({
      name: String(parts.find(([key]) => key === 3)?.[1]),
      ...Object.fromEntries(parts.filter(([key]) => key === 4).map(([, attribute]) => {
        const values = fields(attribute);
        return [`@${values.find(([key]) => key === 2)[1]}`, String(values.find(([key]) => key === 3)?.[1] ?? '')];
      })),
    });
    for (const [key, child] of parts) if (key === 5) walk(child);
  }
})(files.get('base/manifest/AndroidManifest.xml')());
const one = (name) => elements.find((element) => element.name === name) ?? {};
const version = /^version:\s*(\S+)\+(\d+)/m.exec(readFileSync(join(repo, 'pubspec.yaml'), 'utf8'));

say(`File     ${relative(repo, path).replaceAll('\\', '/')}
Size     ${zip.length.toLocaleString('en')} bytes
Built    ${statSync(path).mtime.toLocaleString('sv')}
SHA-256  ${createHash('sha256').update(zip).digest('hex')}
`);
const newest = (dir) => readdirSync(join(repo, dir), { recursive: true, withFileTypes: true })
  .filter((entry) => entry.isFile() && entry.name !== 'GeneratedPluginRegistrant.java')
  .map((entry) => join(entry.parentPath, entry.name));
const sources = [...newest('lib'), ...newest('assets'), ...newest('android/app/src'),
  ...['pubspec.yaml', 'pubspec.lock', 'android/app/build.gradle.kts'].map((file) => join(repo, file))];
const later = sources.filter((file) => statSync(file).mtimeMs > statSync(path).mtimeMs);
check(!later.length, `newer than every source file${later.length ? `; changed since: ${later.join(', ')}` : ''}`);

const [manifest, sdk, app] = [one('manifest'), one('uses-sdk'), one('application')];
check(manifest['@package'] === 'com.salmanak20.bopbop', `application ID ${manifest['@package']}`);
check(manifest['@versionName'] === version[1] && manifest['@versionCode'] === version[2], `version ${manifest['@versionName']} (${manifest['@versionCode']}) matches pubspec.yaml`);
check(Number(sdk['@targetSdkVersion']) >= 36, `target API ${sdk['@targetSdkVersion']}, minimum API ${sdk['@minSdkVersion']}`);
const permissions = elements.filter(({ name }) => name.startsWith('uses-permission')).map((element) => element['@name']);
// Private to the app: an Android support library adds it.
const own = `${manifest['@package']}.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`;
check(permissions.every((name) => name === own), `permissions: ${permissions.join(', ') || 'none'}`);
check(app['@allowBackup'] === 'false', 'Android backup is off');
check(app['@debuggable'] !== 'true' && app['@usesCleartextTraffic'] !== 'true', 'not debuggable, no plain HTTP');

const banned = /firebase|firestore|supabase|google\/android\/gms|google\.android\.gms|crashlytics|admob|facebook|okhttp/i;
const hits = [...files].filter(([name, read]) => banned.test(name) || banned.test(read().toString('latin1'))).map(([name]) => name);
check(!hits.length, `no online backend, ads or tracking code in ${files.size} files${hits.length ? `; found in ${hits.join(', ')}` : ''}`);

for (const [name, read] of files) {
  if (!/^base\/lib\/.*\.so$/.test(name)) continue;
  const data = read();
  if (name.endsWith('/libapp.so')) {
    // The first text must be there, or the search itself proves nothing.
    check(data.includes('Set up players') && !data.includes('Play online with friends') && !data.includes('OnlineRoomController'), `no online screens in ${name}`);
  }
  if (data[4] !== 2) continue; // The 16 KB rule covers 64-bit libraries.
  const [table, size, count] = [Number(data.readBigUInt64LE(32)), data.readUInt16LE(54), data.readUInt16LE(56)];
  const aligned = Array.from({ length: count }, (_, i) => table + i * size)
    .filter((header) => data.readUInt32LE(header) === 1)
    .every((header) => data.readBigUInt64LE(header + 48) >= 16384n);
  check(aligned, `16 KB pages: ${name}`);
}

// Without these the app cannot start on some phones, signed or not.
const needed = ['base/dex/classes.dex', ...['arm64-v8a', 'armeabi-v7a', 'x86_64'].flatMap((abi) => [`base/lib/${abi}/libapp.so`, `base/lib/${abi}/libflutter.so`])];
const lost = needed.filter((name) => !files.has(name));
check(!lost.length, `app code for all three processor types is inside${lost.length ? `; missing: ${lost.join(', ')}` : ''}`);

const libraries = new Set([...files.keys()].filter((name) => name.endsWith('.so')).map((name) => name.split('/').pop()));
// Flutter, the app itself, and the settings storage of shared_preferences.
const known = new Set(['libflutter.so', 'libapp.so', 'libdatastore_shared_counter.so']);
check([...libraries].every((name) => known.has(name)), `native libraries: ${[...libraries].join(', ')}`);

const pictures = newest('assets').map((file) => relative(repo, file).replaceAll('\\', '/'));
check(pictures.length && pictures.every((file) => files.get(`base/assets/flutter_assets/${file}`)?.().equals(readFileSync(join(repo, file)))),
  `${pictures.length} pictures are the same as in assets/`);
const resources = ['mipmap-anydpi-v26/ic_launcher', 'drawable/ic_launcher_foreground', 'drawable/ic_launcher_monochrome', 'drawable/ic_splash'];
const absent = resources.filter((name) => ![...files.keys()].some((file) => file.startsWith('base/res/') && file.replace(/-v\d+(?=\/)/g, '').endsWith(`/${name.replace('-v26', '')}.xml`)));
check(!absent.length, `launcher icon, themed icon and splash screen are inside${absent.length ? `; missing: ${absent.join(', ')}` : ''}`);

// jarsigner never looks past the end of the ZIP, and an unsigned file has nothing else to show a change.
check(whole, 'nothing was added around the files in the bundle');

const signatures = [...files.keys()].filter((name) => /^META-INF\/[^/]*\.(RSA|EC|DSA)$/.test(name));
const signed = signatures.length > 0;
if (!signed) {
  if (allowUnsigned) say('NOTE  not signed: Google Play will refuse this file');
  else check(false, 'not signed: Google Play will refuse this file');
  if (expected) check(false, 'signed with the expected key');
} else {
  // Bit 16 of the strict exit code: files added after signing. "jar verified" ignores them.
  const verified = spawnSync('jarsigner', ['-verify', '-strict', path], { encoding: 'utf8' });
  const certificate = spawnSync('keytool', ['-printcert', '-jarfile', path], { encoding: 'utf8' }).stdout ?? '';
  check(/jar verified/.test(verified.stdout ?? '') && !(verified.status & 16), 'signature is intact and covers every file');
  // jarsigner only warns when a signed file is gone, and never looks past the end of the ZIP.
  const list = files.get('META-INF/MANIFEST.MF')?.().toString('utf8').replace(/\r?\n /g, '') ?? '';
  const gone = [...list.matchAll(/^Name: (.*?)\r?$/gm)].map((match) => match[1]).filter((name) => !files.has(name));
  check(list && !gone.length, `no signed file was removed${gone.length ? `; missing: ${gone.join(', ')}` : ''}`);
  check(signatures.length === 1, `signed by exactly one key${signatures.length === 1 ? '' : `; found: ${signatures.join(', ')}`}`);
  check(!/CN=Android Debug/.test(certificate) && /SHA256:/.test(certificate), `signed by ${/Owner: (.*)/.exec(certificate)?.[1]?.trim() ?? 'unknown'}`);
  if (expected) check(certificate.toUpperCase().includes(`SHA256: ${expected}`), `signed with the expected key ${expected}`);
  say(`      ${/SHA256: .*/.exec(certificate)?.[0] ?? ''}\n      ${/Valid from: .*/.exec(certificate)?.[0] ?? ''}`);
}
say(failed ? '\nNOT ready.'
  : !signed ? '\nContents pass, but the bundle is NOT SIGNED and cannot be uploaded.'
    : expected ? '\nAll checks passed.'
      : '\nChecks passed, but WHICH KEY signed it was not compared. Run again with --certificate YOUR_SHA_256.');
process.exitCode = failed ? 1 : 0;
if (report) {
  const git = (...command) => spawnSync('git', command, { cwd: repo, encoding: 'utf8' }).stdout.trim();
  writeFileSync(report, `# Release bundle check

Written by \`tools/verify_release.mjs\` on ${new Date().toLocaleString('sv')}. Do not edit: run the command again.

Source: commit \`${git('rev-parse', '--short', 'HEAD')}\`${git('status', '--porcelain') ? ' plus uncommitted changes' : ''}.

\`\`\`powershell
node tools/verify_release.mjs${allowUnsigned ? ' --allow-unsigned' : ''}
\`\`\`

\`\`\`text
${lines.join('\n').trim()}
\`\`\`
`);
}
