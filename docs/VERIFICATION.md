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

## 2026-12-06 — end-to-end DSH schedule

- DSH schedule was due at `2026-12-06 00:00:00 +08:00`
  (`wall_ms=1796486400000`).
- Plugin registered the deadline at 23:55:43 (`job registered: a1`).
- alarmd logged `job a1: notified fd 12` at 23:59:59; the plugin logged
  `DUE id=a1` at 00:00:00 and called `requestDrive()`.
- alarmd was restarted at 23:51:48 and came back at 23:52:07; the plugin
  reconnected at 23:52:28. This disconnect/reconnect was the expected
  stop/install/start, not a crash.
- `alarmctl -s /run/alarmd/client.sock list` returned `END` afterwards: the
  one-shot notify job was removed once it fired. This is expected.

The DSH wake bridge is accepted end to end.
