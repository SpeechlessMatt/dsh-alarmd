# dsh-alarmd

**English** | [简体中文](README.zh-CN.md)

A DSH Host plugin that bridges `dsh-schedule` to
[`alarmd`](https://github.com/SpeechlessMatt/alarmd). It lets a DSH scheduled
task fire at its wall-clock time even when the Android container is suspended.

## Why this exists

DSH schedules run on timers inside the DSH process. When the device suspends,
those timers stop; the task may run much later, or only after the device
happens to wake. DSH has no native wake source of its own.

`alarmd` owns the kernel alarm timer and the wake lock. This plugin is the DSH
adapter:

1. computes the next wall-clock deadline from DSH's active scheduled tasks;
2. registers it on alarmd's **client socket** as `AT <wall_ms> notify`;
3. on `DUE`, calls `ctx.schedule.runtime.requestDrive()` and re-registers.

It never registers `exec` or `signal`; the client socket does not allow them.

`alarmd` and `dsh-alarmd` are separate projects, versioned and released
independently. This plugin is optional; it is one client of alarmd, not part of
alarmd itself.

## Requirements

- `alarmd` installed and running as a system service (`systemctl is-active alarmd`);
- DSH and alarmd in the same container, so `/run/alarmd/client.sock` is reachable;
- DSH running as uid 1000, matching `client_gid = 1000` in
  `/usr/local/etc/alarmd.conf`.

Tested against DSH `0.2.2-rc.5` and alarmd `0.1.x` (0.1.0/0.1.1).

## Install

Install `alarmd` first, then add this plugin from the DSH Web UI:

1. Open **Plugins → Add plugin**.
2. Enter the Git URL:
   ```text
   https://github.com/SpeechlessMatt/dsh-alarmd
   ```
3. Install and restart the DSH user service if the UI asks:
   ```sh
   systemctl --user restart dsh
   ```

If an older local-link install is still present, uninstall it first; otherwise
DSH may report the package as already installed.

For development, `Plugins → Add plugin` also accepts a local checkout
directory.

## Configuration

`cordis.patch.yml` inserts one row:

```yaml
- insert:
    - id: dsh-alarmd
      name: '@local/dsh-alarmd'
      config:
        socket: /run/alarmd/client.sock
        pollMs: 5000
```

Optional config keys: `socket`, `pollMs`, `reconnectMinMs`, `reconnectMaxMs`.

## Release

A `v*` tag triggers [.github/workflows/release.yml](.github/workflows/release.yml),
which runs the Node checks and attaches `dsh-alarmd-<version>.tar.gz` plus its
`.sha256` to the GitHub Release.

Local: `VERSION=0.1.1 ./tools/release.sh`. See
[skills/dsh-alarmd/references/releasing.md](skills/dsh-alarmd/references/releasing.md).

## Verify

1. `systemctl is-active alarmd` → `active`.
2. `alarmctl -s /run/alarmd/client.sock list` (as uid 1000) should show an
   `action=notify` job whose `next` matches the next DSH schedule.
3. Create a DSH schedule a few minutes ahead, lock the screen, and check that
   the task fires at the wall-clock time.
4. `journalctl --user -u dsh -n 50` should contain `[dsh-alarmd]` lines.

### Why `alarmctl list` is often just `END`

`LIST` is a snapshot of **active** registrations, not a history. The plugin
registers a one-shot `notify` job only while DSH has a future deadline; alarmd
removes it after it fires. So:

- while a future task exists:
  ```
  JOB id=a1 kind=at next=... action=notify
  END
  ```
- after the task fires (one-shot): `END`.

The client socket only shows jobs owned by uid 1000. For all active jobs, run
`sudo alarmctl -s /run/alarmd.sock list`. Completed jobs are not retained.

## Documentation

- [skills/dsh-alarmd/SKILL.md](skills/dsh-alarmd/SKILL.md) — agent-facing project skill
- [references/verification.md](skills/dsh-alarmd/references/verification.md) — mock, live alarmd and end-to-end records
- [references/releasing.md](skills/dsh-alarmd/references/releasing.md) — local and CI release
- [TODO.md](TODO.md) — roadmap and open-source checklist

## Limitations

- `requestDrive()` is an internal `ScheduleService.runtime` method in DSH
  `0.2.2-rc.5`. A future DSH upgrade may rename it; if that happens the plugin
  logs an error and DSH falls back to its own timer.
- The plugin polls every `pollMs` (default 5 s). A task created with less than
  one poll interval of lead time may be handled by DSH's own timer instead.
- Only `notify` is used; no command execution is possible through this bridge.

## License

Apache License 2.0. See [LICENSE](LICENSE).

Copyright 2026 the dsh-alarmd contributors.
