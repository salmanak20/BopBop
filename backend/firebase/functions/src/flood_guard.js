/**
 * Stops one identity from flooding this server instance, counting every call,
 * including refused ones. A cost guard only: each instance counts separately.
 * Exact limits live in the database, and correctness never depends on this.
 */
const WINDOW_MS = 60 * 1000;
const MAX_CALLS = 300;
const MAX_TRACKED = 10000;

function floodGuard({ max = MAX_CALLS, windowMs = WINDOW_MS } = {}) {
  let counts = new Map();
  let until = 0;
  /** Milliseconds to wait, or 0 when the call may go ahead. */
  return (uid, now = Date.now()) => {
    if (now >= until || counts.size >= MAX_TRACKED) { counts = new Map(); until = now + windowMs; }
    const count = (counts.get(uid) ?? 0) + 1;
    counts.set(uid, count);
    return count > max ? until - now : 0;
  };
}

module.exports = { floodGuard };
