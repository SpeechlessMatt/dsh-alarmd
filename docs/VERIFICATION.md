# Verification

## 2026-12-05 — mock alarmd protocol

`node test/plugin.test.mjs` passed:

- connects to a mock Unix socket;
- registers `AT <wall_ms> notify`;
- cancels and re-registers when the next DSH deadline changes;
- calls `requestDrive()` when alarmd sends `DUE`;
- disposes the socket and timers cleanly.

## 2026-12-05 — live alarmd systemd service

Against the running alarmd service (`/run/alarmd/client.sock`):

- registered a `notify` job (`job registered: a1`);
- received `DUE`;
- called `requestDrive()`;
- `systemctl is-active alarmd` remained `active`.

## 2026-12-05 — DSH profile installation

- DSH Web UI installed the bundle as `link:/home/edbinmatt/dsh-alarmd`.
- `~/.dsh/profiles/web/package.json` lists `@local/dsh-alarmd` and its bundle.
- `ss -x` showed an established connection to `/run/alarmd/client.sock`.
- The plugin was active but logged at DSH `info`, which the default DSH logger
  hides; lifecycle logs were switched to `console` so they appear in
  `journalctl --user -u dsh`.

## Pending

- End-to-end test: create a real DSH schedule, let the device suspend, and
  confirm the task fires at the wall-clock deadline and `requestDrive()` runs.
