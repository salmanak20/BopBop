// Builds the release version of the app as an APK for testing on a phone.
//   node tools/qa_apk.mjs [--build-number 2] [--x64]
// It is the same code as the Play Store bundle, signed with this computer's Android
// debug key, so it installs with adb but Google Play refuses it. The build itself
// stays unsigned: the debug key is added here, to a separate copy in build/qa/.
// --build-number makes a newer version, for testing an update over an older one.
// --x64 is for an emulator; phones use the default.
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { copyFileSync, existsSync, mkdirSync, readdirSync, readFileSync } from 'node:fs';
import { homedir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
const x64 = args.includes('--x64');
const numberAt = args.indexOf('--build-number');
const number = numberAt < 0 ? null : args[numberAt + 1];
if (numberAt >= 0 && !/^[1-9]\d*$/.test(number ?? '')) throw new Error('--build-number needs a whole number.');

const env = { ...process.env };
// Never use the upload key here, even if this window still has it.
for (const name of Object.keys(env)) if (name.startsWith('BOPBOP_')) delete env[name];
if (existsSync(join(repo, 'android/key.properties'))) throw new Error('android/key.properties exists, so this build would use the upload key. Move that file away first.');
// Java cannot open its local connection when the user folder contains a space.
if (process.platform === 'win32' && !env.JAVA_TOOL_OPTIONS && homedir().includes(' ') && !repo.includes(' ')) {
  mkdirSync(join(repo, 'build'), { recursive: true });
  env.JAVA_TOOL_OPTIONS = `-Djdk.net.unixdomain.tmpdir=${join(repo, 'build')}`;
}
const run = (command, options, settings = {}) => {
  const result = spawnSync(command, options, { cwd: repo, env, encoding: 'utf8', ...settings });
  if (result.status !== 0) throw new Error(`${command} failed.\n${result.error ?? ''}${result.stdout ?? ''}${result.stderr ?? ''}`);
  return result.stdout ?? '';
};

const properties = readFileSync(join(repo, 'android/local.properties'), 'utf8');
const sdk = /^sdk\.dir=(.*)$/m.exec(properties)?.[1].trim().replace(/\\(.)/g, '$1');
if (!sdk) throw new Error('android/local.properties has no sdk.dir. Run "flutter build apk --debug" once.');
const tools = join(sdk, 'build-tools', readdirSync(join(sdk, 'build-tools')).sort((a, b) => a.localeCompare(b, 'en', { numeric: true })).at(-1));
const key = join(homedir(), '.android/debug.keystore');
if (!existsSync(key)) throw new Error('This computer has no Android debug key yet. Run "flutter build apk --debug" once.');

const flutter = ['build', 'apk', '--release', '--target-platform', x64 ? 'android-x64' : 'android-arm,android-arm64'];
if (number) flutter.push('--build-number', number);
run(`flutter ${flutter.join(' ')}`, [], { stdio: 'inherit', shell: true }); // Windows finds flutter.bat only through a shell.

const badging = run(join(tools, process.platform === 'win32' ? 'aapt2.exe' : 'aapt2'), ['dump', 'badging', join(repo, 'build/app/outputs/flutter-apk/app-release.apk')]);
const [, version, name] = /versionCode='(\d+)' versionName='([^']+)'/.exec(badging);
mkdirSync(join(repo, 'build/qa'), { recursive: true });
const apk = join(repo, `build/qa/bopbop-qa-${name}+${version}${x64 ? '-x64' : ''}.apk`);
copyFileSync(join(repo, 'build/app/outputs/flutter-apk/app-release.apk'), apk);
const signer = (...options) => run('java', ['-jar', join(tools, 'lib/apksigner.jar'), ...options]);
signer('sign', '--ks', key, '--ks-key-alias', 'androiddebugkey', '--ks-pass', 'pass:android', '--v4-signing-enabled', 'false', apk);
const certificate = /certificate DN: (.*)/.exec(signer('verify', '--print-certs', apk))?.[1].trim();

const data = readFileSync(apk);
const permissions = [...badging.matchAll(/^uses-permission: name='([^']+)'/gm)].map((match) => match[1]);
console.log(`
File         ${apk}
Version      ${name} (${version})
Size         ${data.length.toLocaleString('en')} bytes
SHA-256      ${createHash('sha256').update(data).digest('hex')}
Signed by    ${certificate}: for testing only, Google Play refuses it
Permissions  ${permissions.join(', ') || 'none'}`);
if (/application-debuggable/.test(badging) || permissions.some((permission) => !permission.startsWith('com.salmanak20.bopbop.'))) throw new Error('This APK does not match the Play Store version: it can be debugged, or asks for a permission.');
