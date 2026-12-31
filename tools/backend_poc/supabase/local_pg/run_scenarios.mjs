// Executes the draft migration on a throwaway local PostgreSQL cluster and runs
// the 12 shared provider scenarios from docs/phases/phase-3/TEST_PLAN.md.
// Evidence category: LOCAL DATABASE INTEGRATION (plain PostgreSQL + shim).
// It does not exercise Supabase Auth, PostgREST, Realtime or a cloud project.
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { mkdtempSync, readdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const bin = process.env.PG_BIN ?? 'C:/Program Files/PostgreSQL/18/bin';
const port = process.env.BOPBOP_PG_PORT ?? '55432';
const exe = (name) => join(bin, process.platform === 'win32' ? `${name}.exe` : name);
const work = mkdtempSync(join(tmpdir(), 'bopbop-pg-'));
const data = join(work, 'data');
const conn = ['-h', '127.0.0.1', '-p', port, '-U', 'postgres', '-d', 'postgres', '-X', '-q', '-A', '-t', '-v', 'ON_ERROR_STOP=1'];

function psql(args, input) {
  return new Promise((resolve) => {
    const child = spawn(exe('psql'), [...conn, ...args], { stdio: ['pipe', 'pipe', 'pipe'] });
    let out = ''; let err = '';
    child.stdout.on('data', (d) => { out += d; });
    child.stderr.on('data', (d) => { err += d; });
    child.on('close', (code) => resolve({ ok: code === 0, out: out.trim(), err: err.trim() }));
    child.stdin.end(input ?? '');
  });
}
const admin = async (sql) => { const r = await psql([], sql); assert.ok(r.ok, r.err); return r.out; };
/** Runs SQL as an API client would: restricted role plus verified JWT subject. */
const as = (uid, sql, { role = 'authenticated', hold = 0 } = {}) => psql([], `
  begin;
  set local role ${role};
  do $$ begin perform set_config('request.jwt.claims', '${uid ? JSON.stringify({ sub: uid }) : ''}', true); end $$;
  ${sql}
  ${hold ? `do $$ begin perform pg_sleep(${hold}); end $$;` : ''}
  commit;`);
const good = async (promise) => { const r = await promise; assert.ok(r.ok, r.err); return r.out; };
const bad = async (promise, pattern) => { const r = await promise; assert.ok(!r.ok, `expected failure, got ${r.out}`); assert.match(r.err, pattern); };
const command = (room, version, key, type, payload = {}) =>
  `select public.apply_room_command('${room}', ${version}, '${key}', '${type}', '${JSON.stringify(payload)}');`;

const results = [];
async function scenario(name, run) {
  try { await run(); results.push([name, true]); console.log(`PASS  ${name}`); }
  catch (error) { results.push([name, false]); console.log(`FAIL  ${name}\n      ${String(error.message).split('\n').slice(0, 4).join('\n      ')}`); }
}

let started = false;
try {
  execFileSync(exe('initdb'), ['-D', data, '-U', 'postgres', '-A', 'trust', '-E', 'UTF8', '--no-locale', '--no-sync'], { stdio: 'ignore' });
  execFileSync(exe('pg_ctl'), ['-D', data, '-w', '-l', join(work, 'pg.log'), '-o', `-p ${port} -c listen_addresses=127.0.0.1 -c fsync=off`, 'start'], { stdio: 'ignore' });
  started = true;
  await admin((await import('node:fs')).readFileSync(join(here, 'shim.sql'), 'utf8'));
  const migrations = join(here, '..', 'migrations');
  for (const file of readdirSync(migrations).sort()) {
    const r = await psql(['-f', join(migrations, file)]);
    assert.ok(r.ok, `${file}: ${r.err}`);
    console.log(`applied ${file}`);
  }
  const [host, player, outsider] = (await admin('insert into auth.users select from generate_series(1,3) returning id;')).split('\n').map((s) => s.trim());
  let room; let joined;

  await scenario('1 distinct identities / unauthenticated caller rejected', async () => {
    assert.notEqual(host, player);
    await bad(as(null, `select public.create_room('Anon', '${randomUUID()}');`), /not_authenticated/);
    await bad(as(null, `select public.create_room('Anon', '${randomUUID()}');`, { role: 'anon' }), /permission denied/);
  });
  await scenario('2 room creation is atomic and idempotent', async () => {
    const key = randomUUID();
    room = JSON.parse(await good(as(host, `select public.create_room('Host', '${key}');`)));
    const again = JSON.parse(await good(as(host, `select public.create_room('Host', '${key}');`)));
    assert.equal(again.room_id, room.room_id);
    assert.equal(await admin(`select count(*) from public.room_members where room_id='${room.room_id}' and role='host';`), '1');
  });
  await scenario('3 room joining adds one unique member', async () => {
    joined = JSON.parse(await good(as(player, `select public.join_room('Player', '${room.code}');`)));
    await good(as(player, `select public.join_room('Player', '${room.code}');`));
    assert.equal(await admin(`select count(*) from public.room_members where room_id='${room.room_id}';`), '2');
  });
  await scenario('4 invalid room code rejected', async () => {
    await bad(as(outsider, "select public.join_room('Out', 'nope');"), /invalid_join_request/);
    await bad(as(outsider, "select public.join_room('Out', 'ZZZZZZ');"), /room_unavailable/);
  });
  await scenario('5 host authorization enforced', async () => {
    await bad(as(player, command(room.room_id, joined.version, randomUUID(), 'selectGame', { gameId: 'wrongos' })), /not_host/);
    const r = JSON.parse(await good(as(host, command(room.room_id, joined.version, randomUUID(), 'selectGame', { gameId: 'wrongos' }))));
    joined.version = r.version;
  });
  await scenario('6 nonmember and direct-write denial', async () => {
    assert.equal(await good(as(outsider, `select count(*) from public.rooms where id='${room.room_id}';`)), '0');
    assert.equal(await good(as(player, `select count(*) from public.rooms where id='${room.room_id}';`)), '1');
    await bad(as(host, `update public.rooms set version = 99 where id='${room.room_id}';`), /permission denied/);
    await bad(as(outsider, command(room.room_id, joined.version, randomUUID(), 'setReady', { ready: true })), /not_member/);
  });
  await scenario('7 duplicate command replays; key reuse rejected', async () => {
    const key = randomUUID();
    const first = JSON.parse(await good(as(player, command(room.room_id, joined.version, key, 'setReady', { ready: true }))));
    const second = JSON.parse(await good(as(player, command(room.room_id, joined.version, key, 'setReady', { ready: true }))));
    assert.deepEqual(second, first);
    await bad(as(player, command(room.room_id, joined.version, key, 'setReady', { ready: false })), /idempotency_key_reused/);
    joined.version = first.version;
  });
  await scenario('8 concurrent same-version commands: exactly one commits', async () => {
    // The first transaction holds its row lock across a sleep, so overlap is real.
    const a = as(host, command(room.room_id, joined.version, randomUUID(), 'setReady', { ready: true }), { hold: 0.8 });
    await new Promise((r) => setTimeout(r, 250));
    const b = as(player, command(room.room_id, joined.version, randomUUID(), 'setReady', { ready: false }));
    const [ra, rb] = await Promise.all([a, b]);
    assert.equal([ra, rb].filter((r) => r.ok).length, 1);
    assert.match(rb.err, /version_conflict/);
    joined.version += 1;
  });
  await scenario('9 stale version has no side effect', async () => {
    const before = await admin('select count(*) from public.command_receipts;');
    await bad(as(host, command(room.room_id, 0, randomUUID(), 'setReady', { ready: true })), /version_conflict/);
    assert.equal(await admin('select count(*) from public.command_receipts;'), before);
  });
  await scenario('10 reconnecting member reads current state; outsider denied', async () => {
    assert.equal(await good(as(player, `select version from public.rooms where id='${room.room_id}';`)), String(joined.version));
    assert.equal(await good(as(player, `select count(*) from public.room_members where room_id='${room.room_id}';`)), '2');
    assert.equal(await good(as(outsider, `select count(*) from public.room_members where room_id='${room.room_id}';`)), '0');
  });
  let report;
  await scenario('11 report persisted with reporter attribution', async () => {
    report = await good(as(player, `select public.submit_report('${room.room_id}', null, 'content-1', 'other');`));
    assert.equal(await good(as(player, 'select count(*) from public.reports;')), '1');
    await bad(as(outsider, `select public.submit_report('${room.room_id}', null, 'content-1', 'other');`), /not_room_member/);
  });
  await scenario('12 report modification and foreign read denied', async () => {
    await bad(as(player, `update public.reports set status='dismissed' where id='${report}';`), /permission denied/);
    await bad(as(player, `delete from public.reports where id='${report}';`), /permission denied/);
    assert.equal(await good(as(host, 'select count(*) from public.reports;')), '0');
    await bad(as(player, 'select * from public.moderation_actions;'), /permission denied/);
  });
  const passed = results.filter(([, ok]) => ok).length;
  console.log(`\nLocal PostgreSQL scenarios: ${passed}/${results.length} passed`);
  if (passed !== results.length) process.exitCode = 1;
} finally {
  if (started) execFileSync(exe('pg_ctl'), ['-D', data, '-m', 'immediate', '-w', 'stop'], { stdio: 'ignore' });
  rmSync(work, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
}
