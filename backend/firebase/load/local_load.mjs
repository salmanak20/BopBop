// Local load check against the running emulators. It measures this computer
// and the emulator, never the cloud: use it to find errors, not capacity.
//   node backend/firebase/load/local_load.mjs [players ...]   default 2 5 10 20
import assert from 'node:assert/strict';
import { freemem } from 'node:os';
import { db, Player } from '../test/client.mjs';

const levels = process.argv.slice(2).map(Number);
const ROOM_SIZE = 8;
const MIN_FREE_MB = 500; // The emulator starts a process per simultaneous call.

async function play(count) {
  const stats = { joins: 0, commands: 0, conflicts: 0, duplicatesSent: 0, duplicatesAbsorbed: 0, recovered: 0, failed: [], ms: [] };
  const timed = async (player, name, data) => {
    const start = performance.now();
    const result = await player.tryCall(name, data);
    stats.ms.push(performance.now() - start);
    return result;
  };
  /** Sends like the app does: refetch and retry when someone else got in first. */
  async function act(player, roomId, type, valueOf = () => null) {
    for (let attempt = 0; attempt < 40; attempt += 1) {
      const room = await player.snapshot(roomId);
      const command = player.command(room, type, valueOf(room));
      const result = await timed(player, 'applyRoomCommand', command);
      if (result.ok) { stats.commands += 1; return command; }
      if (result.reason !== 'version_conflict') { stats.failed.push(`${type}: ${result.reason}`); return null; }
      stats.conflicts += 1;
      await new Promise((done) => setTimeout(done, Math.random() * 60 * (attempt + 1)));
    }
    stats.failed.push(`${type}: never settled`);
    return null;
  }

  const players = await Promise.all(Array.from({ length: count }, () => Player.guest()));
  const groups = [];
  for (let i = 0; i < count; i += ROOM_SIZE) groups.push(players.slice(i, i + ROOM_SIZE));
  if (groups.at(-1).length === 1) groups.at(-1).push(groups[0].pop());
  await Promise.all(groups.map(async (group) => {
    const [host, ...guests] = group;
    const { roomId, code } = await host.create('Host');
    stats.joins += 1;
    await Promise.all(guests.map(async (guest, i) => {
      const joined = await timed(guest, 'joinRoom', { code, alias: `Guest ${i}`, idempotencyKey: crypto.randomUUID() });
      if (joined.ok) stats.joins += 1; else stats.failed.push(`join: ${joined.reason}`);
    }));
    await Promise.all(guests.map((guest) => act(guest, roomId, 'setReady', () => 'true')));
    await act(host, roomId, 'selectGame', () => 'wrongos');
    await act(host, roomId, 'start');
    const answers = await Promise.all(group.map((player, i) => act(player, roomId, 'submitAnswer', () => `answer ${i}`)));
    // Everyone's network "times out": the same command is sent again.
    const before = await host.snapshot(roomId);
    for (const [i, command] of answers.entries()) {
      stats.duplicatesSent += 1;
      const again = await timed(group[i], 'applyRoomCommand', command);
      if (again.ok?.version === before.version) stats.duplicatesAbsorbed += 1;
      if ((await group[i].call('getCommandStatus', { idempotencyKey: command.idempotencyKey })).committed) stats.recovered += 1;
    }
    const { submissions } = (await db.doc(`rooms/${roomId}`).get()).data().game;
    const next = (i) => submissions[group[(i + 1) % group.length].uid].entryId;
    await Promise.all(group.map((player, i) => act(player, roomId, 'castVote', () => next(i))));
    // Consistency: every player sees the same result, equal to a recount.
    const views = await Promise.all(group.map((player) => player.snapshot(roomId)));
    for (const view of views) {
      assert.equal(view.phase, 'roundResult');
      assert.deepEqual(view.scores, views[0].scores);
    }
    assert.ok(Object.values(views[0].scores).every((score) => score === 1), 'one vote each, so one point each');
  }));
  return { ...stats, rooms: groups.length };
}

console.log('| Players | Rooms | Joined | Commands | Conflicts retried | Repeats absorbed | Recovered | Failed | Mean ms | p95 ms | Max ms |');
console.log('|---|---|---|---|---|---|---|---|---|---|---|');
let failed = false;
for (const count of levels.length ? levels : [2, 5, 10, 20]) {
  const free = Math.round(freemem() / 2 ** 20);
  if (free < MIN_FREE_MB) { console.log(`| ${count} | not run: only ${free} MB free |`); continue; }
  const s = await play(count);
  const ms = s.ms.sort((a, b) => a - b);
  const mean = ms.reduce((a, b) => a + b, 0) / ms.length;
  console.log(`| ${count} | ${s.rooms} | ${s.joins}/${count} | ${s.commands} | ${s.conflicts} | ${s.duplicatesAbsorbed}/${s.duplicatesSent} | ${s.recovered}/${s.duplicatesSent} | ${s.failed.length} | ${Math.round(mean)} | ${Math.round(ms[Math.floor(ms.length * 0.95)])} | ${Math.round(ms.at(-1))} |`);
  if (s.failed.length) { failed = true; console.log(s.failed); }
}
process.exit(failed ? 1 : 0);
