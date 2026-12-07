import assert from 'node:assert/strict';

const projectId = 'demo-bopbop';
const authBase = 'http://127.0.0.1:9198/identitytoolkit.googleapis.com/v1';
const firestoreBase = `http://127.0.0.1:8188/v1/projects/${projectId}/databases/(default)/documents`;

async function request(url, { method = 'GET', token, body } = {}) {
  return fetch(url, {
    method,
    headers: {
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(body ? { 'Content-Type': 'application/json' } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
}

async function guest() {
  const response = await request(`${authBase}/accounts:signUp?key=emulator-only`, {
    method: 'POST',
    body: { returnSecureToken: true },
  });
  const text = await response.text();
  assert.equal(response.status, 200, `Firebase Auth emulator guest sign-in failed: ${text}`);
  return JSON.parse(text);
}

const host = await guest();
const outsider = await guest();
assert.ok(host.localId && host.idToken);
assert.ok(outsider.localId && outsider.idToken);
assert.notEqual(host.localId, outsider.localId);

const roomUrl = `${firestoreBase}/rooms/poc-room`;
const room = {
  fields: {
    hostUid: { stringValue: host.localId },
    memberUids: { arrayValue: { values: [{ stringValue: host.localId }] } },
    version: { integerValue: '0' },
    phase: { stringValue: 'lobby' },
    gameId: { nullValue: null },
    status: { stringValue: 'lobby' },
  },
};

const create = await request(roomUrl, { method: 'PATCH', token: host.idToken, body: room });
assert.equal(create.status, 200, `authorized room create failed: ${await create.text()}`);

const memberRead = await request(roomUrl, { token: host.idToken });
assert.equal(memberRead.status, 200, 'room member should read its room');

const outsiderRead = await request(roomUrl, { token: outsider.idToken });
assert.equal(outsiderRead.status, 403, 'nonmember must not read room');

const anonymousRead = await request(roomUrl);
assert.equal(anonymousRead.status, 403, 'unauthenticated caller must not read room');

const outsiderCreate = await request(`${firestoreBase}/rooms/forged-room`, {
  method: 'PATCH',
  token: outsider.idToken,
  body: { fields: { hostUid: { stringValue: host.localId }, memberUids: { arrayValue: { values: [{ stringValue: host.localId }] } }, version: { integerValue: '0' } } },
});
assert.equal(outsiderCreate.status, 403, 'caller cannot forge another host identity');

const hostAdvance = await request(`${roomUrl}?updateMask.fieldPaths=version&updateMask.fieldPaths=phase`, {
  method: 'PATCH', token: host.idToken,
  body: { fields: { version: { integerValue: '1' }, phase: { stringValue: 'answer' } } },
});
assert.equal(hostAdvance.status, 403, 'host client cannot change room phase or version');

for (const field of ['gameId', 'version']) {
  const attempt = await request(`${roomUrl}?updateMask.fieldPaths=${field}`, {
    method: 'PATCH', token: host.idToken,
    body: { fields: { [field]: field === 'version' ? { integerValue: '1' } : { stringValue: 'wrongos' } } },
  });
  assert.equal(attempt.status, 403, `host client cannot change ${field}`);
}

const scoreAttempt = await request(`${roomUrl}/scores/${host.localId}`, {
  method: 'PATCH', token: host.idToken,
  body: { fields: { points: { integerValue: '999' } } },
});
assert.equal(scoreAttempt.status, 403, 'client cannot create or award scores');

const outsiderUpdate = await request(`${roomUrl}?updateMask.fieldPaths=version`, {
  method: 'PATCH', token: outsider.idToken,
  body: { fields: { version: { integerValue: '2' } } },
});
assert.equal(outsiderUpdate.status, 403, 'nonmember cannot mutate room state');

console.log('Firebase Auth/Firestore emulator checks passed: guest identity, host room creation, member read, outsider/anonymous denial, forged host denial, direct phase/game/version and score writes denied, outsider update denied.');
