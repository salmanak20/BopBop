// Builds or runs BopBop with online play on Android. The Android project is
// shared: this copies ../android into online/, then passes everything to Flutter.
//   node tools/online_android.mjs build apk --debug --dart-define=BOPBOP_BACKEND=emulator
//   node tools/online_android.mjs run --dart-define=BOPBOP_BACKEND=emulator
import { spawnSync } from 'node:child_process';
import { cpSync, readFileSync, writeFileSync } from 'node:fs';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const args = process.argv.slice(2);
if (!args.length) {
  console.error('Say what Flutter should do, for example: node tools/online_android.mjs build apk --debug --dart-define=BOPBOP_BACKEND=emulator');
  process.exit(1);
}
// Caches and generated files belong to each project. The upload key is for the
// Play Store app only.
const own = new Set(['.gradle', '.kotlin', '.cxx', 'key.properties', 'GeneratedPluginRegistrant.java']);
cpSync(join(repo, 'android'), join(repo, 'online/android'), { recursive: true, filter: (path) => !own.has(basename(path)) });
// The test app is a different app: its own ID and name, so it never replaces the
// Play Store app on a phone, and plain HTTP in debug builds for the emulators.
const change = (file, from, to) => {
  const path = join(repo, 'online/android/app', file);
  const text = readFileSync(path, 'utf8');
  if (text.split(from).length !== 2) throw new Error(`Expected exactly one ${from} in android/app/${file}`);
  writeFileSync(path, text.replace(from, to));
};
change('build.gradle.kts', 'applicationId = "com.salmanak20.bopbop"', 'applicationId = "com.salmanak20.bopbop.online"');
change('src/main/AndroidManifest.xml', 'android:label="BopBop"', 'android:label="BopBop Online Test"');
change('src/debug/AndroidManifest.xml', '</manifest>', '    <application android:usesCleartextTraffic="true"/>\n</manifest>');
const env = Object.fromEntries(Object.entries(process.env).filter(([name]) => !/^BOPBOP_(STORE|KEY)_/.test(name)));
process.exitCode = spawnSync('flutter', args, { cwd: join(repo, 'online'), env, stdio: 'inherit', shell: true }).status ?? 1;
