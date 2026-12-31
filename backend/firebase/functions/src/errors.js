const { HttpsError } = require('firebase-functions/v2/https');

/**
 * Stops a command with a stable machine-readable reason. Clients branch on
 * `details.reason`; never put player content or identifiers in it.
 */
function fail(code, reason, details = {}) {
  throw new HttpsError(code, reason, { reason, ...details });
}

module.exports = { fail };
