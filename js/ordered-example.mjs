// Start with a fresh, dedicated reader for each local callback queue. Treat returned rows as read-only.
import {applyPatch} from './index.mjs';

export function orderedReader(reader) {
  let next = 0, expected = 0, rows = [];
  function reset() {
    reader.reset();
    rows = applyPatch([], reader.read());
    expected = next; // Supersede every callback already queued.
    return rows;
  }
  function send() {
    const patch = reader.read();
    const seq = next++;
    return () => {
      if (seq < expected) return rows;
      if (seq > expected) return reset();
      rows = applyPatch(rows, patch);
      expected++;
      return rows;
    };
  }
  return {send, reset};
}
