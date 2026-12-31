/**
 * Callable entry points. Identity always comes from the verified token in
 * `request.auth`; no handler reads a caller ID, role or score from the payload.
 */
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { logger } = require('firebase-functions/v2');
const { fail } = require('./src/errors');
const roomService = require('./src/room_service');
const safety = require('./src/safety_service');
const accounts = require('./src/account_service');
const { floodGuard } = require('./src/flood_guard');

initializeApp();
const db = getFirestore();
const emulated = process.env.FUNCTIONS_EMULATOR === 'true';
// Outside the emulator every call must carry an App Check attestation.
const options = { enforceAppCheck: !emulated, maxInstances: 20 };

const waitFor = floodGuard();

const command = (handler) => onCall(options, async (request) => {
  if (!request.auth?.uid) fail('unauthenticated', 'authentication_required');
  const retryAfterMs = waitFor(request.auth.uid);
  if (retryAfterMs) fail('resource-exhausted', 'rate_limited', { retryAfterMs });
  const { data } = request;
  if (!data || typeof data !== 'object' || Array.isArray(data)) fail('invalid-argument', 'invalid_payload');
  try {
    return await handler(request.auth, data);
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    // Log what broke, never the payload: it can contain player text.
    logger.error('command_failed', { name: error?.name, code: error?.code, stack: error?.stack });
    throw new HttpsError('internal', 'internal', { reason: 'internal' });
  }
});
/** For calls that start something new: the account must still exist. */
const entry = (handler) => command(async (auth, data) => {
  await accounts.requireLiveAccount(getAuth(), auth.uid);
  return handler(auth, data);
});
const moderator = (handler) => command((auth, data) => handler(safety.requireModerator(auth, { requireMfa: !emulated }), data));

exports.createRoom = entry((auth, data) => roomService.createRoom(db, auth.uid, data));
exports.joinRoom = entry((auth, data) => roomService.joinRoom(db, auth.uid, data));
exports.applyRoomCommand = command((auth, data) => roomService.applyRoomCommand(db, auth.uid, data));
exports.getRoomSnapshot = command((auth, data) => roomService.getRoomSnapshot(db, auth.uid, data));
exports.getCommandStatus = command((auth, data) => roomService.getCommandStatus(db, auth.uid, data));
exports.submitReport = command((auth, data) => safety.submitReport(db, auth.uid, data));
exports.blockPlayer = command((auth, data) => safety.blockPlayer(db, auth.uid, data));
exports.unblockPlayer = command((auth, data) => safety.unblockPlayer(db, auth.uid, data));
exports.listReports = moderator((uid, data) => safety.listReports(db, data));
exports.moderateReport = moderator((uid, data) => safety.moderateReport(db, uid, data));
exports.deleteAccount = command((auth) => accounts.deleteAccount(db, getAuth(), auth));
exports.purgeExpiredData = onSchedule({ schedule: 'every 60 minutes', timeoutSeconds: 540 }, () => accounts.purgeExpired(db));
