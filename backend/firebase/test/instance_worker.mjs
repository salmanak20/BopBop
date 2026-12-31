// One extra server process for instances.test.mjs. The caller's identity is
// passed in directly, so this must never be used outside the emulator tests.
import { db, service } from './client.mjs';

const { applyRoomCommand } = service('room_service');
process.on('message', async ({ uid, data, exitBeforeReply }) => {
  try {
    const ok = await applyRoomCommand(db, uid, data);
    if (exitBeforeReply) process.exit(1);
    process.send({ ok });
  } catch (error) {
    process.send({ reason: error.details?.reason ?? String(error) });
  }
});
process.send('ready');
