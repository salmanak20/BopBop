// Shared helpers for the EMULATOR suites: they talk to the local Auth,
// Firestore and Functions emulators over HTTP, exactly as an untrusted client.
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { createRequire } from 'node:module';

export const project = 'demo-bopbop';
const authBase = 'http://127.0.0.1:9198/identitytoolkit.googleapis.com/v1/accounts';
const functionsBase = `http://127.0.0.1:5001/${project}/us-central1`;
const documents = `http://127.0.0.1:8188/v1/projects/${project}/databases/(default)/documents`;

// Admin access is only for test setup and for inspecting stored state.
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8188';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9198';
process.env.METADATA_SERVER_DETECTION = 'none'; // No cloud metadata lookup locally.
const require = createRequire(new URL('../functions/package.json', import.meta.url));
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const app = initializeApp({ projectId: project });
export const db = getFirestore(app);
export const adminAuth = getAuth(app);
export const service = (name) => require(`./src/${name}`);

async function post(url, body, token) {
  const response = await fetch(url, { method: 'POST', headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) }, body: JSON.stringify(body) });
  return { status: response.status, body: await response.json() };
}
export async function authCall(action, body) {
  const result = await post(`${authBase}:${action}?key=emulator-only`, { returnSecureToken: true, ...body });
  assert.equal(result.status, 200, JSON.stringify(result.body));
  return result.body;
}

export class Player {
  constructor({ localId, idToken, refreshToken }) { Object.assign(this, { uid: localId, token: idToken, refreshToken }); }
  static async guest() { return new Player(await authCall('signUp', {})); }
  /** Exchanges the refresh token, picking up claims set since sign-in. */
  async refresh() {
    const response = await fetch('http://127.0.0.1:9198/securetoken.googleapis.com/v1/token?key=emulator-only', {
      method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ grant_type: 'refresh_token', refresh_token: this.refreshToken }),
    });
    assert.equal(response.status, 200);
    this.token = (await response.json()).id_token;
  }
  /** Returns the callable's raw outcome: { ok } or { reason, code, details }. */
  async tryCall(name, data = {}) {
    const { body } = await post(`${functionsBase}/${name}`, { data }, this.token);
    if (body.error) return { code: body.error.status, reason: body.error.details?.reason ?? body.error.message, details: body.error.details };
    return { ok: body.result };
  }
  async call(name, data) {
    const result = await this.tryCall(name, data);
    assert.ok(result.ok, `${name} failed: ${JSON.stringify(result)}`);
    return result.ok;
  }
  async refused(name, data, reason) {
    const result = await this.tryCall(name, data);
    assert.equal(result.reason, reason, `${name}: ${JSON.stringify(result)}`);
    return result;
  }
  create(alias = 'Host', idempotencyKey = randomUUID()) { return this.call('createRoom', { alias, idempotencyKey }); }
  join(code, alias, idempotencyKey = randomUUID()) { return this.call('joinRoom', { code, alias, idempotencyKey }); }
  command(room, type, value = null, idempotencyKey = randomUUID()) {
    return { roomId: room.roomId, expectedVersion: room.version, type, value, idempotencyKey };
  }
  run(room, type, value) { return this.call('applyRoomCommand', this.command(room, type, value)); }
  refuse(room, type, value, reason) { return this.refused('applyRoomCommand', this.command(room, type, value), reason); }
  snapshot(roomId) { return this.call('getRoomSnapshot', { roomId }); }
  /** The heartbeat a real client sends: its own record, with server time. */
  async beat(roomId) {
    const name = `projects/${project}/databases/(default)/documents/roomViews/${roomId}/presence/${this.uid}`;
    const { status } = await post(`${documents}:commit`, { writes: [{ update: { name, fields: {} }, updateTransforms: [{ fieldPath: 'lastSeen', setToServerValue: 'REQUEST_TIME' }] }] }, this.token);
    return status;
  }
  /** Direct database access, bypassing the service: must obey the rules. */
  async database(path, { method = 'GET', fields } = {}) {
    const response = await fetch(`${documents}/${path}`, { method, headers: { 'Content-Type': 'application/json', ...(this.token ? { Authorization: `Bearer ${this.token}` } : {}) }, ...(fields ? { body: JSON.stringify({ fields }) } : {}) });
    return response.status;
  }
}
export const anonymousCaller = () => new Player({ localId: null, idToken: null });

/** Creates a ready lobby with `count` players; players[0] is the host. */
export async function lobby(count, gameId) {
  const players = await Promise.all(Array.from({ length: count }, () => Player.guest()));
  let room = await players[0].create('Host');
  for (let i = 1; i < count; i += 1) {
    await players[i].join(room.code, `Player ${i}`);
    room = await players[i].run(await players[i].snapshot(room.roomId), 'setReady', 'true');
  }
  if (gameId) room = await players[0].run(room, 'selectGame', gameId);
  return { players, room };
}
export async function started(count, gameId) {
  const { players, room } = await lobby(count, gameId);
  return { players, room: await players[0].run(room, 'start') };
}
export async function submitAll(players, room) {
  let current = room;
  for (const [i, player] of players.entries()) current = await player.run(current, 'submitAnswer', `answer ${i}`);
  return current;
}
export const entryOf = async (player, roomId) => (await player.snapshot(roomId)).viewerEntryId;
/** votes[i] is the index of the player whose entry players[i] votes for. */
export async function voteAll(players, room, votes) {
  const entries = await Promise.all(players.map((p) => entryOf(p, room.roomId)));
  let current = room;
  for (const [i, target] of votes.entries()) current = await players[i].run(current, 'castVote', entries[target]);
  return { room: current, entries };
}
