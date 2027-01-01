// Tests for verify_release.mjs, on changed copies of a bundle that was really built.
//   flutter build appbundle --release
//   node --test tools/verify_release.test.mjs
// Needs Java's keytool and jarsigner. Signing is tried with throwaway keys that are
// made in a temporary folder and deleted again. They are never a production key, and
// no copy is written inside the project.
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { randomBytes } from 'node:crypto';
import { copyFileSync, existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { after, before, describe, test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { crc32, deflateRawSync, inflateRawSync } from 'node:zlib';

const repo = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const built = join(repo, 'build/app/outputs/bundle/release/app-release.aab');

// A minimal ZIP reader and writer, to make changed copies.
function read(path) {
  const zip = readFileSync(path);
  const files = new Map();
  const end = zip.lastIndexOf(Buffer.from('PK\x05\x06'));
  for (let at = zip.readUInt32LE(end + 16); zip.readUInt32LE(at) === 0x02014b50;) {
    const [method, size, nameLength] = [zip.readUInt16LE(at + 10), zip.readUInt32LE(at + 20), zip.readUInt16LE(at + 28)];
    const local = zip.readUInt32LE(at + 42);
    const start = local + 30 + zip.readUInt16LE(local + 26) + zip.readUInt16LE(local + 28);
    const raw = zip.subarray(start, start + size);
    files.set(zip.toString('utf8', at + 46, at + 46 + nameLength), method ? inflateRawSync(raw) : raw);
    at += 46 + nameLength + zip.readUInt16LE(at + 30) + zip.readUInt16LE(at + 32);
  }
  return files;
}
function write(path, files) {
  const parts = [];
  const list = [];
  let offset = 0;
  for (const [name, data] of files) {
    const [title, packed] = [Buffer.from(name), deflateRawSync(data, { level: 1 })];
    const shared = Buffer.alloc(26); // Version, flags, method, time, CRC, sizes, name length.
    shared.writeUInt16LE(20, 0);
    shared.writeUInt16LE(8, 4);
    shared.writeUInt32LE(crc32(data), 10);
    shared.writeUInt32LE(packed.length, 14);
    shared.writeUInt32LE(data.length, 18);
    shared.writeUInt16LE(title.length, 22);
    const local = Buffer.concat([Buffer.from('PK\x03\x04'), shared, title, packed]);
    const entry = Buffer.alloc(46);
    entry.write('PK\x01\x02', 0, 'latin1');
    entry.writeUInt16LE(20, 4);
    shared.copy(entry, 6);
    entry.writeUInt32LE(offset, 42);
    parts.push(local);
    list.push(entry, title);
    offset += local.length;
  }
  const directory = Buffer.concat(list);
  const end = Buffer.alloc(22);
  end.write('PK\x05\x06', 0, 'latin1');
  end.writeUInt16LE(files.size, 8);
  end.writeUInt16LE(files.size, 10);
  end.writeUInt32LE(directory.length, 12);
  end.writeUInt32LE(offset, 16);
  writeFileSync(path, Buffer.concat([...parts, directory, end]));
}

describe('verify_release.mjs', { skip: existsSync(built) ? false : 'build the release bundle first' }, () => {
  let folder, original, unsigned, signed, upload, other, debug;
  const password = randomBytes(18).toString('hex');
  const env = { ...process.env, TEST_KEY_PASSWORD: password };

  const tool = (command, args) => {
    const result = spawnSync(command, args, { env, encoding: 'utf8' });
    assert.equal(result.status, 0, `${command} failed: ${result.stdout}${result.stderr}`);
    return result.stdout;
  };
  const key = (name, subject = `CN=Throwaway ${name}`) => {
    const file = join(folder, `${name}.p12`);
    const common = ['-keystore', file, '-alias', name, '-storepass:env', 'TEST_KEY_PASSWORD'];
    tool('keytool', ['-genkeypair', '-storetype', 'PKCS12', '-keyalg', 'RSA', '-keysize', '2048', '-validity', '10000', '-dname', subject, ...common]);
    return { name, file, sha256: /([0-9A-F]{2}:){31}[0-9A-F]{2}/.exec(tool('keytool', ['-list', ...common]))[0] };
  };
  const sign = ({ name, file }, path) =>
    tool('jarsigner', ['-keystore', file, '-storepass:env', 'TEST_KEY_PASSWORD', path, name]);
  const verify = (path, ...options) => {
    const result = spawnSync(process.execPath, [join(repo, 'tools/verify_release.mjs'), path, ...options], { encoding: 'utf8' });
    return { status: result.status, text: `${result.stdout}${result.stderr}` };
  };
  /** A copy of [from], with its files changed by [change]. */
  const changed = (name, from, change) => {
    const files = read(from);
    change(files);
    const path = join(folder, `${name}.aab`);
    write(path, files);
    return path;
  };
  const edit = (files, name, change) => {
    assert.ok(files.has(name), `${name} is not in the bundle`);
    files.set(name, change(files.get(name)));
  };
  // Same length, so the manifest's structure stays valid.
  const replaceText = (from, to) => (data) => {
    assert.equal(from.length, to.length);
    const text = data.toString('latin1');
    assert.ok(text.includes(from), `${from} not found`);
    return Buffer.from(text.replaceAll(from, to), 'latin1');
  };
  const refused = (result, reason) => {
    assert.match(result.text, reason);
    assert.notEqual(result.status, 0, result.text);
    assert.match(result.text, /NOT ready\./);
    assert.doesNotMatch(result.text, /\n {4}at |TypeError|All checks passed/, 'should fail with a reason, not crash or pass');
  };

  before(() => {
    folder = mkdtempSync(join(tmpdir(), 'bopbop-verify-'));
    original = read(built);
    // Start from an unsigned copy, also when the built bundle carries the owner's signature.
    unsigned = changed('unsigned', built, (files) => {
      for (const name of [...files.keys()]) if (name.startsWith('META-INF/') && /\.(MF|SF|RSA|EC|DSA)$/.test(name)) files.delete(name);
    });
    [upload, other, debug] = [key('upload'), key('other'), key('lookalike', 'CN=Android Debug')];
    signed = join(folder, 'signed.aab');
    copyFileSync(unsigned, signed);
    sign(upload, signed);
  });
  after(() => rmSync(folder, { recursive: true, force: true }));

  test('the bundle contains files to test with', () => assert.ok(original.size > 100));

  test('accepts an untouched bundle signed with the expected key', () => {
    const result = verify(signed, '--certificate', upload.sha256);
    assert.equal(result.status, 0, result.text);
    assert.match(result.text, /All checks passed\./);
  });

  test('does not call a bundle checked when the key was not compared', () => {
    const result = verify(signed);
    assert.equal(result.status, 0, result.text);
    assert.match(result.text, /WHICH KEY signed it was not compared/);
    assert.doesNotMatch(result.text, /All checks passed/);
  });

  test('refuses an unsigned bundle', () => refused(verify(unsigned), /FAIL {2}not signed/));

  test('--allow-unsigned still says that the file cannot be uploaded', () => {
    const result = verify(unsigned, '--allow-unsigned');
    assert.equal(result.status, 0, result.text);
    assert.match(result.text, /NOT SIGNED and cannot be uploaded/);
    assert.doesNotMatch(result.text, /All checks passed/);
  });

  test('refuses a missing file', () => refused(verify(join(folder, 'none.aab')), /there is no bundle at/));

  test('refuses a file that is not a ZIP archive', () => {
    const path = join(folder, 'text.aab');
    writeFileSync(path, 'This is not a bundle.'.repeat(100));
    refused(verify(path, '--allow-unsigned'), /not a ZIP archive/);
  });

  test('refuses a bundle that is cut off', () => {
    const path = join(folder, 'cut.aab');
    writeFileSync(path, readFileSync(signed).subarray(0, 1_000_000));
    refused(verify(path), /not a ZIP archive, or is cut off/);
  });

  test('refuses an APK', () => {
    const path = join(folder, 'app.apk');
    write(path, new Map([['AndroidManifest.xml', Buffer.from('x')], ['classes.dex', Buffer.from('x')]]));
    refused(verify(path, '--allow-unsigned'), /this is an APK/);
  });

  test('refuses another ZIP archive', () => {
    const path = join(folder, 'other.zip');
    write(path, new Map([['readme.txt', Buffer.from('x')]]));
    refused(verify(path, '--allow-unsigned'), /not an Android App Bundle/);
  });

  const manifest = 'base/manifest/AndroidManifest.xml';
  test('refuses another application ID', () => {
    const path = changed('id', unsigned, (files) => edit(files, manifest, replaceText('com.salmanak20.bopbop', 'com.salmanak20.bopbox')));
    refused(verify(path, '--allow-unsigned'), /FAIL {2}application ID/);
  });

  test('refuses another version name', () => {
    const path = changed('version', unsigned, (files) => edit(files, manifest, replaceText('0.1.0', '0.1.9')));
    refused(verify(path, '--allow-unsigned'), /FAIL {2}version 0\.1\.9/);
  });

  for (const name of ['base/dex/classes.dex', 'base/lib/arm64-v8a/libapp.so', 'base/lib/armeabi-v7a/libflutter.so']) {
    test(`refuses an unsigned bundle without ${name}`, () => {
      const path = changed('part', unsigned, (files) => assert.ok(files.delete(name)));
      refused(verify(path, '--allow-unsigned'), /FAIL {2}app code for all three/);
    });
  }

  test('refuses a changed picture', () => {
    const picture = 'base/assets/flutter_assets/assets/branding/bop.png';
    const path = changed('picture', unsigned, (files) => edit(files, picture, (data) => Buffer.concat([data, Buffer.from('x')])));
    refused(verify(path, '--allow-unsigned'), /FAIL {2}\d+ pictures are the same/);
  });

  for (const [label, source, option] of [['a signed', () => signed, []], ['an unsigned', () => unsigned, ['--allow-unsigned']]]) {
    test(`refuses bytes added after the end of ${label} bundle`, () => {
      const path = join(folder, 'trailing.aab');
      writeFileSync(path, Buffer.concat([readFileSync(source()), Buffer.from('extra')]));
      refused(verify(path, ...option), /FAIL {2}nothing was added around/);
    });
  }

  test('accepts a signed bundle packed again with every file the same', () => {
    const result = verify(changed('repacked', signed, () => {}), '--certificate', upload.sha256);
    assert.equal(result.status, 0, result.text);
  });

  test('refuses a file changed after signing', () => {
    const path = changed('modified', signed, (files) => edit(files, 'base/dex/classes.dex', (data) => Buffer.concat([data, Buffer.from('x')])));
    refused(verify(path, '--certificate', upload.sha256), /FAIL {2}signature is intact/);
  });

  test('refuses a file removed after signing', () => {
    const name = [...original.keys()].find((file) => file.startsWith('base/res/') && file.endsWith('.png'));
    const path = changed('removed', signed, (files) => assert.ok(files.delete(name)));
    refused(verify(path, '--certificate', upload.sha256), /FAIL {2}no signed file was removed/);
  });

  for (const name of ['base/assets/added.txt', 'META-INF/added.txt']) {
    test(`refuses ${name} added after signing`, () => {
      const path = changed('added', signed, (files) => files.set(name, Buffer.from('x')));
      refused(verify(path, '--certificate', upload.sha256), /FAIL {2}signature is intact/);
    });
  }

  test('refuses another key than the expected one', () => {
    const path = join(folder, 'wrong-key.aab');
    copyFileSync(unsigned, path);
    sign(other, path);
    refused(verify(path, '--certificate', upload.sha256), /FAIL {2}signed with the expected key/);
  });

  test('refuses a second signature, even beside the expected one', () => {
    const path = join(folder, 'two-keys.aab');
    copyFileSync(signed, path);
    sign(other, path);
    refused(verify(path, '--certificate', upload.sha256), /FAIL {2}signed by exactly one key/);
  });

  test('refuses a key with the debug key\'s name', () => {
    const path = join(folder, 'debug-key.aab');
    copyFileSync(unsigned, path);
    sign(debug, path);
    refused(verify(path), /FAIL {2}signed by CN=Android Debug/);
  });

  test('refuses a fingerprint that is not SHA-256', () => {
    const result = verify(signed, '--certificate', 'AB:CD');
    assert.notEqual(result.status, 0);
    assert.match(result.text, /needs a SHA-256 fingerprint/);
  });
});
