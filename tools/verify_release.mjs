// Inspects a built Play Store bundle, not the source it came from.
//   node tools/verify_release.mjs [path/to/app-release.aab] [--allow-unsigned]
// Exits with 0 only when every check passes. --allow-unsigned accepts a missing
// signature, for trying a build without the owner's key. The debug key always fails.
import { spawnSync } from 'node:child_process';
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { inflateRawSync } from 'node:zlib';

const repo = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const allowUnsigned = args.includes('--allow-unsigned');
const path = resolve(args.find((arg) => !arg.startsWith('--')) ?? join(repo, 'build/app/outputs/bundle/release/app-release.aab'));

let failed = false;
const check = (ok, text) => { console.log(`${ok ? 'PASS' : 'FAIL'}  ${text}`); if (!ok) failed = true; };

// Files in the bundle, from the ZIP central directory.
const zip = readFileSync(path);
const files = new Map();
let at = zip.readUInt32LE(zip.lastIndexOf(Buffer.from('PK\x05\x06')) + 16);
while (zip.readUInt32LE(at) === 0x02014b50) {
  const [method, size, nameLength] = [zip.readUInt16LE(at + 10), zip.readUInt32LE(at + 20), zip.readUInt16LE(at + 28)];
  const local = zip.readUInt32LE(at + 42);
  const start = local + 30 + zip.readUInt16LE(local + 26) + zip.readUInt16LE(local + 28);
  const raw = zip.subarray(start, start + size);
  files.set(zip.toString('utf8', at + 46, at + 46 + nameLength), () => (method ? inflateRawSync(raw) : raw));
  at += 46 + nameLength + zip.readUInt16LE(at + 30) + zip.readUInt16LE(at + 32);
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

console.log(`${path}\n${(zip.length / 1e6).toFixed(1)} MB, built ${statSync(path).mtime.toLocaleString('sv')}\n`);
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

const signed = [...files.keys()].some((name) => /^META-INF\/.*\.(RSA|EC|DSA)$/.test(name));
if (!signed) {
  if (allowUnsigned) console.log('NOTE  not signed: Google Play will refuse this file');
  else check(false, 'not signed: Google Play will refuse this file');
} else {
  const verified = spawnSync('jarsigner', ['-verify', path], { encoding: 'utf8' });
  const certificate = spawnSync('keytool', ['-printcert', '-jarfile', path], { encoding: 'utf8' }).stdout ?? '';
  check(/jar verified/.test(verified.stdout ?? ''), 'signature is intact');
  check(!/CN=Android Debug/.test(certificate) && /SHA256:/.test(certificate), `signed by ${/Owner: (.*)/.exec(certificate)?.[1]?.trim() ?? 'unknown'}`);
  console.log(`      ${/SHA256: .*/.exec(certificate)?.[0] ?? ''}`);
}
console.log(failed ? '\nNOT ready.' : signed ? '\nAll checks passed.' : '\nContents pass, but the bundle is NOT SIGNED and cannot be uploaded.');
process.exitCode = failed ? 1 : 0;
