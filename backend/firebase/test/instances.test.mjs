// EMULATOR: several independent server processes sharing only the database.
// Nothing in memory, such as the per-room queue, can help across them.
import assert from 'node:assert/strict';
import { fork } from 'node:child_process';
import { randomUUID } from 'node:crypto';
import { once } from 'node:events';
import test, { after } from 'node:test';
import { db, service, started, submitAll } from './client.mjs';

const worker = new URL('./instance_worker.mjs', import.meta.url);
async function instance() {
  const child = fork(worker);
  await once(child, 'message');
  return {
    child,
    async run(uid, data) {
      child.send({ uid, data });
      const [reply] = await once(child, 'message');
      return reply;
    },
  };
}
const servers = await Promise.all([instance(), instance(), instance()]);
after(() => servers.forEach(({ child }) => child.kill()));

test('the same version sent to three processes commits exactly once', async () => {
  const { players, room } = await started(3, 'wrongos');
  const replies = await Promise.all(players.map((p, i) => servers[i].run(p.uid, p.command(room, 'submitAnswer', `answer ${i}`))));
  assert.equal(replies.filter((r) => r.ok).length, 1, JSON.stringify(replies));
  assert.ok(replies.filter((r) => !r.ok).every((r) => r.reason === 'version_conflict'));
  assert.equal(Object.keys((await db.doc(`rooms/${room.roomId}`).get()).data().game.submissions).length, 1);
});

test('one retried command handled by three processes runs once', async () => {
  const { players: [host], room } = await started(2, 'wrongos');
  const command = host.command(room, 'submitAnswer', 'only once');
  const replies = await Promise.all(servers.map((server) => server.run(host.uid, command)));
  assert.ok(replies.every((r) => r.ok?.version === room.version + 1), JSON.stringify(replies));
});

test('players voting through different processes are all counted, once', async () => {
  const { players, room } = await started(3, 'wrongos');
  await submitAll(players, room);
  const { submissions } = (await db.doc(`rooms/${room.roomId}`).get()).data().game;
  await Promise.all(players.map(async (player, i) => {
    for (;;) {
      const now = await player.snapshot(room.roomId);
      const reply = await servers[i].run(player.uid, player.command(now, 'castVote', submissions[players[(i + 1) % 3].uid].entryId));
      if (reply.ok) return;
      assert.equal(reply.reason, 'version_conflict');
    }
  }));
  const done = await players[0].snapshot(room.roomId);
  assert.equal(done.phase, 'roundResult');
  assert.deepEqual(Object.values(done.scores), [1, 1, 1]);
});

test('a server dying after its commit loses nothing: another one answers the retry', async () => {
  const { players: [host], room } = await started(2, 'wrongos');
  const command = host.command(room, 'submitAnswer', 'survives');
  const doomed = await instance();
  doomed.child.send({ uid: host.uid, data: command, exitBeforeReply: true });
  await once(doomed.child, 'exit'); // The player never got a response.
  assert.equal((await host.call('getCommandStatus', { idempotencyKey: command.idempotencyKey })).committed, true);
  assert.equal((await servers[0].run(host.uid, command)).ok.version, room.version + 1);
  assert.equal((await host.snapshot(room.roomId)).version, room.version + 1);
});

test('two processes cannot give the same room code to two rooms', async () => {
  const { createRoom } = service('room_service');
  const uids = Array.from({ length: 10 }, () => `racer-${randomUUID()}`);
  const rooms = await Promise.all(uids.map((uid) => createRoom(db, uid, { alias: 'Racer', idempotencyKey: randomUUID() })));
  assert.equal(new Set(rooms.map((r) => r.code)).size, uids.length);
  for (const { code, roomId } of rooms) assert.equal((await db.doc(`roomCodes/${code}`).get()).data().roomId, roomId);
});
